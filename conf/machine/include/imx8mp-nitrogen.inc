#@TYPE: Machine
#@NAME: Nitrogen i.MX8M Plus
#@SOC: i.MX8MP
#@DESCRIPTION: Machine configuration for Nitrogen i.MX8M Plus
#@MAINTAINER: Boris Krasnovskiy <Boris.Krasnovskiy@ezurio.com>

MACHINEOVERRIDES =. "mx8mp:summitsom:hab4:"

require conf/machine/include/imx-base.inc
require conf/machine/include/arm/armv8a/tune-cortexa53.inc

# for better sstate cache reuse
DEFAULTTUNE:mx8m-generic-bsp = "armv8a-crc-crypto"

require conf/machine/include/u-boot-summit.inc
include ${@bb.utils.contains('BBFILE_COLLECTIONS', 'summit-radio', 'conf/machine/include/radio-stack.inc', '', d)}

MACHINE_FEATURES = "pci usbgadget usbhost alsa rtc optee screen touchscreen wifi bluetooth camera"

# Without a screen the GPU is not used, do not build the Vivante driver into the kernel
MACHINE_USES_VIVANTE_KERNEL_DRIVER_MODULE = "${@bb.utils.contains('MACHINE_FEATURES', 'screen', '0', '1', d)}"

SOC_DEFAULT_IMAGE_FSTYPES = ""

IMAGE_BOOT_FILES = "uboot.env"
SWUPDATE_IMAGES = "flash.bin uboot.env"

IMX_DEFAULT_BOOTLOADER:mx8m-generic-bsp = "u-boot-imx-summit"
IMX_DEFAULT_UBOOTTOOLS:imx-generic-bsp = "u-boot-summit-tools"

DDR_FIRMWARE_VERSION = "202006"
DDR_FIRMWARE_NAME = " \
    lpddr4_pmu_train_1d_dmem_${DDR_FIRMWARE_VERSION}.bin \
    lpddr4_pmu_train_1d_imem_${DDR_FIRMWARE_VERSION}.bin \
    lpddr4_pmu_train_2d_dmem_${DDR_FIRMWARE_VERSION}.bin \
    lpddr4_pmu_train_2d_imem_${DDR_FIRMWARE_VERSION}.bin \
"

SPL_BINARY = "spl/u-boot-spl.bin"

ATF_PLATFORM = "imx8mp"

SERIAL_CONSOLES = "115200;ttymxc1"

LOADADDR = ""
UBOOT_SUFFIX = "img"
UBOOT_BINARY = "flash.bin"
UBOOT_MAKE_TARGET = "all"
IMX_BOOT_SEEK = "32"

OPTEE_BIN_EXT = "8mp"
TEE_LOAD_ADDR = "0x56000000"

MACHINE_EXTRA_RDEPENDS += "${MACHINE_FIRMWARE}"
EXTRA_IMAGEDEPENDS += "virtual/bootloader"

IMX_DEFAULT_BSP = "nxp"

MACHINE_EXTRA_RRECOMMENDS:remove = "imx-m7-demos"

KERNEL_CLASSES = "kernel-fit-extra-artifacts"

KERNEL_IMAGETYPE = "Image"
KERNEL_IMAGETYPE:mx8-generic-bsp = "Image"
IMAGE_CLASSES += "dm-verity"

UBOOT_LOADADDRESS = "0x40400000"
UBOOT_ENTRYPOINT:mx8m-generic-bsp = "0x40400000"
UBOOT_DTB_LOADADDRESS = "0x43000000"
UBOOT_DTBO_LOADADDRESS = "0x43080000"

# The IVT and CSF go after the FIT (CONFIG_CSF_SIZE of U-Boot)
SUMMIT_KERNEL_ROM_AUTH_CSF_SIZE = "0x2000"

UBOOT_RD_LOADADDRESS = "0x48000000"

FIT_KERNEL_COMP_ALG = "lzo"
FIT_KERNEL_COMP_ALG_EXTENSION = ".lzo"

FIT_PAD_ALG = "pss"
FIT_HASH_ALG = "sha256"
FIT_SIGN_ALG = "rsa2048"

require conf/machine/include/summit-signing-keys.inc

SIG_SUPPORT_PATH ?= "${SUMMIT_SOM_KEYS_DIR}/nitrogen/hab4"
SIG_KEY_PATH_LOCAL = "${SIG_SUPPORT_PATH}/keys"
CLOUD_HSM_REQUIRED_ROLES = "CSF IMG FIT UPDATE ${SUMMIT_IMX_DERIVE_ROLE}"
SUMMIT_DERIVED_KEYS = "${SUMMIT_IMX_DERIVED_KEYS}"
UBOOT_SIGN_KEYDIR = "${SIG_KEY_PATH}"
UBOOT_SIGN_KEYNAME = "dev"
UBOOT_SIGN_ENABLE = "1"

UBOOT_ENV_OFFSET = "4128768"
EMMC_BOOT_OFFSET = "0"
EMMC_DEVICE = "0"
SD_DEVICE = "1"
