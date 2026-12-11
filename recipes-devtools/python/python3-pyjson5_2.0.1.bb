SUMMARY = "JSON5 serializer and parser for Python, implemented in Cython"
HOMEPAGE = "https://github.com/Kijewski/pyjson5"
LICENSE = "MIT | Apache-2.0"
LIC_FILES_CHKSUM = " \
    file://LICENSE.MIT;md5=19b5d9061141f7ab05cfcfdd4404ed08 \
    file://LICENSE.Apache;md5=3b83ef96387f14655fc854ddc3c6bd57 \
"

SRC_URI[sha256sum] = "a5b0e322e847b198a50d8a1ef16d6b2b19129644dc018d76773e81ef1487ca39"

DEPENDS += "python3-cython-native"

inherit pypi python_setuptools_build_meta

BBCLASSEXTEND = "native"
