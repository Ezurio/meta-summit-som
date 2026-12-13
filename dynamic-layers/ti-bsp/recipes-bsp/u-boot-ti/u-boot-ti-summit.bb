require recipes-bsp/u-boot/u-boot-ti.inc

inherit summit-platform-version

CVE_PRODUCT = "u-boot:u-boot denx:u-boot"
CVE_VERSION = "${SUMMIT_UBOOT_CVE_VERSION}"

SUMMARY = "Summit U-Boot for TI devices"

# EFI capsule updates are not used, so mkeficapsule (gnutls) is not needed
DEPENDS:remove = "gnutls-native"

UBOOT_GIT_URI = "${SUMMIT_EXTERNAL_GIT_URI}/u-boot-som.git"
UBOOT_GIT_URI:summit-internal = "${SUMMIT_INTERNAL_GIT_URI}/cp_linux-u-boot-som60.git"

UBOOT_GIT_PROTOCOL = "${SUMMIT_EXTERNAL_GIT_PROTOCOL}"
UBOOT_GIT_PROTOCOL:summit-internal = "${SUMMIT_INTERNAL_GIT_PROTOCOL}"

UBOOT_GIT_BRANCH = "${SUMMIT_PLATFORM_BRANCH}"

# Binman signs tiboot3, tispl and u-boot.img (custMpk) with the SMPK.
export KEY_PATH = "${SIG_KEY_PATH}/smpk.key"

# binman reads the public keys that it adds to the DTB of the SPL (dev.crt for
# the kernel FIT) from here. This later make argument overrides the first
# BINMAN_INDIRS in EXTRA_OEMAKE.
EXTRA_OEMAKE:append = " 'BINMAN_INDIRS=${BINMAN_INDIRS} ${SIG_KEY_PATH}'"

# With ENCRYPTED_BOOT = "1" binman also encrypts the images that it signs in
# tispl.bin and u-boot.img with the SMEK, and the SBL of the combined ROM
# certificate of tiboot3.bin. The SMEK must be programmed in the device fuses.
export TI_ENC_KEY_PATH = "${@'${SIG_KEY_PATH}/smek.key' if d.getVar('ENCRYPTED_BOOT') == '1' else ''}"

ENV_INCLUDE = ""
ENV_INCLUDE:k3 = "recipes-bsp/u-boot-summit/u-boot-summit-env.inc"

require ${ENV_INCLUDE}

# In falcon boot only the R5 SPL verifies the kernel, the A53 build has no SPL
# or U-Boot in use
FIT_SIG_INCLUDE = "recipes-bsp/u-boot-summit/u-boot-summit-kernel-fit-sig.inc"
FIT_SIG_INCLUDE:k3:summit-falcon = ""

require ${FIT_SIG_INCLUDE}

inherit ${@oe.utils.ifelse( \
    '${CLOUD_HSM_BACKEND}', \
    'ti-uboot-key-provider-sign', \
    '')}

SRC_URI:append:summitsom-usb-boot = " \
    file://uboot-carbon-mfg.cfg \
"

SRC_URI:append:summitsom-usb-boot:am62lxx = " \
    file://uboot-mfg.cfg \
"

SRC_URI:append:summitsom = " \
    ${@bb.utils.contains('MACHINE_FEATURES', 'optee', '', 'file://no-optee.cfg', d)} \
"

do_deploy:append:k3r5() {
    if [ "${SECURE_BOOT}" = "1" ]; then
        ln -sf tiboot3-*-hs-carbon.bin "${DEPLOYDIR}/tiboot3.bin"
    fi
}

COMPATIBLE_MACHINE = "(ti-soc)"
