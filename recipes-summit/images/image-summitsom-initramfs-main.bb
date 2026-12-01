SUMMARY = "Summit SOM USB Boot Main initramfs Image"

LICENSE = "Ezurio-Clause"

SUMMIT_KEYWRITER_ENABLED = "0"
SUMMIT_KEYWRITER_ENABLED:am62-carbon = "${@bb.utils.contains('DISTRO_FEATURES', 'summitsom-keywriter', '1', '0', d)}"

inherit image ${@'summit-kernel-fitimage' if d.getVar('SUMMIT_KEYWRITER_ENABLED') != '1' else ''}

EXTRA_IMAGEDEPENDS:remove:am62-carbon = "${@'virtual/bootloader' if d.getVar('SUMMIT_KEYWRITER_ENABLED') == '1' else ''}"

python () {
    if d.getVar("SUMMIT_KEYWRITER_ENABLED") != "1":
        return

    dependencies = (d.getVarFlag("do_image", "mcdepends") or "").split()
    dependency = "mc::k3r5:virtual/bootloader:do_deploy"
    d.setVarFlag("do_image", "mcdepends", " ".join(dep for dep in dependencies if dep != dependency))
}

export IMAGE_BASENAME = "${PN}"
IMAGE_NAME_SUFFIX ?= ""

PACKAGE_INSTALL = ""
IMAGE_FEATURES = ""
IMAGE_INSTALL = ""

DEPENDS += "summit-image-tools"

# No rootfs/dm-verity on this initramfs image, so there's no boot script to embed.
FIT_UBOOT_ENV = ""

# Same for the kernel command line that the falcon machines read from the verity image
FIT_DTB_BOOTARGS_FILE = ""

ARCHIVE_NAME ?= "${INITRAMFS_IMAGE}-${MACHINE}-summit${IMAGE_VERSION_SUFFIX}"
ARCHIVE_DIR_NAME ?= "${INITRAMFS_IMAGE}"
ARCHIVE_PATH = "${DEPLOY_DIR_IMAGE}/${ARCHIVE_DIR_NAME}"

RESCUE_FILES:imx-generic-bsp = "flash.bin kernel.itb imx-ram.uuu"
RESCUE_FILES:k3 = "tiboot3.bin ${SPL_BINARYNAME} u-boot.${UBOOT_SUFFIX} kernel.itb ti-ram.sh 70-ezurio-usb.rules"
RESCUE_FILES:remove:am62-carbon = "${@'${SPL_BINARYNAME} u-boot.${UBOOT_SUFFIX} kernel.itb' if d.getVar('SUMMIT_KEYWRITER_ENABLED') == '1' else ''}"

K3_TIBOOT3_SOURCE = "tiboot3.bin"
K3_TIBOOT3_SOURCE:am62-carbon = "${@'tiboot3.bin.kw' if d.getVar('SUMMIT_KEYWRITER_ENABLED') == '1' else 'tiboot3.bin'}"

NORMAL_RESCUE_DEPENDENCIES = " \
    virtual/kernel:do_deploy \
    virtual/bootloader:do_deploy \
    ${PN}:do_link_fit \
    summit-image-tools:do_deploy \
"
RESCUE_DEPENDENCIES = "${NORMAL_RESCUE_DEPENDENCIES}"
RESCUE_DEPENDENCIES:am62-carbon = "${@'summit-keywriter:do_deploy summit-image-tools:do_deploy' if d.getVar('SUMMIT_KEYWRITER_ENABLED') == '1' else d.getVar('NORMAL_RESCUE_DEPENDENCIES')}"

addtask create_archive after do_image_complete before do_build

do_create_archive[depends] += "${RESCUE_DEPENDENCIES}"

do_create_archive:prepend:imx-generic-bsp() {
    cat > "${ARCHIVE_PATH}/manifest" <<EOF
machine=${MACHINE}
arch=imx
fit=kernel.itb
bootloaders=flash.bin
EOF
}

do_create_archive:prepend:k3() {
    if [ "${SUMMIT_KEYWRITER_ENABLED}" = "1" ]; then
        cat > "${ARCHIVE_PATH}/manifest" <<EOF
machine=${MACHINE}
arch=k3
security=HS-FS
bootloaders=tiboot3.bin
host-tool=ti-ram.sh
udev-rules=70-ezurio-usb.rules
EOF
    else
        cat > "${ARCHIVE_PATH}/manifest" <<EOF
machine=${MACHINE}
arch=k3
security=HS-FS
fit=kernel.itb
bootloaders=tiboot3.bin ${SPL_BINARYNAME} u-boot.${UBOOT_SUFFIX}
host-tool=ti-ram.sh
udev-rules=70-ezurio-usb.rules
EOF
    fi
}

do_create_archive:prepend() {
    # An empty INITRAMFS_IMAGE makes ARCHIVE_PATH == DEPLOY_DIR_IMAGE and the rm -rf below wipes it
    if [ -z "${ARCHIVE_DIR_NAME}" ]; then
        bbfatal "INITRAMFS_IMAGE is not set; build with a *-initramfs distro (e.g. DISTRO=summitsom-rescue-initramfs)"
    fi
    rm -rf "${ARCHIVE_PATH}"
    install -d "${ARCHIVE_PATH}"
    for file in ${RESCUE_FILES}; do
        source_file="${file}"
        if [ "${file}" = "tiboot3.bin" ]; then
            source_file="${K3_TIBOOT3_SOURCE}"
        fi
        cp -fL "${DEPLOY_DIR_IMAGE}/${source_file}" "${ARCHIVE_PATH}/${file}"
    done
}

do_create_archive() {
    (cd "${ARCHIVE_PATH}" && sha256sum ${RESCUE_FILES} >> manifest.sha256)

    if echo "${IMAGE_VERSION_SUFFIX}" | grep -xEq '\-[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+' ; then
        tar -cvjhf "${DEPLOY_DIR_IMAGE}/${ARCHIVE_NAME}.tar.bz2" \
            --transform="s,^${ARCHIVE_DIR_NAME},${ARCHIVE_NAME}," \
            -C "${DEPLOY_DIR_IMAGE}" "${ARCHIVE_DIR_NAME}"
    fi
}
