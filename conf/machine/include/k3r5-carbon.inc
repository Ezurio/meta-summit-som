#@TYPE: Machine
#@NAME: Carbon AM6xx
#@SOC: AM62x, AM67x
#@DESCRIPTION: Machine configuration for Carbon AM6xx R5
#@MAINTAINER: Boris Krasnovskiy <Boris.Krasnovskiy@ezurio.com>

MACHINEOVERRIDES =. "summitsom:"

require conf/machine/include/u-boot-summit.inc

TI_PREFERRED_BSP = "ti-6_18"

BSP_BOOTLOADER_PROVIDER:bsp-ti-6_18 = "u-boot-ti-summit"
BSP_BOOTLOADER_VERSION:bsp-ti-6_18 = "%"

SERIAL_CONSOLES = "115200;ttyS2"

IMAGE_FSTYPES = ""

IMAGE_CLASSES += "dm-verity"

FIT_PAD_ALG = "pss"
FIT_HASH_ALG = "sha512"
FIT_SIGN_ALG = "rsa4096"

require conf/machine/include/summit-signing-keys.inc

# Must match the A53 machine: binman signs tiboot3.bin with ${SIG_KEY_PATH}/smpk.key.
SIG_SUPPORT_PATH ?= "${SUMMIT_SOM_KEYS_DIR}/carbon"
SIG_KEY_PATH_LOCAL = "${SIG_SUPPORT_PATH}"
CLOUD_HSM_REQUIRED_ROLES = "KEY FIT UPDATE DERIVE"
SUMMIT_DERIVED_KEYS = "${SUMMIT_TI_DERIVED_KEYS}"

UBOOT_SIGN_KEYNAME = "dev"
UBOOT_SIGN_KEYDIR = "${SIG_KEY_PATH}"

# The R5 SPL gets its own key from binman (u-boot-spl-pubkey-dtb in the R5
# binman dtsi). uboot-sign would only put the key into u-boot.dtb, which the R5
# does not use, and deploy it over the A53 one.
UBOOT_SIGN_ENABLE = "0"

# It's needed to equalize hash for tclib-baremetal with tclib-glibc
# and as such have sstate cache reuse for native recipies
CXXFLAGS:append = " -fvisibility-inlines-hidden"
