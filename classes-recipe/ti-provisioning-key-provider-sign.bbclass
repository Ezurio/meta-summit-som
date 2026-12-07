# TI provisioning-data signing via a Cloud-HSM key provider. The SMPK in
# The SMPK wrapper and derived SMEK are in SIG_KEY_PATH; provisioning data
# stays in SIG_SUPPORT_PATH.

inherit summit-key-provider

DEPENDS:append = " ${SUMMIT_KEY_PROVIDER_DEPENDS}"

python () {
    if d.getVar('CLOUD_HSM_BACKEND'):
        d.setVarFlag('do_install', 'network', '1')
}

do_install:prepend() {
    summit_key_provider_setup_env
}
