SUMMARY = "A toolset for deeply merging Python dictionaries"
HOMEPAGE = "https://github.com/toumorokoshi/deepmerge"
LICENSE = "MIT"
LIC_FILES_CHKSUM = "file://LICENSE;md5=5461efe2d19ce359c7d72d7be3c05e1c"

SRC_URI[sha256sum] = "202ddf31db72511b14999f3a80e2067c410ee56a32a2030316a9fe529b6d7438"

DEPENDS += "python3-setuptools-scm-native"

inherit pypi python_setuptools_build_meta

BBCLASSEXTEND = "native nativesdk"