FILESEXTRAPATHS:prepend := "${THISDIR}/files:"

SRC_URI:append:summitsom:mx8mm-generic-bsp = " \
    file://0001-imx8mm-uart4-a53.patch \
    file://0002-imx8mm-pass-spl-dtb-to-optee.patch \
    "

SRC_URI:append:summitsom:mx8mp-generic-bsp = " \
    file://0002-imx8mp-pass-spl-dtb-to-optee.patch \
    "

SRC_URI:append:summitsom:mx91-generic-bsp = " \
    file://0002-imx91-pass-spl-dtb-to-optee.patch \
    "

SRC_URI:append:summit-falcon:mx91-generic-bsp = " \
    file://0003-imx91-move-saved-dram-timing.patch \
    "

SRC_URI:append:summitsom:mx93-generic-bsp = " \
    file://0002-imx93-pass-spl-dtb-to-optee.patch \
    "

SRC_URI:append:summitsom:mx95-generic-bsp = " \
    file://0002-imx95-pass-spl-dtb-to-optee.patch \
    "

SRC_URI:append:summitsom:mx952-generic-bsp = " \
    file://0003-imx952-add-bl31-params-parse-sources.patch \
    "

SRC_URI:append:summitsom:mx937-generic-bsp = " \
    file://0003-imx937-add-bl31-params-parse-sources.patch \
    "

EXTRA_OEMAKE:append:summitsom:mx8mm-generic-bsp = " \
    BL32_BASE=0x56000000 \
    "

EXTRA_OEMAKE_EXTRA_BUILD:append:summitsom:mx8mm-generic-bsp = " \
    BL32_BASE=0x56000000 \
    "

# ATF make does not notice changed make options (SPD=opteed with the optee
# feature). do_compile runs again whenever they change, start from a clean tree.
do_compile[cleandirs] += "${S}/build"
