# Sign the kernel FIT for the secure boot ROM of the SoC (HAB on i.MX8M, AHAB
# on i.MX9), for boot loaders built with CONFIG_SUMMIT_IMX_KERNEL_ROM_AUTH. They
# authenticate the kernel with the keys that signed the boot loader, instead of
# with a FIT signature, so the FIT is not signed by mkimage.
#
# Inherited by summit-kernel-fitimage when SECURE_BOOT and SUMMIT_KERNEL_ROM_AUTH
# are 1, for the hab4 and ahab machines. The signing is its own task between
# do_compile_fit and do_deploy_fit. It reads
# the FIT that mkimage wrote and writes fitImage.signed, which do_deploy_fit
# deploys as fitImage-${PN}, so a rerun never signs a signed file.

require conf/machine/include/summit-spsdk-family.inc
# The SPSDK_HAB_* inputs, the same as of the boot loader
require conf/machine/include/summit-hab4-keys.inc

DEPENDS += "python3-spsdk-native"
do_sign_kernel_fit[depends] += "python3-spsdk-native:do_populate_sysroot"

FIT_DEPLOY_SOURCE = "${B}/fitImage.signed"

# The ROM authenticates the whole FIT, so its images are inside it
FIT_EXTERNAL_DATA_OPTS = ""

# Empty signs with the key of spsdk_ahab.yaml in SIG_KEY_PATH
SUMMIT_KERNEL_ROM_AUTH_AHAB_SIGNER ?= ""
SUMMIT_KERNEL_ROM_AUTH_AHAB_SIGNER2 ?= ""
# The key provider sets up its environment
SUMMIT_KERNEL_ROM_AUTH_SETUP_ENV ?= ""

# The boot loader does not verify a FIT signature
FIT_KERNEL_SIGN_ENABLE = "0"

# A new key or certificate signs again
SUMMIT_KERNEL_ROM_AUTH_INPUTS:hab4 = "${SPSDK_HAB_SRK_TABLE}:True ${SPSDK_HAB_CSF_CERT}:True ${SPSDK_HAB_IMG_CERT}:True ${@'${SIG_SUPPORT_PATH}/dek.bin:True ${SIG_SUPPORT_PATH}/dek_blob.bin:True' if d.getVar('SUMMIT_BOOT_ENCRYPT') == '1' else ''}"
SUMMIT_KERNEL_ROM_AUTH_INPUTS:ahab = "${SIG_SUPPORT_PATH}/spsdk_ahab.yaml:True"
do_sign_kernel_fit[file-checksums] = "${SUMMIT_KERNEL_ROM_AUTH_INPUTS}"

do_sign_kernel_fit[dirs] = "${B}"

# The FIT is signed for the load address of the boot loader, CONFIG_SYS_LOAD_ADDR
do_sign_kernel_fit[depends] += "virtual/bootloader:do_deploy"
do_sign_kernel_fit[file-checksums] += "${DEPLOY_DIR_IMAGE}/u-boot-summit.config:True"

python summit_kernel_rom_auth_load_addr() {
    import re
    config = os.path.join(d.getVar('DEPLOY_DIR_IMAGE'), 'u-boot-summit.config')
    with open(config) as f:
        found = re.search(r'^CONFIG_SYS_LOAD_ADDR=(.*)$', f.read(), re.M)
    if not found:
        bb.fatal('No CONFIG_SYS_LOAD_ADDR in %s' % config)
    d.setVar('CONFIG_SYS_LOAD_ADDR', found.group(1))
}
do_sign_kernel_fit[prefuncs] += "summit_kernel_rom_auth_load_addr"

# The override functions below need a base function to be shell tasks
do_sign_kernel_fit() {
    bbfatal "No ROM signing of the kernel FIT for this SoC"
}

do_sign_kernel_fit:hab4() {
    ${SUMMIT_KERNEL_ROM_AUTH_SETUP_ENV}

    ENCRYPT_OPT=""
    if [ "${SUMMIT_BOOT_ENCRYPT}" = "1" ]; then
        ENCRYPT_OPT="--encrypt --dek-dir ${SIG_SUPPORT_PATH}"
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
}

do_sign_kernel_fit:ahab() {
    ${SUMMIT_KERNEL_ROM_AUTH_SETUP_ENV}

    if [ -n "${SUMMIT_KERNEL_ROM_AUTH_AHAB_SIGNER}" ]; then
        SIGNER_OPT="--signer ${SUMMIT_KERNEL_ROM_AUTH_AHAB_SIGNER}"
    else
        SIGNER_OPT="--key-dir ${SIG_KEY_PATH}"
    fi
    if [ -n "${SUMMIT_KERNEL_ROM_AUTH_AHAB_SIGNER2}" ]; then
        SIGNER_OPT="$SIGNER_OPT --signer2 ${SUMMIT_KERNEL_ROM_AUTH_AHAB_SIGNER2}"
    fi
    if [ "${SUMMIT_BOOT_ENCRYPT}" = "1" ]; then
        SIGNER_OPT="$SIGNER_OPT --encrypt"
    fi
    # shellcheck disable=SC2086 # the signer strings have no spaces
    spsdk-kernel-fit-sign.py ahab \
        --input "${B}/fitImage" \
        --output "${B}/fitImage.signed" \
        --address "${CONFIG_SYS_LOAD_ADDR}" \
        --config "${SIG_SUPPORT_PATH}/spsdk_ahab.yaml" \
        --family "${SPSDK_FAMILY}" \
        --cert-dir "${SIG_SUPPORT_PATH}/crts" \
        $SIGNER_OPT

    # The container is loaded below the kernel load address, and the kernel is
    # copied there out of it, so the container must end before it.
    room=$(( ${UBOOT_LOADADDRESS} - ${CONFIG_SYS_LOAD_ADDR} ))
    size=$(stat -c %s "${B}/fitImage.signed")
    if [ "$size" -gt "$room" ]; then
        bbfatal "The signed kernel FIT is $size bytes, over the $room bytes between its load address ${CONFIG_SYS_LOAD_ADDR} and the kernel at ${UBOOT_LOADADDRESS}"
    fi
}

addtask sign_kernel_fit after do_compile_fit before do_deploy_fit

inherit ${@oe.utils.ifelse( \
    '${CLOUD_HSM_BACKEND}', \
    'summit-kernel-fit-rom-auth-key-provider', \
    '')}
