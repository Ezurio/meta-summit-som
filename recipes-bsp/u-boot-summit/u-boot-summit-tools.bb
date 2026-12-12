SUMMARY = "Summit U-Boot Tools for Ezurio boards"
LICENSE = "GPL-2.0-or-later"
LIC_FILES_CHKSUM = "file://Licenses/README;md5=2ca5f2c35c8cc335f0a19756634782f1"
SECTION = "bootloaders"

require recipes-bsp/u-boot/u-boot-tools.inc

inherit pkgconfig summit-platform-version

CVE_PRODUCT = "u-boot:u-boot denx:u-boot"
CVE_VERSION = "${SUMMIT_UBOOT_CVE_VERSION}"

SRC_URI = "${SUMMIT_EXTERNAL_GIT_URI}/u-boot-som.git;${SUMMIT_EXTERNAL_GIT_SUFFIX}"
SRC_URI:summit-internal = "${SUMMIT_INTERNAL_GIT_URI}/cp_linux-u-boot-som60.git;${SUMMIT_INTERNAL_GIT_SUFFIX}"

SRC_URI:append = "${@oe.utils.ifelse( \
	'${CLOUD_HSM_BACKEND}', \
	' file://0002-rsa-sign-load-openssl-config-for-provider-support.patch', \
	'')}"
FILESEXTRAPATHS:prepend := "${THISDIR}/files:"

B = "${UNPACKDIR}/build"

DEPENDS += "flex-native bison-native python3-setuptools-native" 

PROVIDES:append:class-target = " u-boot-tools"
PROVIDES:append:class-native = " u-boot-tools-native"
PROVIDES:append:class-nativesdk = " nativesdk-u-boot-tools"

PROVIDES:append:class-target = " ${MLPREFIX}u-boot-dumpimage"
PROVIDES:append:class-native = " u-boot-dumpimage-native"

# Split dumpimage out of ${PN}-mkimage into its own package
PACKAGES += "${PN}-dumpimage"
FILES:${PN}-mkimage:remove = "${bindir}/uboot-dumpimage ${bindir}/dumpimage"
FILES:${PN}-dumpimage = "${bindir}/uboot-dumpimage ${bindir}/dumpimage"
RPROVIDES:${PN}-dumpimage += " ${MLPREFIX}u-boot-dumpimage"
RDEPENDS:${PN} += "${PN}-dumpimage"

# EFI capsule updates are not used: skip mkeficapsule, its only gnutls user.
# PROVIDES stays so recipes that DEPEND on u-boot-mkeficapsule-native still parse.
DEPENDS:remove = "gnutls"
SED_CONFIG_EFI:append = ' -e "s/CONFIG_TOOLS_MKEFICAPSULE=.*/# CONFIG_TOOLS_MKEFICAPSULE is not set/"'
PACKAGES:remove = "${PN}-mkeficapsule"
RDEPENDS:${PN}:remove = "${PN}-mkeficapsule"

do_install () {
	install -d ${D}${bindir}

	# mkimage
	install -m 0755 tools/mkimage ${D}${bindir}/uboot-mkimage
	ln -sf uboot-mkimage ${D}${bindir}/mkimage

	# mkenvimage
	install -m 0755 tools/mkenvimage ${D}${bindir}/uboot-mkenvimage
	ln -sf uboot-mkenvimage ${D}${bindir}/mkenvimage

	# dumpimage
	install -m 0755 tools/dumpimage ${D}${bindir}/uboot-dumpimage
	ln -sf uboot-dumpimage ${D}${bindir}/dumpimage

	# fit_check_sign
	install -m 0755 tools/fit_check_sign ${D}${bindir}/uboot-fit_check_sign
	ln -sf uboot-fit_check_sign ${D}${bindir}/fit_check_sign
}
