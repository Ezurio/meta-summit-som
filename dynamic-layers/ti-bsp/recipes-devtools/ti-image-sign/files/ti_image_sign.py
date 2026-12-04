#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0+
"""Sign, and optionally encrypt, an image for TIFS on K3 devices.

The output is the image behind a TI x509 certificate, the same as binman makes
for the images of tispl.bin and u-boot.img with the 'ti-secure' entry type:
swrv, image integrity, image load (authenticated in place), firewall and, with
--enc-key, the encryption extensions. The boot loader gives the image to TIFS
as it loads it. TIFS verifies the certificate, with the key of the boot loader,
decrypts the image and removes the certificate. openssl signs it, so the key can
be a wrapper of an HSM.

With --enc-key the image is padded with zeros to the AES block size, followed
by a 32-byte random string, and encrypted with AES-256-CBC. The initial vector
and the random string are derived from the key and the image, so that the same
inputs give the same output. The certificate signs the encrypted data.

The image is the whole FIT of the kernel, as mkimage made it, which the boot
loader authenticates, and decrypts, as one blob:

  [certificate][FIT]
"""

import argparse
import hashlib
import hmac
import struct
import subprocess
import sys

AES_BLOCK_SIZE = 16
ENC_RS_SIZE = 32

DIST_NAME = {
    'C': 'US',
    'ST': 'TX',
    'L': 'Dallas',
    'O': 'Texas Instruments Incorporated',
    'OU': 'Processors',
    'CN': 'TI Support',
    'emailAddress': 'support@ti.com',
}

# The extensions of TI, 1.3.6.1.4.1.294.1.<n>
TI_OID = '1.3.6.1.4.1.294.1.'
SHA512_OID_DER = bytes.fromhex('0609608648016503040203')


def read_enc_key(fname):
    """Read the SMEK, 32 raw bytes or 64 hex characters"""
    with open(fname, 'rb') as f:
        data = f.read()
    if len(data) != 32:
        try:
            data = bytes.fromhex(data.decode('ascii').strip())
        except (UnicodeDecodeError, ValueError):
            data = b''
    if len(data) != 32:
        sys.exit(f"{fname} must contain 32 raw bytes or 64 hex characters")
    return data


def derive(key, label, data, size):
    return hmac.new(key, label + hashlib.sha256(data).digest(),
                    hashlib.sha256).digest()[:size]


def encrypt(data, key):
    """Return the encrypted data and the parameters for the certificate"""
    padding = -len(data) % AES_BLOCK_SIZE
    iv = derive(key, b'ti-secure iv', data, AES_BLOCK_SIZE)
    rs = derive(key, b'ti-secure rs', data, ENC_RS_SIZE)
    plain = data + bytes(padding) + rs
    out = subprocess.run(
        ['openssl', 'enc', '-aes-256-cbc', '-e', '-nopad',
         '-K', key.hex(), '-iv', iv.hex()],
        input=plain, stdout=subprocess.PIPE, check=True).stdout
    return out, {'iv': iv, 'rs': rs, 'padding': padding}


def der(tag, body):
    size = len(body)
    if size < 0x80:
        length = bytes([size])
    else:
        raw = size.to_bytes((size.bit_length() + 7) // 8, 'big')
        length = bytes([0x80 | len(raw)]) + raw
    return bytes([tag]) + length + body


def der_int(value):
    return der(0x02, value.to_bytes(value.bit_length() // 8 + 1, 'big'))


def der_octets(value):
    return der(0x04, value)


def der_seq(*items):
    return der(0x30, b''.join(items))


def make_extensions(data, sw_rev, enc):
    """The extensions of TI, as the 'ti-secure' entry type of binman makes them"""
    exts = [
        (3, der_seq(der_int(sw_rev))),
        (34, der_seq(SHA512_OID_DER, der_octets(hashlib.sha512(data).digest()),
                     der_int(len(data)))),
        (35, der_seq(der_octets(bytes(4)), der_int(2))),
        (37, der_seq(der_int(0))),
    ]
    if enc:
        exts.append((4, der_seq(der_octets(enc['iv']), der_octets(enc['rs']),
                                der_int(0), der_octets(bytes(2)))))
        exts.append((40, der_seq(der_int(enc['padding']), der_int(0),
                                 der_int(0))))
    return exts


def sign(data, key, sw_rev, enc_key=None):
    """Return the certificate, and the data that follows it, encrypted or not"""
    enc = None
    if enc_key:
        data, enc = encrypt(data, enc_key)

    # openssl signs, with the key file or the HSM that it stands for
    names = '\n'.join(f'{k} = {v}' for k, v in DIST_NAME.items())
    exts = '\n'.join(f'{TI_OID}{num} = DER:{value.hex()}'
                     for num, value in make_extensions(data, sw_rev, enc))
    config = f'''[ req ]
distinguished_name = dn
x509_extensions = v3_ca
prompt = no
dirstring_type = nobmp

[ dn ]
{names}

[ v3_ca ]
basicConstraints = CA:true
{exts}
'''
    # The configuration goes in on stdin and the certificate comes out on stdout
    cert_data = subprocess.run(
        ['openssl', 'req', '-new', '-x509', '-key', key, '-nodes',
         '-outform', 'DER', '-config', '/dev/stdin', '-sha512'],
        input=config.encode(), stdout=subprocess.PIPE, check=True).stdout
    # What the boot loader takes for the length of the certificate
    if cert_data[0] != 0x30 or cert_data[1] != 0x82 or \
            struct.unpack('>H', cert_data[2:4])[0] + 4 != len(cert_data):
        sys.exit('the certificate is not the one the boot loader detects')

    return cert_data, data


def main():
    parser = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    parser.add_argument('--input', required=True, help='image to sign')
    parser.add_argument('--output', required=True,
                        help='certificate and (encrypted) image')
    parser.add_argument('--key', required=True,
                        help='signing key of the boot loader (SMPK), PEM')
    parser.add_argument('--enc-key',
                        help='SMEK, 32 raw bytes or 64 hex characters')
    parser.add_argument('--sw-rev', type=int, default=1)
    args = parser.parse_args()

    with open(args.input, 'rb') as f:
        data = f.read()

    enc_key = read_enc_key(args.enc_key) if args.enc_key else None
    cert, payload = sign(data, args.key, args.sw_rev, enc_key)

    with open(args.output, 'wb') as f:
        f.write(cert + payload)


if __name__ == '__main__':
    main()
