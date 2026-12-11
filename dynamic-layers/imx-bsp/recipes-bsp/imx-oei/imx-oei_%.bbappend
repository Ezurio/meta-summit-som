FILESEXTRAPATHS:prepend := "${THISDIR}/${PN}:"

SUMMIT_OEI_SRC ??= ""

SUMMIT_OEI_SRC:mx95-generic-bsp = "\
    file://NITROGEN_IMX95_LPDDR5_6400MTS_timing.c \
    file://NITROGEN_IMX95_LPDDR5_6400MTS_ecc_timing.c \
    file://0001-ddr-hooks-for-run-time-memory-variant-detection.patch \
    file://0002-ddr-add-run-time-memory-variant-detection.patch \
    "

SUMMIT_OEI_SRC:mx952-generic-bsp = "\
    file://NITROGEN_IMX952_LPDDR5_6000MTS_timing.c \
    file://NITROGEN_IMX952_LPDDR5_6000MTS_ecc_timing.c \
    file://0001-imx952-ddr-hooks-for-run-time-memory-variant-detection.patch \
    file://0002-imx952-ddr-add-run-time-memory-variant-detection.patch \
    "

SUMMIT_OEI_SRC:mx937-generic-bsp = "\
    file://NITROGEN_IMX937_LPDDR5_4500MTS_timing.c \
    file://NITROGEN_IMX937_LPDDR5_4500MTS_ecc_timing.c \
    file://0001-imx937-ddr-hooks-for-run-time-memory-variant-detection.patch \
    file://0002-imx937-ddr-add-run-time-memory-variant-detection.patch \
    "

SRC_URI:append:summitsom = " ${SUMMIT_OEI_SRC}"

# The memory is detected at run time (MR8 and the ranks). The timing file of
# OEI_DDR_CONFIG is the largest memory, the smaller ones are the patches in
# <OEI_DDR_CONFIG>_variants.c, the code is in summit_ddr.c (patches above).

python do_patch:append:summitsom () {
    import os
    for config in (d.getVar("OEI_DDR_CONFIG"), d.getVar("OEI_DDR_CONFIG_ECC")):
        # Nothing to copy if the config is not set or is not one of ours
        src = d.expand("${UNPACKDIR}/%s.c" % config) if config else None
        if src and os.path.isfile(src):
            bb.utils.copyfile(
                src,
                d.expand("${S}/boards/${OEI_BOARD}/ddr/%s.c" % config),
                True)
}
