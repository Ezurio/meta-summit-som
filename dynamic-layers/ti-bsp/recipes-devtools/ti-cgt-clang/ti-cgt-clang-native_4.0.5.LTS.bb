SUMMARY = "TI Arm Clang compiler tools"
DESCRIPTION = "Prebuilt host compiler used to build TI Arm R5 firmware"
LICENSE = "TI-TSPA & Apache-2.0-with-LLVM-exception"

inherit native

CGT_NAME = "ti-cgt-armllvm_${PV}"
CGT_INSTALLER = "ti_cgt_armllvm_${PV}_linux-x64_installer.bin"

SRC_URI = "https://dr-download.ti.com/software-development/ide-configuration-compiler-or-debugger/MD-ayxs93eZNN/${PV}/${CGT_INSTALLER};name=cgt;unpack=0"
SRC_URI[cgt.sha256sum] = "4aa30c21d09855b8951cdaa3232a7536e247c085798794a99fdfc79297bab7b5"

S = "${UNPACKDIR}"

LIC_FILES_CHKSUM = "file://${CGT_NAME}/TI_Arm_Clang_Compiler_4.0.5_manifest.html;md5=a9111ca522c49778946491c1067b06f8"

COMPATIBLE_HOST = "(x86_64.*)-linux"

do_extract() {
    install -m 0755 "${DL_DIR}/${CGT_INSTALLER}" "${UNPACKDIR}/${CGT_INSTALLER}"
    "${UNPACKDIR}/${CGT_INSTALLER}" \
        --prefix "${UNPACKDIR}" \
        --mode unattended
}
addtask extract after do_unpack before do_patch

do_configure[noexec] = "1"
do_compile[noexec] = "1"

do_install() {
    install -d "${D}${libexecdir}/ti-cgt-clang"
    cp -a "${UNPACKDIR}/${CGT_NAME}/." "${D}${libexecdir}/ti-cgt-clang/"
}

FILES:${PN} = "${libexecdir}/ti-cgt-clang"

INHIBIT_PACKAGE_DEBUG_SPLIT = "1"
INHIBIT_PACKAGE_STRIP = "1"
INHIBIT_SYSROOT_STRIP = "1"
INSANE_SKIP:${PN} += "already-stripped file-rdeps libdir staticdev"
