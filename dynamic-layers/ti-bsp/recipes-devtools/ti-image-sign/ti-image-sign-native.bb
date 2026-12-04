SUMMARY = "Sign and encrypt the images of a FIT for TIFS on K3 devices"
LICENSE = "GPL-2.0-or-later"
LIC_FILES_CHKSUM = "file://${COMMON_LICENSE_DIR}/GPL-2.0-or-later;md5=fed54355545ffd980b814dab4a3b312c"

SRC_URI = "file://ti_image_sign.py"

S = "${UNPACKDIR}"

DEPENDS += "openssl-native"

inherit native

do_install() {
    install -D -m 0755 ${UNPACKDIR}/ti_image_sign.py ${D}${bindir}/ti-image-sign.py
}
