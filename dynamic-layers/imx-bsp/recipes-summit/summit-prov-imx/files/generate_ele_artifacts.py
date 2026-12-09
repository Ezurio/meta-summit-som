#!/usr/bin/env python3
"""Generate the matched ELE provisioning artifacts from secured-build inputs."""

import argparse
import hashlib
import os
from pathlib import Path
import shutil
import subprocess

from cryptography.hazmat.primitives.asymmetric import ec
from cryptography.hazmat.primitives import hashes
from cryptography.hazmat.primitives.kdf.hkdf import HKDF
from cryptography.hazmat.primitives.serialization import (
    Encoding,
    PublicFormat,
    load_der_public_key,
    load_pem_private_key,
)
import yaml


def absolute_input(path: str, directory: Path) -> str:
    """Return an absolute input path while preserving signer configurations."""

    if path.startswith("type=") or os.path.isabs(path):
        return path
    return str(directory / path)


def local_signer(key: str, key_path: Path) -> str:
    """Return the signature provider string of a key file in the key directory."""

    path = absolute_input(key, key_path)
    signer = f"type=file;file_path={path}"
    password_file = key_path / "key_pass.txt"
    # SPSDK rejects a password for a key that is not encrypted
    if password_file.is_file() and b"ENCRYPTED" in Path(path).read_bytes()[:128]:
        signer += f";password={password_file}"
    return signer


def hsm_key_agreement(
    module: str, token_label: str, key_label: str, peer: ec.EllipticCurvePublicKey
) -> tuple[bytes, bytes]:
    """Return the raw OEM public key and ELE import master using PKCS#11 ECDH."""
    import pkcs11
    from pkcs11.util.ec import encode_ec_public_key

    token = pkcs11.lib(module).get_token(token_label=token_label)
    with token.open() as session:
        public = session.get_key(
            object_class=pkcs11.ObjectClass.PUBLIC_KEY,
            key_type=pkcs11.KeyType.EC,
            label=key_label,
        )
        public_key = load_der_public_key(encode_ec_public_key(public))
        if not isinstance(public_key, ec.EllipticCurvePublicKey) or not isinstance(
            public_key.curve, ec.SECP256R1
        ):
            raise SystemExit("OEM key agreement requires a P-256 key")
        private = session.get_key(
            object_class=pkcs11.ObjectClass.PRIVATE_KEY,
            key_type=pkcs11.KeyType.EC,
            label=key_label,
        )
        if not private[pkcs11.Attribute.DERIVE]:
            raise SystemExit("OEM key agreement requires a PKCS#11 key with CKA_DERIVE")
        secret = private.derive_key(
            pkcs11.KeyType.GENERIC_SECRET,
            256,
            store=False,
            mechanism=pkcs11.Mechanism.ECDH1_DERIVE,
            mechanism_param=(
                pkcs11.KDF.NULL,
                None,
                peer.public_bytes(Encoding.X962, PublicFormat.UncompressedPoint),
            ),
            template={
                pkcs11.Attribute.SENSITIVE: False,
                pkcs11.Attribute.EXTRACTABLE: True,
            },
        )
        try:
            shared_secret = secret[pkcs11.Attribute.VALUE]
        finally:
            secret.destroy()
    if len(shared_secret) != 32:
        raise SystemExit("PKCS#11 P-256 ECDH must return a 32-byte shared secret")
    master = HKDF(
        algorithm=hashes.SHA256(), length=32, salt=bytes(32), info=b""
    ).derive(shared_secret)
    raw_public = public_key.public_bytes(Encoding.X962, PublicFormat.UncompressedPoint)[
        1:
    ]
    return raw_public, master


