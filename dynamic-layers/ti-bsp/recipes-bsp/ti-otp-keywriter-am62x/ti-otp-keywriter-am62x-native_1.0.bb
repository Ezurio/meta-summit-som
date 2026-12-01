SUMMARY = "TI OTP keywriter support files for AM62x"
DESCRIPTION = "TI system firmware and board configuration used to build the AM62x R5 keywriter"
LICENSE = "BSD-3-Clause & TI-TSPA"

inherit summit-platform-version native features_check

DISTRO_FEATURES_FILTER_NATIVE:append = " summitsom-keywriter"
REQUIRED_DISTRO_FEATURES = "summitsom-keywriter"

# TI distributes these sources under NDA. Downstream users must override
# SRC_URI from their own metadata layer with an authorized source.
SRC_URI = "${SUMMIT_INTERNAL_GIT_URI}/ti-otp-keywriter-am62x.git;${SUMMIT_INTERNAL_GIT_SUFFIX}"

LIC_FILES_CHKSUM = "file://manifest/am62x/Sitara%20SDK%20keywriter%20package_12.00.00_manifest.html;md5=f1b3b94983f973687bf33a6602b58b69"

do_install() {
    install -d "${D}${datadir}/ti-otp-keywriter-am62x"
    cp -a "${S}/"* "${D}${datadir}/ti-otp-keywriter-am62x/"
}

FILES:${PN} = "${datadir}/ti-otp-keywriter-am62x"
