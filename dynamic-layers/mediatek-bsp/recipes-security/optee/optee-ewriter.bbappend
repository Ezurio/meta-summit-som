FILESEXTRAPATHS:prepend := "${THISDIR}/${PN}:"

SRC_URI:summit-internal = "git://github.com/rfpros//optee-ewriter.git;protocol=https;branch=main"
SRC_URI:append = " \
    file://0001-refresh-fsource-patch-for-linux-6.6.patch \
    file://0002-retarget-vendor-device-tree-patch.patch \
"

do_install:append() {
    install -d "${D}${datadir}/optee-ewriter/efuse/mtk-fsource"

    install -m 0644 \
        "${S}/efuse/mtk-fsource/"*.patch \
        "${D}${datadir}/optee-ewriter/efuse/mtk-fsource/"

    install -d "${D}${datadir}/optee-ewriter/device-tree-patches"
    install -m 0644 \
        "${S}/efuse/mtk-fsource/"*-dts-*.patch \
        "${D}${datadir}/optee-ewriter/device-tree-patches/"
}

SYSROOT_DIRS += "${datadir}/optee-ewriter/efuse/mtk-fsource ${datadir}/optee-ewriter/device-tree-patches"
