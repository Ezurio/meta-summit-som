FILESEXTRAPATHS:prepend:summitsom := "${THISDIR}/${PN}:${THISDIR}/files:"

SRC_URI:append:summitsom = " \
    file://0001-carbon-am62l-uboot.patch \
    file://0002-carbon-am62l-ddr-size-from-tfa.patch \
    file://0003-carbon-am62l-usb-serial-from-eeprom.patch \
    file://0004-fuse-null-subcommand.patch \
    file://0005-carbon-am62l-mac-cmd.patch \
    file://0006-carbon-am62l-sdio-pnp.patch \
    file://0007-binman-ti-secure-encrypt-content.patch \
    file://0008-binman-ti-secure-no-encrypt.patch \
    file://0009-binman-ti-secure-fit-content.patch \
    file://0010-spl-load-rom-authenticated-fit.patch \
    file://0011-carbon-am62l-spl-auth-fit.patch \
    file://0012-carbon-am62l-kernel-fit-sig.patch \
    file://0013-carbon-am62l-kernel-rom-auth.patch \
    file://0014-carbon-am62l-falcon.patch \
    file://0015-ti-dthev2-sha.patch \
    file://0016-carbon-am62l-sdio-pnp-spl-dt.patch \
    file://0017-carbon-am62l-bootargs-from-dt.patch \
    ${@bb.utils.contains('MACHINE_FEATURES', 'optee', '', 'file://no-optee.cfg', d)} \
    "

SRC_URI:append:summitsom-usb-boot = " \
    file://uboot-carbon-mfg.cfg \
"

SRC_URI:append:summitsom-usb-boot:am62lxx = " \
    file://uboot-mfg.cfg \
"

SRC_URI:append:am62lxx:summitsom = " \
    ${@bb.utils.contains('DISTRO_FEATURES', 'summitsom-keywriter', 'file://0006-carbon-am62l-enable-trace-debug.patch', '', d)} \
    "

# Binman signs tiboot3, tispl and u-boot.img (custMpk) with the SMPK.
# U-Boot 2026.01 reads SIGNING_KEY; older trees read KEY_PATH.
export SIGNING_KEY = "${SIG_KEY_PATH}/smpk.key"
export KEY_PATH = "${SIG_KEY_PATH}/smpk.key"
# With ENCRYPTED_BOOT = "1" binman also encrypts the images that it signs
# with ti-secure with the SMEK: the u-boot.img FIT images on AM62L, and the SBL
# (R5/bl1 in tiboot3.bin, ATF in tispl.bin) of the combined ROM certificates.
# The SMEK must be programmed in the device fuses.
export TI_ENC_KEY_PATH = "${@'${SIG_KEY_PATH}/smek.key' if d.getVar('ENCRYPTED_BOOT') == '1' else ''}"
# The AM62L binman also signs the u-boot.img FIT with custMpk and puts
# its public key in SPL; binman finds smpk.crt through BINMAN_INDIRS.
# This later make argument overrides the first BINMAN_INDIRS in EXTRA_OEMAKE.
EXTRA_OEMAKE:append = " 'BINMAN_INDIRS=${BINMAN_INDIRS} ${SIG_KEY_PATH}'"

DEPENDS:append:am62lxx:summitsom = "${@bb.utils.contains('DISTRO_FEATURES', 'summitsom-keywriter', ' ti-uboot-keywriter-am62lx', '', d)}"

KEYWRITER_FIRMWARE_DIR = "${STAGING_DIR_HOST}${nonarch_base_libdir}/firmware/ti-uboot-keywriter"
BINMAN_INDIRS:prepend:am62lxx:summitsom = "${@bb.utils.contains('DISTRO_FEATURES', 'summitsom-keywriter', '${KEYWRITER_FIRMWARE_DIR} ', '', d)}"

inherit ${@oe.utils.ifelse( \
    '${CLOUD_HSM_BACKEND}', \
    'ti-uboot-key-provider-sign', \
    '')}

require recipes-bsp/u-boot-summit/u-boot-summit-env.inc
require recipes-bsp/u-boot-summit/u-boot-summit-kernel-fit-sig.inc

# EFI capsule updates are not used, so mkeficapsule (gnutls) is not needed
DEPENDS:remove:summitsom = "gnutls-native"
