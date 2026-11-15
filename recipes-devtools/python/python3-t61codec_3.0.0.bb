SUMMARY = "T.61 codec for Python"
HOMEPAGE = "https://github.com/exhuma/t61codec"
LICENSE = "MIT"
LIC_FILES_CHKSUM = "file://LICENSE;md5=cc5ee59e5774aa449f71b7d02433ddf3"

SRC_URI[sha256sum] = "bc5e60536812b84e41221c9f4f79d1a64121f4183492b0da3883f205163c0270"

inherit pypi python_hatchling

BBCLASSEXTEND = "native nativesdk"