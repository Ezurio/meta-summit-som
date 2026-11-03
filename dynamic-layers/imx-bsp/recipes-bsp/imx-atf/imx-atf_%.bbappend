FILESEXTRAPATHS:prepend := "${THISDIR}/files:"

SRC_URI:append:summitsom:mx8mm-generic-bsp = " \
    file://0001-imx8mm-uart4-a53.patch \
    file://0002-imx8mm-pass-spl-dtb-to-optee.patch \
    "

SRC_URI:append:summitsom:mx8mp-generic-bsp = " \
    file://0002-imx8mp-pass-spl-dtb-to-optee.patch \
    "

EXTRA_OEMAKE:append:summitsom:mx8mm-generic-bsp = " \
    BL32_BASE=0x56000000 \
    "

EXTRA_OEMAKE_EXTRA_BUILD:append:summitsom:mx8mm-generic-bsp = " \
    BL32_BASE=0x56000000 \
    "
