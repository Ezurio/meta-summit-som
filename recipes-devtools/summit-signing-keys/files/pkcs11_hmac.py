#!/usr/bin/env python3
"""Derive a stable secret from a PKCS#11 HMAC key.

Cloud HSMs do not export symmetric keys, but an HMAC key can sign (MAC) a
fixed context string, and that MAC is the same on every run. Use it for
symmetric keys that must be stable but cannot be fetched, such as the TI SMEK
and the i.MX DEK.

    pkcs11_hmac.py --module SO --token LABEL [--key-label LABEL] \
        --context STRING --length BYTES --out FILE
"""
import argparse
import os
import sys

import pkcs11
from pkcs11 import Mechanism, ObjectClass

HASHES = {
    "sha224": (Mechanism.SHA224_HMAC, 28),
    "sha256": (Mechanism.SHA256_HMAC, 32),
    "sha384": (Mechanism.SHA384_HMAC, 48),
    "sha512": (Mechanism.SHA512_HMAC, 64),
}


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--module", required=True, help="PKCS#11 module (.so)")
    parser.add_argument("--token", required=True, help="token label")
    parser.add_argument("--key-label", help="CKA_LABEL of the HMAC key")
    parser.add_argument("--hash", default="sha256", choices=sorted(HASHES),
                        help="HMAC hash; it has to match the key size")
    parser.add_argument("--context", required=True,
                        help="string that is MACed; it names the derived key")
    parser.add_argument("--length", type=int, required=True,
                        help="bytes of key to write")
    parser.add_argument("--out", required=True, help="output file")
    args = parser.parse_args()

    mechanism, mac_size = HASHES[args.hash]
    if not 0 < args.length <= mac_size:
        sys.exit("--length has to be 1..%d for %s" % (mac_size, args.hash))

    token = pkcs11.lib(args.module).get_token(token_label=args.token)
    with token.open() as session:
        attrs = {}
        if args.key_label:
            attrs["label"] = args.key_label
        key = session.get_key(object_class=ObjectClass.SECRET_KEY, **attrs)
        mac = key.sign(args.context.encode(), mechanism=mechanism)

    if len(mac) != mac_size:
        sys.exit("unexpected MAC size %d, want %d" % (len(mac), mac_size))

    # The key must never be readable by others, not even briefly.
    fd = os.open(args.out, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    with os.fdopen(fd, "wb") as f:
        f.write(mac[:args.length])


if __name__ == "__main__":
    main()
