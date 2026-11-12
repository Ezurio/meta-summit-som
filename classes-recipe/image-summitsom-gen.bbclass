LICENSE = "MIT"

inherit core-image extrausers summit-kernel-fitimage serial-autologin-root

REQUIRED_MACHINE_FEATURES:append:summit-secure = " optee"

PASSWD = "\$5\$JJ/ksbVr4475qA49\$wzyEBumoH1YyHOG9OgKzjRKjwGVImxFDCu0m90hymoA"

EXTRA_USERS_PARAMS = "usermod -p '${PASSWD}' root;"

export IMAGE_BASENAME = "${PN}"
export IMAGE_BASENAME:summit-secure = "${PN}-secure"

IMAGE_ROOTFS_VERITY_TYPE = "squashfs-zst.verity"
IMAGE_ROOTFS_VERITY_NAME = "${IMAGE_LINK_NAME}.${IMAGE_ROOTFS_VERITY_TYPE}"
IMAGE_FSTYPES:append:summitsom = " ${IMAGE_ROOTFS_VERITY_TYPE}"

# fitImage is produced by the summit-kernel-fitimage.bbclass task graph
# (do_compile_fit/do_deploy_fit) as part of this image recipe itself rather
# than a separate kernel-fitimage recipe, so add it to
# IMAGE_BOOT_FILES/SWUPDATE_IMAGES here instead of requiring every machine
# .inc to list it. ":append" (unlike a plain "+=") is applied unconditionally
# after any machine-specific override (e.g. IMAGE_BOOT_FILES:k3) has already
# been resolved, so this still takes effect even for machines that fully
# override those variables.
#
# Reference this image's own PN-namespaced fitImage rather than the shared
# "kernel.itb" symlink (last deploy wins across images). wic renames it to
# kernel.itb in the boot partition; the sw-descriptions reference it by this
# name and set "path = kernel.itb" for the on-device name.
IMAGE_BOOT_FILES:append = " ${FIT_DEPLOY_FITIMAGE_NAME};kernel.itb"
SWUPDATE_IMAGES:append = " ${FIT_DEPLOY_FITIMAGE_NAME}"

#IMAGE_MACHINE_SUFFIX ?= ""
IMAGE_NAME_SUFFIX ?= ""

IMAGE_ROOTFS_EXTRA_SPACE = "0"

SUMMIT_CONSOLE_LOGGING ?= "quiet"

IMAGE_BOOTSTR = "bootside=\${bootside} ${SUMMIT_CONSOLE_LOGGING} init=/usr/sbin/pre-systemd-init.sh inittype=overlay"
IMAGE_BOOTSTR:remove:summit-secure = "inittype=overlay"

IMAGE_FEATURES = "\
    ssh-server-dropbear \
    allow-root-login \
    "

IMAGE_FEATURES:append:summit-secure = "\
    read-only-rootfs \
    "

IMAGE_INSTALL += "os-release"

ROOTFS_POSTPROCESS_COMMAND += "rootfs_os_release; "
ROOTFS_POSTPROCESS_COMMAND:append:disable-console-login = " disable_console_login;"

# Ensure os-release is available for rootfs_os_release.
# When systemd is the init manager it provides this file;
# with other init managers the standalone package is needed.
IMAGE_INSTALL:append = " os-release"

