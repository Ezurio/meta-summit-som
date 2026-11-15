SUMMARY = "Pure Python X.690 implementation"
HOMEPAGE = "https://exhuma.github.io/x690/"
LICENSE = "MIT"
LIC_FILES_CHKSUM = "file://LICENSE.txt;md5=32e321618dd99d9983a92a83fa679f55"

PYPI_PACKAGE = "x690"

SRC_URI[sha256sum] = "c9b80c1cd15e3492f007ec1232b0abb05bf61ce32648b06572d27063c863f3b9"

inherit pypi python_hatchling

RDEPENDS:${PN} += "${PYTHON_PN}-t61codec"

BBCLASSEXTEND = "native nativesdk"
