FILESEXTRAPATHS:prepend := "${THISDIR}/${PN}:"

SRC_URI:append:summitsom = "\
    file://NITROGEN_IMX95_LPDDR5_6400MTS_timing.c \
    file://NITROGEN_IMX95_LPDDR5_6400MTS_ecc_timing.c \
    file://0001-ddr-hooks-for-run-time-memory-variant-detection.patch \
    file://0002-ddr-add-run-time-memory-variant-detection.patch \
    file://0003-linker-drop-setting-bss-address-as-function-of-stac.patch \
    "

# The memory is detected at run time (MR8 and the ranks). The timing file of
# OEI_DDR_CONFIG is the largest memory, the smaller ones are the patches in
# <OEI_DDR_CONFIG>_variants.c, the code is in summit_ddr.c (patches above).

python do_patch:append:summitsom () {
    bb.utils.copyfile(
        d.expand("${WORKDIR}/NITROGEN_IMX95_LPDDR5_6400MTS_timing.c"), 
        d.expand("${S}/boards/mx95lp5/ddr/NITROGEN_IMX95_LPDDR5_6400MTS_timing.c"), 
        True)
    bb.utils.copyfile(
        d.expand("${WORKDIR}/NITROGEN_IMX95_LPDDR5_6400MTS_ecc_timing.c"), 
        d.expand("${S}/boards/mx95lp5/ddr/NITROGEN_IMX95_LPDDR5_6400MTS_ecc_timing.c"), 
        True)
}
