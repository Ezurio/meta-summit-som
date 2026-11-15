SUMMARY = "A toolset for deeply merging Python dictionaries"
HOMEPAGE = "https://github.com/toumorokoshi/deepmerge"
LICENSE = "MIT"
LIC_FILES_CHKSUM = "file://LICENSE;md5=5461efe2d19ce359c7d72d7be3c05e1c"

SRC_URI[sha256sum] = "948565f2bc9cdb41259a4a23d26638e5840c9e084a343ab279ffd3edcfdf74d3"

DEPENDS += "python3-setuptools-scm-native"

inherit pypi python_setuptools_build_meta

BBCLASSEXTEND = "native nativesdk"