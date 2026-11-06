SUMMARY = "Summit SOM Rescue USB Boot initramfs Helper Image"
DESCRIPTION = "Summit SOM Rescue Manufacturing Provisioning USB Boot initramfs Helper Image"

## WARNING: This recipe is not intended to be built directly. 
# It is used as a helper for the summitsom-initramfs-main image.

LICENSE = "Ezurio-Clause"

inherit core-image serial-autologin-root

export IMAGE_BASENAME = "${PN}"

REQUIRED_DISTRO_FEATURES += "summitsom-rescue-initramfs"

# Required for use as INITRAMFS_IMAGE
INITRAMFS_FSTYPES = "squashfs-zst"
IMAGE_FSTYPES = "${INITRAMFS_FSTYPES}"
IMAGE_NAME_SUFFIX ?= ""

# Do not pollute the initramfs with unneeded rootfs features
IMAGE_FEATURES = "\
    allow-empty-password \
    allow-root-login \
    empty-root-password \
    read-only-rootfs \
    serial-autologin-root \
    "

# Minimal base packages
IMAGE_INSTALL += "\
    kernel-modules \
    ca-certificates \
    iproute2 \
    dhcpcd \
    summit-update \
    summit-usbgadget \
    busybox-syslog \
    ${@bb.utils.contains('MACHINE_FEATURES', 'optee', 'optee-client', '', d)} \
    "

IMAGE_INSTALL:append:summitsom-genio = " \
    ${@bb.utils.contains("MACHINE_FEATURES", "optee-efuse", "optee-ewriter", "", d)} \
    "
