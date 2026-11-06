# MediaTek U-Boot, DA FIT, and SPL DA signing via a Cloud-HSM key provider.
# Binman, mkimage, and DA signing use the PKCS#11 wrappers in SIG_KEY_PATH.

inherit uboot-key-provider-common

do_compile[network] = "${@'1' if d.getVar('CLOUD_HSM_BACKEND') else ''}"
do_compile[depends] += "${SUMMIT_KEY_PROVIDER_TASK_DEPS}"
do_compile:prepend() {
    summit_key_provider_setup_env
}
