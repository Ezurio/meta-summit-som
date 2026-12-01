SUMMARY = "TI MCU+ SDK for AM62x"
DESCRIPTION = "Prebuilt host SDK used to build AM62x R5 firmware"
LICENSE = "BSD-3-Clause & MIT & TI-TSPA"

inherit native

SDK_NAME = "mcu_plus_sdk_am62x_${@d.getVar('PV').replace('.', '_')}"
SDK_INSTALLER = "${SDK_NAME}-linux-x64-installer.run"

SRC_URI = "https://dr-download.ti.com/software-development/software-development-kit-sdk/MD-IIN1zFBAlS/${PV}/${SDK_INSTALLER};name=sdk;unpack=0"
SRC_URI[sdk.sha256sum] = "fbe7ba69a40ddcdbf601bf0b31bfcee77b53b1de84e5f5a577816497447c6d81"

S = "${UNPACKDIR}"

LIC_FILES_CHKSUM = "file://${SDK_NAME}/docs/mcu_plus_sdk_am62x_manifest.html;md5=b2261043f99c83350816fbd39fa8d9db"

COMPATIBLE_HOST = "(x86_64.*)-linux"

do_extract() {
    install -m 0755 "${DL_DIR}/${SDK_INSTALLER}" "${UNPACKDIR}/${SDK_INSTALLER}"
    "${UNPACKDIR}/${SDK_INSTALLER}" \
        --prefix "${UNPACKDIR}" \
        --mode unattended
}
addtask extract after do_unpack before do_patch

do_configure[noexec] = "1"
do_compile[noexec] = "1"

do_install() {
    install -d "${D}${libexecdir}/ti-mcu-plus-sdk"
    cp -a "${UNPACKDIR}/${SDK_NAME}/." "${D}${libexecdir}/ti-mcu-plus-sdk/"
}

FILES:${PN} = "${libexecdir}/ti-mcu-plus-sdk"

INHIBIT_PACKAGE_DEBUG_SPLIT = "1"
INHIBIT_PACKAGE_STRIP = "1"
INHIBIT_SYSROOT_STRIP = "1"
INSANE_SKIP:${PN} += "already-stripped file-rdeps libdir staticdev"
