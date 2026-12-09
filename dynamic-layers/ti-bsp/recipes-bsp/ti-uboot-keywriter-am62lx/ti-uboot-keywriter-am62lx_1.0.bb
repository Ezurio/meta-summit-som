SUMMARY = "TI U-Boot keywriter for AM62Lx"
DESCRIPTION = "TI AM62Lx keywriter firmware for generating keywriter K3 boot artifacts"
LICENSE = "CLOSED"

inherit summit-platform-version features_check

REQUIRED_DISTRO_FEATURES = "summitsom-keywriter"

# TI distributes the keywriter sources under NDA. Downstream users must
# override SRC_URI from their own metadata layer with an authorized source.
SRC_URI = "${SUMMIT_INTERNAL_GIT_URI}/ti-uboot-keywriter-am62lx.git;${SUMMIT_INTERNAL_GIT_SUFFIX}"

PACKAGE_ARCH = "${MACHINE_ARCH}"

DEPENDS = "python3-native"

KEYWRITER_FIRMWARE_DIR = "${nonarch_base_libdir}/firmware/ti-uboot-keywriter"

do_install() {
    install -d "${D}${KEYWRITER_FIRMWARE_DIR}/ti-sysfw"
    nativepython3 "${S}/tools/copy_firmware_binaries.py" \
        am62lx "${D}${KEYWRITER_FIRMWARE_DIR}"
}

FILES:${PN} = "${KEYWRITER_FIRMWARE_DIR}"

COMPATIBLE_MACHINE = "^$"
COMPATIBLE_MACHINE:am62lxx = "am62lxx"
