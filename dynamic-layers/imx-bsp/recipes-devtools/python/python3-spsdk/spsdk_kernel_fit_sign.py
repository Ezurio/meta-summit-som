#!/usr/bin/env python3
# SPDX-License-Identifier: BSD-3-Clause
"""Sign a kernel FIT image for the secure boot ROM of an i.MX SoC with SPSDK.

hab   i.MX8M. The IVT and CSF go after the FIT, padded to 0x1000, in a room of
      --csf-size. The CSF covers the whole FIT and the IVT, so the CAAM can
      also decrypt it. The IVT is loaded at --address plus its offset. The FIT
      is encrypted with --encrypt, with the key and blob of --dek-dir.
ahab  i.MX9. The FIT is the only image of a signed container, so the ELE can
      also decrypt it. The container is loaded to --address. The FIT is
      encrypted with --encrypt, with the encryption blob of the container
      in the config. --dek overrides its plaintext key with a derived DEK.

For hab the file is signed as given, the IVT and CSF go after its end. For
ahab the whole file, with any external data, is the image of the container.
"""

from __future__ import annotations

import argparse
import os
import struct
import subprocess
import tempfile
from pathlib import Path

import yaml  # noqa: E0401

IVT_MAGIC = 0x412000D1
FIT_MAGIC = 0xEDFE0DD0
IVT_SIZE = 0x20
HAB_ALIGN = 0x1000
# Plain at the head of an encrypted FIT, the SPL reads its size and tests its
# images before the CAAM decrypts the rest: the header and the empty memory
# reservation block
FIT_PLAIN_HEAD = 0x40
DEK_BLOB_SIZE = 0x200
DEK_FILE = "dek.bin"
DEK_BLOB_FILE = "dek_blob.bin"


def has_pqc(family: str) -> bool:
    """Tell if the AHAB container of the family can carry a second signature.

    That is the V2 container, which SPSDK lists first for the families that have it.
    """
    from spsdk.utils.family import FamilyRevision, get_db  # noqa: E0401

    db = get_db(FamilyRevision(family))
    return 2 in db.get_list("ahab", "container_types", default=[1])


def check_fit(data: bytes) -> None:
    """Reject input that is not a flattened device tree, which a FIT is."""
    if struct.unpack("<I", data[:4])[0] != FIT_MAGIC:
        raise SystemExit("error: the input is not a FIT image")


def hab_csf(
    args: argparse.Namespace,
    payload: bytes,
    blocks: list[tuple[int, int, int]],
    encrypt: list[tuple[int, int, int]] | None = None,
    dek: str = "",
    blob_address: int = 0,
) -> tuple[bytes, bytes]:
    """Return the CSF that authenticates blocks, (address, offset in payload, size).

    With encrypt, blocks of the same kind, the CSF also has the CAAM decrypt them with
    the key dek, whose blob is at blob_address. The second item is the encrypted data
    of the blocks, one after the other.
    """
    secret = ""
    if encrypt:
        secret = f"""  - SecretKey:
      SecretKey_Name: "{dek}"
      SecretKey_Length: {Path(dek).stat().st_size * 8}
      SecretKey_VerifyIndex: 0
      SecretKey_TargetIndex: 0
      SecretKey_ReuseDek: true
  - Decrypt:
      Decrypt_Engine: CAAM
      Decrypt_EngineConfiguration: 0
      Decrypt_VerifyIndex: 0
      Decrypt_MacBytes: 16
"""
    with tempfile.TemporaryDirectory() as tmp:
        payload_file = Path(tmp, "payload")
        payload_file.write_bytes(payload)
        config = Path(tmp, "csf.yaml")
        config.write_text(
            f"""options:
  flags: 0x8
  startAddress: {args.address:#x}
  ivtOffset: 0
  initialLoadSize: 0
inputImageFile: "{payload_file}"
sections:
  - Header:
      Header_Version: "4.3"
      Header_HashAlgorithm: sha256
      Header_Engine: CAAM
      Header_EngineConfiguration: 0
      Header_CertificateFormat: x509
      Header_SignatureFormat: CMS
  - InstallSRK:
      InstallSRK_Table: "{args.srk_table}"
      InstallSRK_SourceIndex: 0
  - InstallCSFK:
      InstallCSFK_File: "{args.csf_cert}"
      InstallCSFK_CertificateFormat: x509
  - AuthenticateCSF:
      AuthenticateCSF_CertificateFormat: x509
      AuthenticateCSF_SignatureFormat: CMS
      Signer: "{args.csf_signer}"
  - InstallKey:
      InstallKey_File: "{args.img_cert}"
      InstallKey_VerificationIndex: 0
      InstallKey_TargetIndex: 2
  - AuthenticateData:
      AuthenticateData_VerificationIndex: 2
      AuthenticateData_Engine: CAAM
      AuthenticateData_EngineConfiguration: 0
      Signer: "{args.img_signer}"
{secret}""",
            encoding="utf-8",
        )
        csf = Path(tmp, "csf.bin")
        encrypted = Path(tmp, "encrypted.bin")
        subprocess.run(
            [
                "spsdk-hab4-sign.py",
                "--config", str(config),
                "--input", str(payload_file),
                "--output", str(csf),
                "--address", f"{args.address:#x}",
                *[f"--block={a:#x}:{o:#x}:{s:#x}" for a, o, s in blocks],
                *(
                    [
                        *[f"--encrypt-block={a:#x}:{o:#x}:{s:#x}" for a, o, s in encrypt],
                        f"--dek-blob-address={blob_address:#x}",
                        f"--encrypted-output={encrypted}",
                    ]
                    if encrypt
                    else []
                ),
            ],
            check=True,
        )
        return csf.read_bytes(), encrypted.read_bytes() if encrypt else b""