def main() -> None:
    """Generate the signed ELE key-exchange message and wrapped-key TLV."""

    parser = argparse.ArgumentParser()
    parser.add_argument("--sig-support-path", required=True, type=Path)
    parser.add_argument("--sig-key-path", required=True, type=Path)
    parser.add_argument("--crypto-dir", required=True, type=Path)
    parser.add_argument(
        "--fleet-key", type=Path, help="overrides crypto-dir/fleet-aes-256.bin"
    )
    parser.add_argument(
        "--pkcs11-module", help="PKCS#11 module for OEM ECDH instead of a PEM key"
    )
    parser.add_argument("--oem-ka-token")
    parser.add_argument("--oem-ka-key-label")
    parser.add_argument("--nxp-prod-ka-public", required=True, type=Path)
    parser.add_argument("--output-dir", required=True, type=Path)
    parser.add_argument("--work-dir", required=True, type=Path)
    parser.add_argument("--family", required=True)
    parser.add_argument("--issue-date", required=True)
    parser.add_argument("--signer")
    parser.add_argument("--signer2")
    parser.add_argument(
        "--pqc",
        action="store_true",
        help="the family has a V2 AHAB container, which carries an ML-DSA second signature",
    )
    args = parser.parse_args()
    ka_options = (args.pkcs11_module, args.oem_ka_token, args.oem_ka_key_label)
    if any(ka_options) and not all(ka_options):
        parser.error(
            "--pkcs11-module, --oem-ka-token and --oem-ka-key-label are required together"
        )

    sig_support_path = args.sig_support_path.resolve()
    sig_key_path = args.sig_key_path.resolve()
    crypto_dir = args.crypto_dir.resolve()
    nxp_prod_ka_public = args.nxp_prod_ka_public.resolve()
    output_dir = args.output_dir.resolve()
    work_dir = args.work_dir.resolve()
    assets_dir = work_dir / "assets"
    key_exchange_config = work_dir / "key-exchange.yaml"
    key_import_config = work_dir / "key-import.yaml"
    nxp_public_key = work_dir / "nxp-prod-ka-public.bin"
    oem_private_key = crypto_dir / "oem-ka-private.pem"
    fleet_key = (args.fleet_key or crypto_dir / "fleet-aes-256.bin").resolve()
    if fleet_key.stat().st_size != 32:
        parser.error("fleet key must be exactly 32 bytes")

    output_dir.mkdir(parents=True, exist_ok=True)
    work_dir.mkdir(parents=True, mode=0o700, exist_ok=True)
    work_dir.chmod(0o700)
    assets_dir.mkdir(mode=0o700, exist_ok=True)

    with (sig_support_path / "spsdk_ahab.yaml").open(encoding="utf-8") as stream:
        ahab = yaml.safe_load(stream)

    signer = args.signer or local_signer(str(ahab["signer"]), sig_key_path)
    srk_table = ahab["srk_table"]
    tables = [srk_table]
    signer2 = None
    # signer_#2 and srk_table_#2 are the ML-DSA signature of a V2 container. SPSDK
    # ignores them on the families without one, so one config can serve them all.
    if args.pqc and "signer_#2" in ahab:
        signer2 = args.signer2 or local_signer(str(ahab["signer_#2"]), sig_key_path)
        tables.append(srk_table["srk_table_#2"])
    else:
        srk_table.pop("srk_table_#2", None)
        if args.pqc and args.signer2:
            raise SystemExit("--signer2 needs a signer_#2 entry in spsdk_ahab.yaml")
    for table in tables:
        table["srk_array"] = [
            absolute_input(str(certificate), sig_support_path / "crts")
            for certificate in table["srk_array"]
        ]

    # Accept raw X || Y (SPSDK export-nxp-prod-ka-puk) or uncompressed SEC1
    # 0x04 || X || Y.
    nxp_public_bytes = nxp_prod_ka_public.read_bytes()
    if len(nxp_public_bytes) == 65 and nxp_public_bytes[0] == 0x04:
        nxp_public_bytes = nxp_public_bytes[1:]
    if len(nxp_public_bytes) != 64:
        raise SystemExit(
            f"{nxp_prod_ka_public}: expected a 64-byte raw or 65-byte "
            f"uncompressed P-256 public key, got {len(nxp_public_bytes)} bytes"
        )
    try:
        nxp_public = ec.EllipticCurvePublicKey.from_encoded_point(
            ec.SECP256R1(), b"\x04" + nxp_public_bytes
        )
    except ValueError as error:
        raise SystemExit(
            f"{nxp_prod_ka_public}: not a valid P-256 public key"
        ) from error
    nxp_public_key.write_bytes(nxp_public_bytes)
    import_master = None
    if args.pkcs11_module:
        oem_public, import_master = hsm_key_agreement(
            args.pkcs11_module, args.oem_ka_token, args.oem_ka_key_label, nxp_public
        )
    else:
        private_key = load_pem_private_key(oem_private_key.read_bytes(), password=None)
        if not isinstance(private_key, ec.EllipticCurvePrivateKey) or not isinstance(
            private_key.curve, ec.SECP256R1
        ):
            parser.error("oem-ka-private.pem must contain a P-256 private key")
        oem_public = private_key.public_key().public_bytes(
            Encoding.X962, PublicFormat.UncompressedPoint
        )[1:]
    (output_dir / "oem-ka-public.bin").write_bytes(oem_public)

    key_exchange = {
        "family": args.family,
        "revision": "latest",
        "output": str(output_dir / "key-exchange.bin"),
        "srk_set": ahab["srk_set"],
        "used_srk_id": ahab["used_srk_id"],
        "srk_revoke_mask": 0,
        "fuse_version": 0,
        "sw_version": 0,
        "signer": signer,
        "srk_table": srk_table,
        "message": {
            "issue_date": args.issue_date,
            "command": {
                "KEY_EXCHANGE_REQ": {
                    "key_store_id": 0x454C4500,
                    "key_exchange_algorithm": "ECDH HKDF SHA256 KEY IMPORT",
                    "salt_flags": 0,
                    "derived_key_grp": 0,
                    "derived_key_size_bits": 256,
                    "derived_key_type": "OEM_IMPORT_MK_SK",
                    "derived_key_lifetime": "PERSISTENT",
                    "derived_key_usage": ["Derive"],
                    "derived_key_permitted_algorithm": "HKDF SHA256",
                    "derived_key_lifecycle": "CURRENT",
                    "derived_key_id": 1,
                    "private_key_id": 0x70000000,
                }
            },
        },
    }
    exchange_command = key_exchange["message"]["command"]["KEY_EXCHANGE_REQ"]
    if import_master is not None:
        exchange_command["input_peer_public_key_digest"] = hashlib.sha256(
            oem_public
        ).hexdigest()
    else:
        exchange_command["oem_private_key"] = str(oem_private_key)
        exchange_command["nxp_prod_ka_pub"] = str(nxp_public_key)
    if args.pqc:
        # The V2 container carries the certificate version, not the message
        key_exchange["cert_version"] = 0
        if signer2:
            key_exchange["signer_#2"] = signer2
    else:
        key_exchange["message"]["cert_version"] = 0
        key_exchange["message"]["cert_permission"] = 0
    key_exchange_config.write_text(
        yaml.safe_dump(key_exchange, sort_keys=False), encoding="utf-8"
    )

    try:
        fleet_key_hex = assets_dir / "fleet-aes-256.txt"
        fleet_key_hex.write_text(fleet_key.read_bytes().hex(), encoding="ascii")
        master_path = assets_dir / "oem_import_mk_sk.bin"
        if import_master is not None:
            # SPSDK loads symmetric inputs as hex or binary; explicit hex avoids ambiguity.
            master_path = assets_dir / "oem_import_mk_sk.txt"
            master_path.write_text(import_master.hex(), encoding="ascii")
        environment = os.environ.copy()
        environment["CRYPTOGRAPHY_OPENSSL_NO_LEGACY"] = "1"
        export_args = [
            "nxpimage",
            "signed-msg",
            "export",
            "-c",
            str(key_exchange_config),
        ]
        if import_master is None:
            export_args.extend(("-w", str(assets_dir)))
        subprocess.run(export_args, check=True, env=environment)

        key_import = {
            "output": str(output_dir / "key-import-tlv.bin"),
            "family": args.family,
            "revision": "latest",
            "command": {
                "KEY_IMPORT": {
                    "key_id": 0,
                    "permitted_algorithm": "GCM",
                    "key_usage": ["Decrypt"],
                    "key_type": "AES",
                    "key_size_bits": 256,
                    "key_lifetime": "ELE_KEY_IMPORT_VOLATILE",
                    "key_lifecycle": "CURRENT",
                    "oem_mk_sk_key_id": 1,
                    "key_wrapping_algorithm": "RFC3394",
                    "signing_algorithm": "CMAC",
                    "import_key": str(fleet_key_hex),
                    "oem_import_mk_sk_key": str(master_path),
                }
            },
        }
        key_import_config.write_text(
            yaml.safe_dump(key_import, sort_keys=False), encoding="utf-8"
        )
        subprocess.run(
            ["nxpimage", "signed-msg", "tlv", "export", "-c", str(key_import_config)],
            check=True,
            env=environment,
        )
    finally:
        try:
            shutil.rmtree(assets_dir)
        finally:
            for sensitive_file in (
                key_exchange_config,
                key_import_config,
                nxp_public_key,
            ):
                sensitive_file.unlink(missing_ok=True)


if __name__ == "__main__":
    main()
