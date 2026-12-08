SUMMARY = "Summit U-Boot for Ezurio boards"
LICENSE = "GPL-2.0-or-later"
LIC_FILES_CHKSUM = "file://Licenses/README;md5=2ca5f2c35c8cc335f0a19756634782f1"

inherit summit-platform-version use-imx-security-controller-firmware

require recipes-bsp/u-boot/u-boot.inc
require recipes-bsp/u-boot-summit/u-boot-summit-env.inc

CVE_PRODUCT = "u-boot:u-boot denx:u-boot"
CVE_VERSION = "${SUMMIT_UBOOT_CVE_VERSION}"

SRC_URI = "${SUMMIT_EXTERNAL_GIT_URI}/u-boot-som.git;${SUMMIT_EXTERNAL_GIT_SUFFIX}"
SRC_URI:summit-internal = "${SUMMIT_INTERNAL_GIT_URI}/cp_linux-u-boot-som60.git;${SUMMIT_INTERNAL_GIT_SUFFIX}"

SRC_URI:append = " \
    ${@bb.utils.contains('MACHINE_FEATURES', 'optee', '', 'file://no-optee.cfg', d)} \
"

B = "${UNPACKDIR}/build"

PROVIDES += "u-boot"

DEPENDS += "\
    flex-native \
    bison-native \
    python3-setuptools-native \
    python3-pyelftools-native \
    ${IMX_EXTRA_FIRMWARE} \
    imx-atf \
    ${@bb.utils.contains('MACHINE_FEATURES', 'optee', 'optee-os', '', d)} \
    "

include ${@'u-boot-imx-summit-secure.inc' if 'summit-secure' in d.getVar('OVERRIDES').split(':') else ''}
include ${@'u-boot-imx-summit-rom-auth.inc' if d.getVar('SUMMIT_KERNEL_ROM_AUTH') == '1' and d.getVar('SECURE_BOOT') != '1' and ({'ahab', 'hab4'} & set(d.getVar('OVERRIDES').split(':'))) else ''}

# The defconfigs authenticate the kernel with the ROM, the FIT signature is
# requested with SUMMIT_KERNEL_ROM_AUTH = "0"
do_configure:append() {
    if [ "${SUMMIT_KERNEL_ROM_AUTH}" != "1" ]; then
        echo "CONFIG_SUMMIT_KERNEL_FIT_SIG=y" >> "${B}/.config"
    fi
}

do_compile[depends] += " \
    ${@' '.join('%s:do_deploy' % r for r in '${IMX_EXTRA_FIRMWARE}'.split() )} \
    imx-atf:do_deploy \
    "

ATF_MACHINE_NAME ?= "${@bb.utils.contains('MACHINE_FEATURES', 'optee', "bl31-${ATF_PLATFORM}.bin-optee", "bl31-${ATF_PLATFORM}.bin", d)}"

EXTRA_OEMAKE += " \
    ${@bb.utils.contains('MACHINE_FEATURES', 'optee', "TEE=${STAGING_LIBDIR}/firmware/tee-pager_v2.bin", '', d)} \
    BL31=${DEPLOY_DIR_IMAGE}/${ATF_MACHINE_NAME} \
    'BINMAN_INDIRS=${DEPLOY_DIR_IMAGE} ${SIG_KEY_PATH}' \
    BINMAN_VERBOSE=3 \
    KEY_PATH=${UBOOT_SIGN_KEYDIR}/${UBOOT_SIGN_KEYNAME}.key \
    "

# A TI build from a shared external source tree leaves a stale -ti-g<hash>
# .scmversion behind, which would override the version derived from git.
do_compile:prepend() {
    rm -f "${S}/.scmversion" "${B}/.scmversion"
}

do_compile:prepend:mx9-generic-bsp() {
    if ${@bb.utils.contains('MACHINE_FEATURES', 'optee', 'true', 'false', d)}; then
        ln -sf "${STAGING_LIBDIR}/firmware/tee-pager_v2.bin" "${B}/tee.bin"
    fi
    ln -sf "${DEPLOY_DIR_IMAGE}/${ATF_MACHINE_NAME}" "${B}/bl31.bin"
    # SECO_FIRMWARE_NAME may list several containers (e.g. i.MX95 B0 and B1)
    for fw in ${SECO_FIRMWARE_NAME}; do
        ln -sf "${DEPLOY_DIR_IMAGE}/$fw" "${B}/$fw"
    done
}

do_compile:prepend:mx95-generic-bsp() {
    ln -sf "${DEPLOY_DIR_IMAGE}/${SYSTEM_MANAGER_FIRMWARE_NAME}.bin" "${B}/m33_image.bin"
}

COMPATIBLE_MACHINE = "(imx-generic-bsp)"

# Optional, override the RAM variant chosen by the defconfig. Set it to the
# Kconfig symbol of the variant without CONFIG_, for example
# SUMMIT_UBOOT_DDR_CONFIG = "NITROGEN_IMX8MM_2GB"
# SUMMIT_UBOOT_DDR_CONFIG = "NITROGEN_IMX8MP_2GB_R1"
SUMMIT_UBOOT_DDR_CONFIG ?= ""

do_configure:append() {
    if [ -n "${SUMMIT_UBOOT_DDR_CONFIG}" ]; then
        echo "CONFIG_${SUMMIT_UBOOT_DDR_CONFIG}=y" > ${B}/ddr-variant.cfg
        merge_config.sh -m -O ${B} ${B}/.config ${B}/ddr-variant.cfg
        yes '' | oe_runmake -C ${S} O=${B} oldconfig
        grep -q "^CONFIG_${SUMMIT_UBOOT_DDR_CONFIG}=y" ${B}/.config || \
            bbfatal "SUMMIT_UBOOT_DDR_CONFIG ${SUMMIT_UBOOT_DDR_CONFIG} is not a valid choice for ${UBOOT_MACHINE}"
    fi
}
