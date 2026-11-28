require conf/machine/include/summit-spsdk-family.inc

SRC_URI:append:mx95-generic-bsp = " \
    file://0001-imx8image-Set-signature-block-version-1-for-AHAB-V2.patch \
    "

SRC_URI:append = "${@oe.utils.ifelse( \
    '${CLOUD_HSM_BACKEND}', \
    ' file://0002-rsa-sign-load-openssl-config-for-provider-support.patch', \
    '')}"

# AHAB (imx9x): SPSDK PKCS#11 signer + FIT signing via nxpimage
inherit ${@oe.utils.ifelse( \
    '${CLOUD_HSM_BACKEND}', \
    'nxp-ahab-uboot-key-provider-sign', \
    '')}

DEPENDS:append = " \
    python3-spsdk-native \
    "

UBOOT_AHAB_AUTO_LOCK ?= "0"

do_configure:append() {
    echo "CONFIG_AHAB_BOOT=y" >> "${B}/.config"
    echo "CONFIG_SUMMIT_IMX_AUTO_CLOSE=y" >> "${B}/.config"

    if [ "${SUMMIT_KERNEL_ROM_AUTH}" = "1" ]; then
        # Explicit, as the defconfig values of the FIT signature stay otherwise
        echo "CONFIG_SUMMIT_IMX_KERNEL_ROM_AUTH=y" >> "${B}/.config"
        echo "# CONFIG_SUMMIT_IMX_KERNEL_FIT_SIG is not set" >> "${B}/.config"
        echo "# CONFIG_FIT_SIGNATURE is not set" >> "${B}/.config"
        echo "# CONFIG_SPL_FIT_SIGNATURE is not set" >> "${B}/.config"
    fi

    if [ "${UBOOT_AHAB_AUTO_LOCK}" = "1" ]; then
        echo "CONFIG_SUMMIT_IMX_AHAB_AUTO_LOCK=y" >> "${B}/.config"
    fi
}

# nxpimage ahab sign encrypts all the images of the OEM containers when the
# signing YAML has the encryption blob. So the blob stays with SUMMIT_BOOT_ENCRYPT,
# and goes without it, so the same spsdk_ahab.yaml serves both. The key files of
# the blob are in SIG_SUPPORT_PATH.
_ahab_boot_encrypt() {
    if [ "${SUMMIT_BOOT_ENCRYPT}" != "1" ]; then
        sed -i '/^blob:/,/^[^ #]/{/^blob:/d;/^[ #]/d;/^$/d}' "$1"
        return
    fi

    if ! grep -q '^blob:' "$1"; then
        bbfatal "SUMMIT_BOOT_ENCRYPT needs the encryption blob in '${SIG_SUPPORT_PATH}/spsdk_ahab.yaml'"
    fi

    for KEY in dek_key dek_keyblob; do
        FILE="$(sed -n "s|^ *$KEY: *||p" "$1")"
        if [ -n "$FILE" ] && [ -f "${SIG_SUPPORT_PATH}/$FILE" ]; then
            sed -i "s|^\( *$KEY:\).*|\1 ${SIG_SUPPORT_PATH}/$FILE|" "$1"
        fi
    done
}