def dek_files(key_dir: str) -> tuple[str, str]:
    """Return the plain DEK and its blob in the key directory, which the FIT is encrypted with."""
    dek = os.path.abspath(os.path.join(key_dir, DEK_FILE))
    blob = os.path.abspath(os.path.join(key_dir, DEK_BLOB_FILE))
    for path in (dek, blob):
        if not os.path.isfile(path):
            raise SystemExit(f"error: no {os.path.basename(path)} in {key_dir} to encrypt with")
    if Path(dek).stat().st_size not in (16, 24, 32):
        raise SystemExit(f"error: {dek} is not an AES key of 128, 192 or 256 bits")
    if Path(blob).stat().st_size > DEK_BLOB_SIZE:
        raise SystemExit(f"error: {blob} is bigger than {DEK_BLOB_SIZE:#x}")
    return dek, blob


def sign_hab(args: argparse.Namespace) -> None:
    """Put the IVT and CSF after the FIT, padded to the 0x1000 the ROM wants.

    The CSF covers the whole file, as given, and the IVT. U-Boot authenticates the file
    with the IVT at its size less --csf-size. A FIT with external data, mkimage -E -p,
    is one blob too: its size in the header becomes the one of the file, so the SPL
    reads it whole, and the images are at their data-position in it.

    With --encrypt the CSF covers the head of the FIT and the IVT, and the CAAM
    decrypts the rest in place, which its MAC authenticates. The key and its blob
    are the files of --dek-dir. The blob is at the end of the FIT, which its size
    has grown to include, so U-Boot finds the IVT as for a plain FIT.
    """
    fit = Path(args.input).read_bytes()
    check_fit(fit)

    totalsize = struct.unpack(">I", fit[4:8])[0]
    # Zero padding after the structure is not data, the SPL finds the IVT after the structure
    if not any(fit[totalsize:]):
        fit = fit[:totalsize]
    totalsize = len(fit)
    fit = bytearray(fit)
    keys = dek_files(args.dek_dir) if args.encrypt else None
    blob_offset = 0
    if keys:
        blob_offset = (totalsize + 15) & ~15
        totalsize = blob_offset + DEK_BLOB_SIZE
        fit = fit.ljust(totalsize, b"\0")
        fit[blob_offset : blob_offset + DEK_BLOB_SIZE] = (
            Path(keys[1]).read_bytes().ljust(DEK_BLOB_SIZE, b"\0")
        )
    # The SPL reads the size of the FIT from its header and authenticates that much
    # as one blob, so with external data the size is the one of the file
    fit[4:8] = struct.pack(">I", totalsize)
    ivt_fit = (totalsize + HAB_ALIGN - 1) & ~(HAB_ALIGN - 1)
    data = bytearray(fit.ljust(ivt_fit + args.csf_size, b"\0"))

    addr = args.address + ivt_fit
    data[ivt_fit : ivt_fit + IVT_SIZE] = struct.pack(
        "<8I", IVT_MAGIC, addr, 0, 0, 0, addr, addr + IVT_SIZE, 0
    )

    if keys:
        csf, encrypted = hab_csf(
            args,
            bytes(data),
            [(args.address, 0, FIT_PLAIN_HEAD), (addr, ivt_fit, IVT_SIZE)],
            [(args.address + FIT_PLAIN_HEAD, FIT_PLAIN_HEAD, blob_offset - FIT_PLAIN_HEAD)],
            keys[0],
            args.address + blob_offset,
        )
        data[FIT_PLAIN_HEAD:blob_offset] = encrypted
    else:
        csf, _ = hab_csf(args, bytes(data), [(args.address, 0, ivt_fit + IVT_SIZE)])
    data[ivt_fit + IVT_SIZE : ivt_fit + args.csf_size] = csf.ljust(args.csf_size - IVT_SIZE, b"\0")
    Path(args.output).write_bytes(data)


