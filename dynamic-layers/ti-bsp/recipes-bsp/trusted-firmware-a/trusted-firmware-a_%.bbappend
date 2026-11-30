FILESEXTRAPATHS:prepend:summitsom := "${THISDIR}/files:"

SRC_URI:append:am62lxx:summitsom = " \
    file://am62lx_carbon_2g_lp4_50_800.h \
    file://0001-feat-ti-k3low-add-AM62Lx-DDR-memory-size-variants.patch \
    file://0002-feat-ti-k3low-autodetect-the-AM62Lx-DDR-size-from-MR.patch \
    ${@bb.utils.contains('DISTRO_FEATURES', 'summitsom-keywriter', 'file://0003-feat-ti-log-keywriter-debug-response.patch', '', d)} \
    "

# The 2GB table is the base, the 1GB and 512MB variants patch the registers
# that depend on the density. The size is detected from LPDDR4 MR8.
EXTRA_OEMAKE:append:am62lxx:summitsom = "\
    DDR_CFG_HEADER=${UNPACKDIR}/am62lx_carbon_2g_lp4_50_800.h \
    "

# Falcon boot: BL31 starts the kernel the R5 SPL loaded, not U-Boot. It is at
# the load address of the kernel FIT, and the DT is where the SPL puts it
# (CONFIG_SPL_PAYLOAD_ARGS_ADDR). meta-ti does the same for its ti-falcon.
EXTRA_OEMAKE:append:summit-falcon = " PRELOADED_BL33_BASE=0x82000000 K3_HW_CONFIG_BASE=0x88000000"
