# NXP HAB4 + FIT image signing via a Cloud-HSM key provider.
#
# HAB4 CSF and image signing use SPSDK's direct PKCS#11 provider; mkimage signs
# the FIT with the PKCS#11 wrapper in SIG_KEY_PATH.

inherit uboot-key-provider-common

DEPENDS:append = " python3-spsdk-pkcs11-native"

SPSDK_HAB_CSF_SIGNER = "${@summit_key_provider_spsdk_signer(d, d.getVar('HSM_CSF_KEY_ID'))}"
SPSDK_HAB_IMG_SIGNER = "${@summit_key_provider_spsdk_signer(d, d.getVar('HSM_IMG_KEY_ID'))}"

python () {
    if d.getVar('CLOUD_HSM_BACKEND'):
        d.setVarFlag('do_compile', 'network', '1')
}

# The staged DEK is plaintext; cleandirs also removes one left by a failed run.
do_compile[cleandirs] += "${B}/summit-hab4-dek"

do_compile:prepend() {
    summit_key_provider_setup_env
    if [ "${ENCRYPTED_BOOT}" = "1" ]; then
        dek_dir="${B}/summit-hab4-dek"
        install -d -m 0700 "$dek_dir"
        [ -f "${SIG_KEY_PATH}/dek.bin" ] || \
            bbfatal "No derived DEK found in SIG_KEY_PATH (${SIG_KEY_PATH})"
        [ -f "${SIG_SUPPORT_PATH}/dek_blob.bin" ] || \
            bbfatal "No HAB DEK blob found in SIG_SUPPORT_PATH (${SIG_SUPPORT_PATH})"
        install -m 0600 "${SIG_KEY_PATH}/dek.bin" "$dek_dir/dek.bin" || \
            bbfatal "Could not stage derived DEK for HAB signing"
        install -m 0600 "${SIG_SUPPORT_PATH}/dek_blob.bin" "$dek_dir/dek_blob.bin" || \
            bbfatal "Could not stage HAB DEK blob for signing"
        export SPSDK_HAB_DEK_DIR="$dek_dir"
    fi
}

do_compile:append() {
    rm -rf "${B}/summit-hab4-dek"
}
