FILESEXTRAPATHS:prepend := "${THISDIR}/optee-os:"
SRC_URI:append:summitsom-genio = " file://0001-plat-mediatek-mt8370-console-baudrate-115200.patch"

RPMB_FS_DEV_ID ?= "${EMMC_DEVICE}"

EXTRA_OEMAKE:append:summitsom:mx8mm-generic-bsp = " \
    CFG_CORE_LARGE_PHYS_ADDR=y \
    CFG_CORE_ARM64_PA_BITS=36 \
    CFG_DDR_SIZE='UL(0x100000000)' \
    CFG_TZDRAM_START=0x56000000 \
    CFG_DTB_MAX_SIZE=0x20000 \
"

EXTRA_OEMAKE:append:summitsom:mx8mp-generic-bsp = " \
    CFG_DDR_SIZE='UL(0x200000000)' \
    CFG_DTB_MAX_SIZE=0x20000 \
"

EXTRA_OEMAKE:append:summitsom = " \
    CFG_TEE_CORE_LOG_LEVEL=1 \
    CFG_IN_TREE_EARLY_TAS='trusted_keys/f04a0fe7-1f5d-4b9b-abf7-619b85b4ce8c' \
    "

EXTRA_OEMAKE:append:summitsom-genio = " CFG_UART_ENABLE=y CFG_DT=y CFG_DTB_MAX_SIZE=0x4000"

#EXTRA_OEMAKE:append:summit-secure = "\
#	CFG_RPMB_FS=y \
#	CFG_RPMB_FS_DEV_ID=${RPMB_FS_DEV_ID} \
#	CFG_REE_FS=n \
#"

#EXTRA_OEMAKE:append:summit-secure-provision = "\
#	CFG_RPMB_WRITE_KEY=y \
#"
