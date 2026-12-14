# Wrap the kernel FIT in the format of the boot ROM of the SoC (HAB on i.MX8M,
# AHAB on i.MX9), for boot loaders built with CONFIG_SUMMIT_KERNEL_ROM_AUTH.
# With SECURE_BOOT it is signed (and encrypted) with the keys that signed the
# boot loader, instead of with a FIT signature, so the FIT is not signed by
# mkimage. Without SECURE_BOOT the boot loader does not authenticate it, so
# the FIT is only put in the same layout: an unsigned i.MX9 container made by
# mkimage, and the plain FIT on i.MX8M.
#
# Inherited by summit-kernel-fitimage when SUMMIT_KERNEL_ROM_AUTH is 1, for
# the hab4 and ahab machines. The wrapping is its own task between
# do_compile_fit and do_deploy_fit. It reads
# the FIT that mkimage wrote and writes fitImage.signed, which do_deploy_fit
# deploys as fitImage-${PN}, so a rerun never signs a signed file.

require conf/machine/include/summit-spsdk-family.inc
# The SPSDK_HAB_* inputs, the same as of the boot loader
require conf/machine/include/summit-hab4-keys.inc

SUMMIT_KERNEL_ROM_AUTH_TOOL = "${@'python3-spsdk-native' if d.getVar('SECURE_BOOT') == '1' else 'u-boot-tools-native'}"
DEPENDS += "${SUMMIT_KERNEL_ROM_AUTH_TOOL}"
do_sign_kernel_fit[depends] += "${SUMMIT_KERNEL_ROM_AUTH_TOOL}:do_populate_sysroot"

FIT_DEPLOY_SOURCE = "${B}/fitImage.signed"

# HAB authenticates the FIT as one blob, and the SPL reads it whole. The images
# are at an absolute position in it, as the SPL does not know where the data
# offsets start, the structure has to end before it.
SUMMIT_KERNEL_ROM_AUTH_DATA_POSITION ?= "0x5400"
FIT_EXTERNAL_DATA_OPTS:append:hab4 = " -p ${SUMMIT_KERNEL_ROM_AUTH_DATA_POSITION}"

# Empty signs with the key of spsdk_ahab.yaml in SIG_KEY_PATH
SUMMIT_KERNEL_ROM_AUTH_AHAB_SIGNER ?= ""
SUMMIT_KERNEL_ROM_AUTH_AHAB_SIGNER2 ?= ""
# The key provider sets up its environment
SUMMIT_KERNEL_ROM_AUTH_SETUP_ENV ?= ""

# The boot loader does not verify a FIT signature
FIT_KERNEL_SIGN_ENABLE = "0"

# With SECURE_BOOT the ROM authenticates the whole FIT, so the images have no
# hash nodes to verify. Without it nothing authenticates the FIT, and the
# boot loader checks the hashes.
python () {
    if d.getVar('SECURE_BOOT') == '1':
        d.setVar('FIT_HASH_ALG', '')
}

# A new key or certificate signs again
SUMMIT_KERNEL_ROM_AUTH_INPUTS:hab4 = "${SPSDK_HAB_SRK_TABLE}:True ${SPSDK_HAB_CSF_CERT}:True ${SPSDK_HAB_IMG_CERT}:True ${@d.getVar('SIG_SUPPORT_PATH') + '/dek.bin:True ' if d.getVar('ENCRYPTED_BOOT') == '1' and not d.getVar('CLOUD_HSM_BACKEND') else ''}${@d.getVar('SIG_SUPPORT_PATH') + '/dek_blob.bin:True' if d.getVar('ENCRYPTED_BOOT') == '1' else ''}"
SUMMIT_KERNEL_ROM_AUTH_INPUTS:ahab = "${SIG_SUPPORT_PATH}/spsdk_ahab.yaml:True"
do_sign_kernel_fit[file-checksums] = "${@d.getVar('SUMMIT_KERNEL_ROM_AUTH_INPUTS') if d.getVar('SECURE_BOOT') == '1' else ''}"

do_sign_kernel_fit[dirs] = "${B}"

# The FIT is signed for the load address of the boot loader, CONFIG_SYS_LOAD_ADDR,
# which is read from the config the boot loader deploys. The dependency on its
# do_deploy covers a change of it, so it needs no file checksum.
do_sign_kernel_fit[depends] += "virtual/bootloader:do_deploy"

python summit_kernel_rom_auth_load_addr() {
    import re
    config = os.path.join(d.getVar('DEPLOY_DIR_IMAGE'), 'u-boot-summit.config')
    with open(config) as f:
        found = re.search(r'^CONFIG_SYS_LOAD_ADDR=(.*)$', f.read(), re.M)
    if not found:
        bb.fatal('No CONFIG_SYS_LOAD_ADDR in %s' % config)
    d.setVar('CONFIG_SYS_LOAD_ADDR', found.group(1))
    # The shell of a task is parsed by bitbake, which has no $(( ))
    load = int(found.group(1), 0)
    d.setVar('SUMMIT_KERNEL_ROM_AUTH_CNTR_ADDR', '%#x' % (load + 0x2000))
    d.setVar('SUMMIT_KERNEL_ROM_AUTH_ROOM', str(int(d.getVar('UBOOT_LOADADDRESS'), 0) - load))
}
do_sign_kernel_fit[prefuncs] += "summit_kernel_rom_auth_load_addr"

