# MediaTek secure-boot signing (mtk-secure-boot-config, bl2, trusted-firmware-a)
# via a Cloud-HSM key provider. The key files in SIG_KEY_PATH are PKCS#11
# wrappers materialized by summit-signing-keys-native from the active backend's
# HSM_*_KEY_ID variables.

inherit summit-key-provider

MTK_HSM_DIGEST ?= "sha384"
MTK_HSM_PSS_SALTLEN ?= "48"
MTK_HSM_OPENSSL ?= "${STAGING_BINDIR_NATIVE}/openssl"
MTK_HSM_SIGNING_BACKEND ?= "openssl-provider"

DEPENDS:append = " ${SUMMIT_KEY_PROVIDER_DEPENDS} openssl-native"

python () {
    if d.getVar('CLOUD_HSM_BACKEND'):
        d.setVarFlag('do_compile', 'network', '1')
        d.setVarFlag('do_gen_bl2_img', 'network', '1')
}

mediatek_hsm_setup_env() {
    summit_key_provider_setup_env
    export MTK_HSM_SIGNING_BACKEND="${MTK_HSM_SIGNING_BACKEND}"
    export MTK_HSM_DIGEST="${MTK_HSM_DIGEST}"
    export MTK_HSM_PSS_SALTLEN="${MTK_HSM_PSS_SALTLEN}"
    export MTK_HSM_OPENSSL="${MTK_HSM_OPENSSL}"
}

do_compile[depends] += "${SUMMIT_KEY_PROVIDER_TASK_DEPS}"
do_compile:prepend() {
    mediatek_hsm_setup_env
}

do_gen_bl2_img[depends] += "${SUMMIT_KEY_PROVIDER_TASK_DEPS}"
do_gen_bl2_img:prepend() {
    mediatek_hsm_setup_env
}
