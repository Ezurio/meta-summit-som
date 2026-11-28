DEPENDS:append = " \
    python3-spsdk-native \
    python3-spsdk-pkcs11-native \
    "

SRC_URI:append = "${@oe.utils.ifelse( \
    '${CLOUD_HSM_BACKEND}', \
    ' file://0002-rsa-sign-load-openssl-config-for-provider-support.patch', \
    '')}"

# HAB4 (imx8m): SPSDK CSF/IMG signing plus FIT signing.
inherit ${@oe.utils.ifelse( \
    '${CLOUD_HSM_BACKEND}', \
    'nxp-hab4-uboot-key-provider-sign', \
    '')}

# The SPSDK binman entry uses explicit paths rather than CST's implicit
# crts/->keys/ discovery.
# With a Cloud HSM, nxp-hab4-uboot-key-provider-sign sets PKCS#11 signers.
require conf/machine/include/summit-hab4-keys.inc
export SPSDK_HAB_SRK_TABLE
export SPSDK_HAB_CSF_CERT
export SPSDK_HAB_IMG_CERT
export SPSDK_HAB_CSF_SIGNER
export SPSDK_HAB_IMG_SIGNER
# Encrypts the FIT of U-Boot, the CAAM decrypts it when the SPL authenticates it
export SPSDK_HAB_DEK_DIR = "${@oe.utils.conditional('SUMMIT_BOOT_ENCRYPT', '1', '${SIG_SUPPORT_PATH}', '', d)}"
do_configure:append() {
    # Enable HAB so SPL authenticates the FIT at runtime and the hab_status /
    # hab_auth_img commands are available. With CONFIG_IMX_HAB set, binman signs
    # the SPL and FIT sections at build time via the SPSDK HAB4 entry. The CST
    # binman entry remains available in U-Boot for upstream compatibility, but
    # this Yocto integration intentionally always selects SPSDK.
    echo "CONFIG_IMX_HAB=y" >> "${B}/.config"
    echo "CONFIG_SUMMIT_IMX_AUTO_CLOSE=y" >> "${B}/.config"
    echo "# CONFIG_IMX_HAB_CST is not set" >> "${B}/.config"

    if [ "${SUMMIT_KERNEL_ROM_AUTH}" = "1" ]; then
        # Explicit, as the defconfig values of the FIT signature stay otherwise
        echo "CONFIG_SUMMIT_IMX_KERNEL_ROM_AUTH=y" >> "${B}/.config"
        echo "# CONFIG_SUMMIT_IMX_KERNEL_FIT_SIG is not set" >> "${B}/.config"
        echo "# CONFIG_FIT_SIGNATURE is not set" >> "${B}/.config"
        echo "# CONFIG_SPL_FIT_SIGNATURE is not set" >> "${B}/.config"
    fi
}
