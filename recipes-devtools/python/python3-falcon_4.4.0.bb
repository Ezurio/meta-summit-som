SUMMARY = "The ultra-reliable, fast ASGI+WSGI framework for building data plane APIs at scale"
HOMEPAGE = "https://falconframework.org"

LICENSE = "Apache-2.0"
LIC_FILES_CHKSUM = "file://LICENSE;md5=3b83ef96387f14655fc854ddc3c6bd57"

SRC_URI[sha256sum] = "9f3ffbddc8baed4573295642eddb18a37eea37baba9f20c5be379c8b3d3d79e6"

inherit pypi python_setuptools_build_meta

DEPENDS += "${PYTHON_PN}-cython-native"

RDEPENDS:${PN} = "\
	${PYTHON_PN}-core \
	${PYTHON_PN}-io \
	${PYTHON_PN}-asyncio \
	"