def local_signer(key: str, key_dir: str) -> str:
    """Return the signature provider string of a key file in the key directory."""
    path = os.path.join(key_dir, key)
    signer = f"type=file;file_path={path}"
    key_pass = os.path.join(key_dir, "key_pass.txt")
    # SPSDK rejects a password for a key that is not encrypted
    if os.path.isfile(key_pass) and b"ENCRYPTED" in Path(path).read_bytes()[:128]:
        signer += f";password={key_pass}"
    return signer


def sign_ahab(args: argparse.Namespace) -> None:
    """Wrap the FIT, with its external data if any, in a signed container, as its only image.

    The image is at --image-offset, loaded to --address plus that, so U-Boot has
    the FIT in place when it loads the container to --address.
    """
    data = Path(args.input).read_bytes()
    check_fit(data)

    container = yaml.safe_load(Path(args.config).read_text(encoding="utf-8"))
    family = args.family or container.pop("family")
    container.pop("family", None)
    revision = container.pop("revision", "latest")
    version = container.pop("container_version", None)

    srk_table = container.get("srk_table", {})
    # --encrypt is the only switch, the encryption blob of the config does not decide
    if args.encrypt and "blob" not in container:
        raise SystemExit(f"error: --encrypt needs the encryption blob of the container in {args.config}")
    if not args.encrypt:
        container.pop("blob", None)
    if not args.dek:
        # Resolve local key paths before copying the config into the temporary directory.
        blob = container.get("blob", {})
        for name in ("dek_key", "dek_keyblob"):
            key = Path(args.config).parent / str(blob.get(name, ""))
            if name in blob and key.is_file():
                blob[name] = str(key.resolve())
    # signer_#2 is the post-quantum (ML-DSA) signature of a V2 container. SPSDK
    # ignores it on the families without one, and so do we, so that one config can
    # serve them all.
    if not has_pqc(family):
        container.pop("signer_#2", None)
        srk_table.pop("srk_table_#2", None)
    for name, signer in (("signer", args.signer), ("signer_#2", args.signer2)):
        if signer:
            container[name] = signer
        elif name in container:
            if not args.key_dir:
                raise SystemExit(f"{name} of {args.config} needs a signer or --key-dir")
            container[name] = local_signer(container[name], args.key_dir)
    for table in (srk_table, srk_table.get("srk_table_#2", {})):
        table["srk_array"] = [
            key if os.path.isabs(key) else os.path.join(args.cert_dir, key)
            for key in table.get("srk_array", [])
        ]
    load = args.address + args.image_offset

    with tempfile.TemporaryDirectory() as tmp:
        if args.dek:
            from spsdk_ahab_sign import use_derived_dek

            use_derived_dek(container, args.dek, Path(args.config).parent, Path(tmp))
        fit = Path(tmp, "fit.bin")
        fit.write_bytes(data)
        container["images"] = [
            {
                "image_path": str(fit),
                "image_offset": f"{args.image_offset:#x}",
                "load_address": f"{load:#x}",
                "entry_point": f"{load:#x}",
                "image_type": "executable",
                "core_id": "cortex-a55",
                "hash_type": "sha256",
                "is_encrypted": "blob" in container,
            }
        ]
        output = Path(tmp, "container.bin")
        config = Path(tmp, "export.yaml")
        export = {
            "family": family,
            "revision": revision,
            "output": str(output),
            "output_format": "bin",
            "containers": [{"container": container}],
        }
        if version:
            export["container_version"] = version
        config.write_text(yaml.safe_dump(export), encoding="utf-8")
        env = dict(os.environ, CRYPTOGRAPHY_OPENSSL_NO_LEGACY="1")
        subprocess.run(
            ["nxpimage", "ahab", "export", "-c", str(config)], check=True, env=env
        )
        signed = output.read_bytes()

    end = args.image_offset + len(data)
    # An encrypted FIT is not the one we gave
    if len(signed) < end or ("blob" not in container and signed[args.image_offset : end] != data):
        raise SystemExit(f"error: SPSDK did not put the FIT at {args.image_offset:#x}")
    Path(args.output).write_bytes(signed)


