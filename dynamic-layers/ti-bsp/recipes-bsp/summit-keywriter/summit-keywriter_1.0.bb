SUMMARY = "Summit AM62x manufacturing keywriter"
DESCRIPTION = "R5 application used to provision keys into AM62x devices during manufacturing"
LICENSE = "CLOSED"

inherit summit-platform-version deploy features_check

SRC_URI = "${SUMMIT_INTERNAL_GIT_URI}/cp_linux-summit_keywriter.git;${SUMMIT_INTERNAL_GIT_SUFFIX}"

B = "${WORKDIR}/build"

DEPENDS = " \
    python3-native \
    ti-cgt-clang-native \
    ti-mcu-plus-sdk-native \
    ti-otp-keywriter-am62x-native \
"

REQUIRED_DISTRO_FEATURES = "summitsom-keywriter"

COMPATIBLE_MACHINE = "^am62-carbon$"

MCU_PLUS_SDK_PATH = "${B}/mcu-plus-sdk"
CG_TOOL_ROOT = "${RECIPE_SYSROOT_NATIVE}${libexecdir}/ti-cgt-clang"
OTP_KEYWRITER_PATH = "${RECIPE_SYSROOT_NATIVE}${datadir}/ti-otp-keywriter-am62x"

do_configure() {
    rm -rf "${B}"
    install -d "${B}/source" "${MCU_PLUS_SDK_PATH}"
    cp -a "${S}/." "${B}/source/"
    cp -a --reflink=auto \
        "${RECIPE_SYSROOT_NATIVE}${libexecdir}/ti-mcu-plus-sdk/." \
        "${MCU_PLUS_SDK_PATH}/"
    install -d "${MCU_PLUS_SDK_PATH}/source/security/sbl_keywriter"
    cp -a "${OTP_KEYWRITER_PATH}/." \
        "${MCU_PLUS_SDK_PATH}/source/security/sbl_keywriter/"
}

do_compile() {
    oe_runmake -C "${B}/source/ti-arm-clang" \
        MCU_PLUS_SDK_PATH="${MCU_PLUS_SDK_PATH}" \
        CG_TOOL_ROOT="${CG_TOOL_ROOT}" \
        PROFILE=release
}

do_deploy() {
    install -m 0644 \
        "${B}/source/ti-arm-clang/tiboot3.bin" \
        "${DEPLOYDIR}/tiboot3.bin.kw"
}

addtask deploy after do_compile before do_build

FILES:${PN} = ""
