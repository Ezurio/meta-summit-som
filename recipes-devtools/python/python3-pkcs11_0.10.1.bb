SUMMARY = "PKCS#11 support for Python"
DESCRIPTION = "A high-level, idiomatic interface to the PKCS#11 (Cryptoki) API \
for Python. Supports RSA, DSA, ECDSA, AES and more via any PKCS#11 library."
HOMEPAGE = "https://python-pkcs11.readthedocs.io/"

LICENSE = "MIT"
LIC_FILES_CHKSUM = "file://LICENSE;md5=f68bda54505b4002e6ec86e08125ef79"

PYPI_PACKAGE = "python_pkcs11"

SRC_URI[sha256sum] = "e0d7ccede3b3145a678d7c8c59b3c64dcebeb77c9146ad3394a4b1309c4ab2a2"

DEPENDS += "python3-cython-native python3-setuptools-scm-native"

RDEPENDS:${PN} += "python3-asn1crypto"
RDEPENDS:${PN}:class-native = ""
DEPENDS:append:class-native = " python3-asn1crypto-native"

inherit pypi python_setuptools_build_meta native

BBCLASSEXTEND = "native nativesdk"