def parse_args() -> argparse.Namespace:
    """Parse the command line."""
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="mode", required=True)

    def address(value: str) -> int:
        return int(value, 0)

    for name in ("hab", "ahab"):
        sp = sub.add_parser(name)
        sp.add_argument("--input", required=True, help="FIT image to sign")
        sp.add_argument("--output", required=True, help="signed image")
        sp.add_argument(
            "--address", required=True, type=address,
            help="address U-Boot loads the signed image to",
        )
        sp.add_argument(
            "--encrypt", action="store_true",
            help="encrypt the FIT, which the CAAM or ELE decrypts. Without it the FIT is only signed",
        )

    hab = sub.choices["hab"]
    for opt in ("srk-table", "csf-cert", "img-cert", "csf-signer", "img-signer"):
        hab.add_argument(f"--{opt}", required=True)
    hab.add_argument(
        "--csf-size", required=True, type=address,
        help="room for the IVT and CSF, CONFIG_CSF_SIZE of the boot loader",
    )

    hab.add_argument(
        "--dek-dir",
        help=f"directory of {DEK_FILE}, the plain AES key, and {DEK_BLOB_FILE}, its blob"
        " made on the device, for --encrypt",
    )

    ahab = sub.choices["ahab"]
    ahab.add_argument(
        "--image-offset", type=address, default=0x2000,
        help="where the FIT is in the container, after its header and signature. The environment of U-Boot adds the default",
    )
    ahab.add_argument("--config", required=True, help="spsdk_ahab.yaml of the keys")
    ahab.add_argument("--dek", type=Path, help="derived DEK file for --encrypt")
    ahab.add_argument("--family", help="SPSDK family, replaces the one of --config")
    ahab.add_argument("--signer", help="SPSDK signature provider string")
    ahab.add_argument("--signer2", help="SPSDK signature provider string of signer_#2")
    ahab.add_argument(
        "--key-dir", help="directory of the signer keys of --config, for the ones without --signer"
    )
    ahab.add_argument("--cert-dir", required=True, help="directory of the SRK certificates")

    args = parser.parse_args()
    if args.mode == "ahab" and not (args.signer or args.key_dir):
        parser.error("ahab needs --signer or --key-dir")
    if args.mode == "ahab" and args.dek and not args.encrypt:
        parser.error("ahab --dek needs --encrypt")
    if args.mode == "hab" and args.encrypt and not args.dek_dir:
        parser.error("hab --encrypt needs --dek-dir")
    return args


def main() -> None:
    """Sign the FIT as the mode says."""
    args = parse_args()
    if args.mode == "hab":
        sign_hab(args)
    else:
        sign_ahab(args)


if __name__ == "__main__":
    main()
