FILESEXTRAPATHS:prepend := "${THISDIR}/${PN}:"

SRC_URI:append:summitsom = " file://0001-populate-volatile-always-create-tmp-file.patch"
