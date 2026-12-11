#@TYPE: Machine
#@NAME: Nitrogen i.MX95
#@SOC: i.MX95
#@DESCRIPTION: Machine configuration for Nitrogen i.MX95
#@MAINTAINER: Boris Krasnovskiy <Boris.Krasnovskiy@ezurio.com>

MACHINEOVERRIDES =. "summitsom:ahab:"

require conf/machine/include/imx-base.inc
require conf/machine/include/arm/armv8-2a/tune-cortexa55.inc

require conf/machine/include/u-boot-summit.inc
include ${@bb.utils.contains('BBFILE_COLLECTIONS', 'summit-radio', 'conf/machine/include/radio-stack.inc', '', d)}

MACHINE_FEATURES = "pci usbgadget usbhost alsa rtc optee screen touchscreen wifi bluetooth camera"
MACHINE_FEATURES:append:use-nxp-bsp = " dpdk"

# meta-imx switches mx95 to its own qemu(-native) fork, which only adds Xen and
# vhost-user support. Using it without Xen rebuilds everything that depends on
# qemu-native (systemd, ...) when switching SoCs, so keep it only for Xen machines.
QEMUVERSION:mx95-nxp-bsp = "${@bb.utils.contains('MACHINE_FEATURES', 'xen', '10.2.5.imx', '10.2.0', d)}"

SOC_DEFAULT_IMAGE_FSTYPES = ""

IMAGE_BOOT_FILES = "uboot.env"
SWUPDATE_IMAGES = "flash.bin uboot.env"

UBOOT_PROVIDES_BOOT_CONTAINER = "1"
IMX_DEFAULT_BOOTLOADER:mx9-generic-bsp = "u-boot-imx-summit"
IMX_DEFAULT_UBOOTTOOLS:imx-generic-bsp = "u-boot-summit-tools"

DDR_FIRMWARE_VERSION = "202409"
DDR_FIRMWARE_NAME = " \
    lpddr5_dmem_v${DDR_FIRMWARE_VERSION}.bin \
    lpddr5_dmem_qb_v${DDR_FIRMWARE_VERSION}.bin \
    lpddr5_imem_v${DDR_FIRMWARE_VERSION}.bin \
    lpddr5_imem_qb_v${DDR_FIRMWARE_VERSION}.bin \
"

SPL_BINARY = "spl/u-boot-spl.bin"

ATF_PLATFORM = "imx95"

OEI_CORE   = "m33"
OEI_BOARD  = "mx95lp5"
OEI_DDR_CONFIG = "NITROGEN_IMX95_LPDDR5_6400MTS_timing"
OEI_DDR_CONFIG_ECC = "NITROGEN_IMX95_LPDDR5_6400MTS_ecc_timing"

DDR_TYPE   = "lpddr5"

SYSTEM_MANAGER_MONITOR_MODE ?= "0"

SERIAL_CONSOLES = "115200;ttyLP0"

LOADADDR = ""
UBOOT_SUFFIX = "img"
UBOOT_BINARY = "flash.bin"
UBOOT_MAKE_TARGET = "all"
IMX_BOOT_SEEK = "32"

MACHINE_EXTRA_RDEPENDS += "${MACHINE_FIRMWARE}"
EXTRA_IMAGEDEPENDS += "virtual/bootloader"

SOC_HAS_VIVANTE_KERNEL_DRIVER_SUPPORT:imxgpu = "0"

IMX_DEFAULT_BSP = "nxp"

MACHINE_EXTRA_RRECOMMENDS:remove = "imx-m33-demos"  

KERNEL_CLASSES = "kernel-fit-extra-artifacts"

KERNEL_IMAGETYPE = "Image"
KERNEL_IMAGETYPE:mx9-generic-bsp = "Image"
IMAGE_CLASSES += "dm-verity"

UBOOT_LOADADDRESS = "0x96000000"
UBOOT_ENTRYPOINT:mx95-generic-bsp = "0x96000000"
UBOOT_DTB_LOADADDRESS = "0x95000000"
UBOOT_DTBO_LOADADDRESS = "0x95080000"

UBOOT_RD_LOADADDRESS = "0x98000000"

FIT_KERNEL_COMP_ALG = "lzo"
FIT_KERNEL_COMP_ALG_EXTENSION = ".lzo"

FIT_PAD_ALG = "pss"
FIT_HASH_ALG = "sha256"
FIT_SIGN_ALG = "rsa2048"

require conf/machine/include/summit-signing-keys.inc

SIG_SUPPORT_PATH ?= "${SUMMIT_SOM_KEYS_DIR}/nitrogen/ahab"
SIG_KEY_PATH_LOCAL = "${SIG_SUPPORT_PATH}/keys"
CLOUD_HSM_REQUIRED_ROLES = "AHAB FIT UPDATE ${SUMMIT_IMX_DERIVE_ROLE}"
SUMMIT_DERIVED_KEYS = "${SUMMIT_IMX_DERIVED_KEYS}"
UBOOT_SIGN_KEYDIR = "${SIG_KEY_PATH}"
UBOOT_SIGN_KEYNAME = "dev"
UBOOT_SIGN_ENABLE = "1"

UBOOT_ENV_OFFSET = "4128768"
EMMC_BOOT_OFFSET = "0"
EMMC_DEVICE = "0"
SD_DEVICE = "1"