# Signs the imx-boot flash.bin via nxpimage for AHAB platforms (mx9/mx8ulp/mx8qm).
# mx8m (HAB) images are signed by the binman/SPSDK adapter at build time instead.
#
# The signer line in spsdk_ahab.yaml is rewritten to a SPSDK SignatureProvider
# config string (type=file;file_path=...;password=...) so nxpimage resolves the
# key through SPSDK's plugin system. The key-provider class calls this helper
# when its backend does not supply the AHAB role.
do_sign_boot_image_local() {
    if [ ! -e "${SIG_SUPPORT_PATH}/spsdk_ahab.yaml" ]; then
        bbfatal "SPSDK config not found at '${SIG_SUPPORT_PATH}/spsdk_ahab.yaml'. " \
                "Ensure SIG_SUPPORT_PATH points at a PKI tree containing spsdk_ahab.yaml."
    fi

    if [ ! -e "${B}/flash.bin" ]; then
        bbfatal "imx-boot flash.bin is not available to sign"
    fi

    # Build the signer config string for the file-based signature provider.
    KEY_PASS_TXT="${SIG_KEY_PATH}/key_pass.txt"
    if [ -f "${KEY_PASS_TXT}" ]; then
        SIGNER_SED="s|^ *signer: *\(.*\)|signer: type=file;file_path=${SIG_KEY_PATH}/\1;password=${KEY_PASS_TXT}|"
    else
        SIGNER_SED="s|^ *signer: *\(.*\)|signer: type=file;file_path=${SIG_KEY_PATH}/\1|"
    fi

    # signer_#2 is the post-quantum (ML-DSA) signature of a V2 container. The
    # password only applies to an encrypted key.
    SIGNER2_SED=""
    KEY2="$(sed -n 's|^ *signer_#2: *||p' "${SIG_SUPPORT_PATH}/spsdk_ahab.yaml")"
    if [ -n "$KEY2" ]; then
        SIGNER2_CFG="type=file;file_path=${SIG_KEY_PATH}/$KEY2"
        if [ -f "${KEY_PASS_TXT}" ] && grep -q ENCRYPTED "${SIG_KEY_PATH}/$KEY2"; then
            SIGNER2_CFG="$SIGNER2_CFG;password=${KEY_PASS_TXT}"
        fi
        SIGNER2_SED="s|^ *signer_#2:.*|signer_#2: $SIGNER2_CFG|"
    fi

    # Prepare the signing YAML: set family, rewrite the signers to config
    # strings, and absolutize certificate paths in the SRK arrays.
    AHAB_SIGN_YAML="${B}/spsdk_ahab_sign.yaml"
    sed -e "s|^ *\(family:\).*|\1 ${SPSDK_FAMILY}|" \
        -e "${SIGNER_SED}" \
        ${SIGNER2_SED:+-e "${SIGNER2_SED}"} \
        -e "/srk_array/,/^[^ #]/{s#- \([^/][^ ]*\.\(pem\|pub\)\)#- ${SIG_SUPPORT_PATH}/crts/\1#}" \
        "${SIG_SUPPORT_PATH}/spsdk_ahab.yaml" > "${AHAB_SIGN_YAML}"

    _ahab_boot_encrypt "${AHAB_SIGN_YAML}"

    bbnote "AHAB signing flash.bin for ${SPSDK_FAMILY} via nxpimage"

    # Sign all OEM AHAB containers in flash.bin
    CRYPTOGRAPHY_OPENSSL_NO_LEGACY=1 \
    nxpimage ahab sign \
        -c "${AHAB_SIGN_YAML}" \
        -b "${B}/flash.bin" \
        -o "${B}/signed-flash.bin" \
        --force

    if [ ! -e "${B}/signed-flash.bin" ]; then
        bbfatal "AHAB signing failed -- signed-flash.bin was not produced"
    fi

    rm -f "${AHAB_SIGN_YAML}"

    _deploy_signed_flash_bin
}

do_sign_boot_image() {
    if [ -n "${HSM_AHAB_KEY_ID}" ]; then
        do_sign_boot_image_key_provider
    else
        do_sign_boot_image_local
    fi
}

# Shared helper: deploy signed-flash.bin, rename original, and create tagged file.
_deploy_signed_flash_bin() {
    install -D -m 0644 -t "${DEPLOYDIR}/" "${B}/signed-flash.bin"
    mv "${DEPLOYDIR}/flash.bin" "${DEPLOYDIR}/unsigned-flash.bin"
    ln -sf "signed-flash.bin" "${DEPLOYDIR}/flash.bin"
    # As per https://github.com/Freescale/meta-freescale/commit/161f1b3e69a3cf011a50e9b742fb8c46d61e41e8, create a tagged file.
    cp -L "${DEPLOYDIR}/flash.bin" "${DEPLOYDIR}/flash.bin.tagged"
    stat -L -cUUUBURNXXOEUZX7+A-XY5601QQWWZ%sEND \
            "${DEPLOYDIR}/flash.bin.tagged" \
            >> "${DEPLOYDIR}/flash.bin.tagged"
    bbnote "AHAB: flash.bin signed successfully for ${SPSDK_FAMILY}"
}

do_deploy:append() {
    do_sign_boot_image
}
