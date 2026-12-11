SUMMARY = "Option groups missing in Click"
HOMEPAGE = "https://github.com/click-contrib/click-option-group"
LICENSE = "BSD-3-Clause"
LIC_FILES_CHKSUM = "file://LICENSE;md5=0b41de2509ab6cfdc7b957c8e82956d0"

SRC_URI[sha256sum] = "22d6a7d102b4ead6a0b8601d577386d390deae91038662f2bd1d013806184ab7"

PYPI_PACKAGE = "click_option_group"

DEPENDS += "python3-hatch-vcs-native"

inherit pypi python_hatchling

RDEPENDS:${PN} += "${PYTHON_PN}-click"

BBCLASSEXTEND = "native nativesdk"
