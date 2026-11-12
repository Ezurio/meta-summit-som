FILESEXTRAPATHS:prepend := "${THISDIR}/${PN}:"

SRC_URI:append:summitsom = "\
    file://NITROGEN_IMX95_LPDDR5_6400MTS_timing.c \
    file://NITROGEN_IMX95_LPDDR5_6400MTS_ecc_timing.c \
    file://summit_ddr.c \
    file://summit_ddr.h \
    file://NITROGEN_IMX95_LPDDR5_6400MTS_timing_variants.c \
    file://NITROGEN_IMX95_LPDDR5_6400MTS_ecc_timing_variants.c \
    file://0001-ddr-hooks-for-run-time-memory-variant-detection.patch \
    "

# The memory is detected at run time (MR8 and the ranks). The timing file of
# OEI_DDR_CONFIG is the largest memory, the smaller ones are the patches in
# <OEI_DDR_CONFIG>_variants.c, the code is in summit_ddr.c.
EXTRA_OEMAKE:append:summitsom = " DDR_VARIANTS=1"

python do_patch:append:summitsom () {
    bb.utils.copyfile(
        d.expand("${UNPACKDIR}/NITROGEN_IMX95_LPDDR5_6400MTS_timing.c"), 
        d.expand("${S}/boards/mx95lp5/ddr/NITROGEN_IMX95_LPDDR5_6400MTS_timing.c"), 
        True)
    bb.utils.copyfile(
        d.expand("${UNPACKDIR}/NITROGEN_IMX95_LPDDR5_6400MTS_ecc_timing.c"), 
        d.expand("${S}/boards/mx95lp5/ddr/NITROGEN_IMX95_LPDDR5_6400MTS_ecc_timing.c"), 
        True)
    bb.utils.copyfile(
        d.expand("${UNPACKDIR}/NITROGEN_IMX95_LPDDR5_6400MTS_timing_variants.c"),
        d.expand("${S}/boards/mx95lp5/ddr/NITROGEN_IMX95_LPDDR5_6400MTS_timing_variants.c"),
        True)
    bb.utils.copyfile(
        d.expand("${UNPACKDIR}/NITROGEN_IMX95_LPDDR5_6400MTS_ecc_timing_variants.c"),
        d.expand("${S}/boards/mx95lp5/ddr/NITROGEN_IMX95_LPDDR5_6400MTS_ecc_timing_variants.c"),
        True)
    bb.utils.copyfile(
        d.expand("${UNPACKDIR}/summit_ddr.c"),
        d.expand("${S}/boards/mx95lp5/ddr/summit_ddr.c"),
        True)
    bb.utils.copyfile(
        d.expand("${UNPACKDIR}/summit_ddr.h"),
        d.expand("${S}/oei/ddr/summit_ddr.h"),
        True)
}