# The override functions below need a base function to be shell tasks
do_sign_kernel_fit() {
    bbfatal "No ROM signing of the kernel FIT for this SoC"
}

do_sign_kernel_fit:hab4() {
    if [ "${SECURE_BOOT}" != "1" ]; then
        # The boot loader runs the FIT at its start, with no HAB check
        cp "${B}/fitImage" "${B}/fitImage.signed"
        return
    fi

    ${SUMMIT_KERNEL_ROM_AUTH_SETUP_ENV}

    # The subshell keeps the DEK cleanup trap separate from BitBake's task trap.
    (
    ENCRYPT_OPT=""
    if [ "${ENCRYPTED_BOOT}" = "1" ]; then
        DEK_DIR="${SIG_SUPPORT_PATH}"
        if [ -n "${CLOUD_HSM_BACKEND}" ]; then
            DEK_DIR="${B}/summit-hab4-dek"
            trap 'rm -rf "${B}/summit-hab4-dek" || bbfatal "Could not remove the staged HAB DEK"' 0
            install -d -m 0700 "$DEK_DIR"
            [ -f "${SIG_KEY_PATH}/dek.bin" ] || \
                bbfatal "No derived DEK found in SIG_KEY_PATH (${SIG_KEY_PATH})"
            [ -f "${SIG_SUPPORT_PATH}/dek_blob.bin" ] || \
                bbfatal "No HAB DEK blob found in SIG_SUPPORT_PATH (${SIG_SUPPORT_PATH})"
            install -m 0600 "${SIG_KEY_PATH}/dek.bin" "$DEK_DIR/dek.bin" || \
                bbfatal "Could not stage derived DEK for HAB signing"
            install -m 0600 "${SIG_SUPPORT_PATH}/dek_blob.bin" "$DEK_DIR/dek_blob.bin" || \
                bbfatal "Could not stage HAB DEK blob for signing"
        fi
        ENCRYPT_OPT="--encrypt --dek-dir ${DEK_DIR}"
    fi
    # shellcheck disable=SC2086 # the paths have no spaces
    spsdk-kernel-fit-sign.py hab \
        --input "${B}/fitImage" \
        --output "${B}/fitImage.signed" \
        --address "${CONFIG_SYS_LOAD_ADDR}" \
        --csf-size "${SUMMIT_KERNEL_ROM_AUTH_CSF_SIZE}" \
        --srk-table "${SPSDK_HAB_SRK_TABLE}" \
        --csf-cert "${SPSDK_HAB_CSF_CERT}" \
        --img-cert "${SPSDK_HAB_IMG_CERT}" \
        --csf-signer "${SPSDK_HAB_CSF_SIGNER}" \
        --img-signer "${SPSDK_HAB_IMG_SIGNER}" \
        $ENCRYPT_OPT
    )
}

do_sign_kernel_fit:ahab() {
    if [ "${SECURE_BOOT}" != "1" ]; then
        # The default container version puts the FIT at 0x2000, as SPSDK does
        printf 'BOOT_FROM sd\nSOC_TYPE IMX9\nCONTAINER\nIMAGE a55 fitImage %s\n' \
            "${SUMMIT_KERNEL_ROM_AUTH_CNTR_ADDR}" > "${B}/fitImage.container.cfg"
        mkimage -T imx8image -n "${B}/fitImage.container.cfg" \
            -d "${B}/fitImage" "${B}/fitImage.signed"
    else
        ${SUMMIT_KERNEL_ROM_AUTH_SETUP_ENV}

        signer_option=--signer
        signer="${SUMMIT_KERNEL_ROM_AUTH_AHAB_SIGNER}"
        if [ -z "$signer" ]; then
            signer_option=--key-dir
            signer="${SIG_KEY_PATH}"
        fi
        signer2="${SUMMIT_KERNEL_ROM_AUTH_AHAB_SIGNER2}"
        encrypt=""
        dek=""
        if [ "${ENCRYPTED_BOOT}" = "1" ]; then
            encrypt=1
            if [ -n "${CLOUD_HSM_BACKEND}" ]; then
                dek="${SIG_KEY_PATH}/dek.bin"
            fi
        fi
        spsdk-kernel-fit-sign.py ahab \
            --input "${B}/fitImage" \
            --output "${B}/fitImage.signed" \
            --address "${CONFIG_SYS_LOAD_ADDR}" \
            --config "${SIG_SUPPORT_PATH}/spsdk_ahab.yaml" \
            --family "${SPSDK_FAMILY}" \
            --cert-dir "${SIG_SUPPORT_PATH}/crts" \
            "$signer_option" "$signer" \
            ${signer2:+--signer2 "$signer2"} \
            ${encrypt:+--encrypt} \
            ${dek:+--dek "$dek"}
    fi

    # The container is loaded below the kernel load address, and the kernel is
    # copied there out of it, so the container must end before it.
    room="${SUMMIT_KERNEL_ROM_AUTH_ROOM}"
    size=$(stat -c %s "${B}/fitImage.signed")
    if [ "$size" -gt "$room" ]; then
        bbfatal "The signed kernel FIT is $size bytes, over the $room bytes between its load address ${CONFIG_SYS_LOAD_ADDR} and the kernel at ${UBOOT_LOADADDRESS}"
    fi
}

addtask sign_kernel_fit after do_compile_fit before do_deploy_fit

inherit ${@oe.utils.ifelse( \
    '${CLOUD_HSM_BACKEND}', \
    'summit-kernel-fit-rom-auth-imx-key-provider', \
    '')}
