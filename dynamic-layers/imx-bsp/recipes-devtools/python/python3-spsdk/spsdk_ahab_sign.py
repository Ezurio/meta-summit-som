#!/usr/bin/env python3
# SPDX-License-Identifier: BSD-3-Clause
"""Sign and encrypt an AHAB boot image with a Cloud HSM-derived DEK."""

import argparse
import subprocess
import tempfile
from pathlib import Path

import yaml
from spsdk.utils.misc import value_to_int  # noqa: E0401


def use_derived_dek(
    container: dict[str, object], dek: Path, support_dir: Path, work_dir: Path
) -> None:
    """Use the derived key and retain its configured wrapped blob."""
    blob = container.get("blob")
    if not isinstance(blob, dict):
        raise SystemExit(
            "error: encrypted Cloud HSM AHAB signing needs a blob section in spsdk_ahab.yaml"
        )
    keyblob = blob.get("dek_keyblob")
    if not isinstance(keyblob, str) or not keyblob.strip():
        raise SystemExit("error: blob.dek_keyblob must wrap the derived AHAB DEK")
    size = value_to_int(blob.get("dek_key_size"), default=0)
    if size not in (128, 192, 256):
        raise SystemExit("error: blob.dek_key_size must be 128, 192, or 256 bits")
    try:
        raw_key = dek.read_bytes()
    except OSError as exc:
        raise SystemExit(
            f"error: cannot read derived AHAB DEK at {dek}: {exc.strerror}"
        ) from exc
    if len(raw_key) * 8 != size:
        raise SystemExit(
            f"error: derived AHAB DEK is {len(raw_key) * 8} bits; blob.dek_key_size is {size}"
        )

    # SPSDK tries hex before binary. Use hex in the private work directory so
    # a binary key containing ASCII hex digits is not mistaken for a hex key.
    key_file = work_dir / "dek.txt"
    key_file.write_text(raw_key.hex(), encoding="ascii")
    blob["dek_key"] = str(key_file)
    keyblob_file = support_dir / keyblob
    if keyblob_file.is_file():
        blob["dek_keyblob"] = str(keyblob_file.resolve())


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--config", required=True, type=Path)
    parser.add_argument("--support-dir", required=True, type=Path)
    parser.add_argument("--dek", required=True, type=Path)
    parser.add_argument("--binary", required=True)
    parser.add_argument("--output", required=True)
    args = parser.parse_args()

    container = yaml.safe_load(args.config.read_text(encoding="utf-8"))
    if not isinstance(container, dict):
        parser.error(f"{args.config} must contain an AHAB signing configuration")
    with tempfile.TemporaryDirectory() as tmp:
        use_derived_dek(container, args.dek, args.support_dir, Path(tmp))
        # Keep the original config directory for SPSDK's relative file lookup.
        with tempfile.NamedTemporaryFile(
            mode="w", encoding="utf-8", dir=args.config.parent, suffix=".yaml"
        ) as config:
            yaml.safe_dump(container, config)
            config.flush()
            subprocess.run(
                [
                    "nxpimage",
                    "ahab",
                    "sign",
                    "-c",
                    config.name,
                    "-b",
                    args.binary,
                    "-o",
                    args.output,
                    "--force",
                ],
                check=True,
            )


if __name__ == "__main__":
    main()
