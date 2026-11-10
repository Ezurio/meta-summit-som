FILESEXTRAPATHS:prepend := "${THISDIR}/files:"

SRC_URI:summit-internal = "git://github.com/rfpros/mtk-secure-boot-tools.git;branch=python3.12;protocol=https"
SRC_URI:append = " file://0001-hsm-add-pkcs11-provider-signing.patch"