rootfs_os_release() {
    ver=${IMAGE_VERSION_SUFFIX}
    ver=${ver#-}
    sed -i -e "s,^ID=.*,ID=${IMAGE_BASENAME},g" "${IMAGE_ROOTFS}${libdir}/os-release"
    sed -i -e "s,0.0.0.0,${ver},g" "${IMAGE_ROOTFS}${libdir}/os-release"
    printf 'Summit SOM %s %s %s \\n \l\n' "${MACHINE}" "${IMAGE_BASENAME}" "${ver}" > "${IMAGE_ROOTFS}${sysconfdir}/issue"
    echo "Summit SOM ${MACHINE} ${IMAGE_BASENAME} ${ver} %h" > "${IMAGE_ROOTFS}${sysconfdir}/issue.net"
}

disable_console_login() {
    if ${@bb.utils.contains('DISTRO_FEATURES', 'systemd', 'true', 'false', d)}; then
        install -d "${IMAGE_ROOTFS}${sysconfdir}/systemd/system-generators"
        ln -sf /dev/null "${IMAGE_ROOTFS}${sysconfdir}/systemd/system-generators/systemd-getty-generator"
    else
        if [ -f "${IMAGE_ROOTFS}${sysconfdir}/inittab" ]; then
            sed -i '/getty/d' "${IMAGE_ROOTFS}${sysconfdir}/inittab"
        fi
    fi
}
ARCHIVE_NAME ?= "${IMAGE_BASENAME}-${MACHINE}-summit${IMAGE_VERSION_SUFFIX}"
ARCHIVE_WILDCARD ?= ""

addtask create_archive after do_image_complete before do_build

do_create_archive() {
    if echo "${IMAGE_VERSION_SUFFIX}" | grep -xEq '\-[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+' ; then
        tar --transform='s,.*/,,' -cvjhf "${DEPLOY_DIR_IMAGE}/${ARCHIVE_NAME}.tar.bz2" ${ARCHIVE_WILDCARD}
    fi
}

do_backup_runtime () {
    BACKUP_SECRET_DIR=${IMAGE_ROOTFS}/usr/share/factory/etc/secret
    BACKUP_MISC_DIR=${IMAGE_ROOTFS}/usr/share/factory/etc/misc

    mkdir -p "${BACKUP_SECRET_DIR}"
    for BACKUP_TARGET in "modem" "stunnel" "chrony" "summit-rcm"; do
        if [ -d "${IMAGE_ROOTFS}/etc/${BACKUP_TARGET}" ]; then
            mv "${IMAGE_ROOTFS}/etc/${BACKUP_TARGET}" "${BACKUP_SECRET_DIR}"
            ln -sf /data/secret/${BACKUP_TARGET} "${IMAGE_ROOTFS}/etc/${BACKUP_TARGET}"
        fi
    done

    mkdir -p "${BACKUP_SECRET_DIR}/NetworkManager"
    for SM_SUB_DIR in "certs" "system-connections"; do
        if [ -d "${IMAGE_ROOTFS}/etc/NetworkManager/${SM_SUB_DIR}" ]; then
            mv "${IMAGE_ROOTFS}/etc/NetworkManager/${SM_SUB_DIR}" "${BACKUP_SECRET_DIR}/NetworkManager"
        else
            mkdir -p "${BACKUP_SECRET_DIR}/NetworkManager/${SM_SUB_DIR}"
        fi
        ln -sf /data/secret/NetworkManager/${SM_SUB_DIR} "${IMAGE_ROOTFS}/etc/NetworkManager/${SM_SUB_DIR}"
    done

    ln -sf /data/secret/NetworkManager.state "${IMAGE_ROOTFS}/etc/NetworkManager/NetworkManager.state"

    mkdir -p "${BACKUP_MISC_DIR}"
    [ -f "${IMAGE_ROOTFS}/etc/timezone" ] && \
    mv -t "${BACKUP_MISC_DIR}" \
        "${IMAGE_ROOTFS}/etc/timezone" \
        "${IMAGE_ROOTFS}/etc/localtime" \
        "${IMAGE_ROOTFS}/etc/adjtime"

    ln -sf /data/misc/timezone "${IMAGE_ROOTFS}/etc/timezone"
    ln -sf /data/misc/localtime "${IMAGE_ROOTFS}/etc/localtime"
    ln -sf /data/misc/adjtime "${IMAGE_ROOTFS}/etc/adjtime"

    # Needed to satisfy preset_all on some rebuilds
    rm -rf "${IMAGE_ROOTFS}/etc/machine-id"

    #shellcheck disable=SC2115
    rm -rf "${IMAGE_ROOTFS}/media"
    ln -sf /run/media "${IMAGE_ROOTFS}/media"
}

ROOTFS_POSTPROCESS_COMMAND:append:summit-secure = " do_backup_runtime;"
