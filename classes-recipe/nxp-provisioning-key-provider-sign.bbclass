# NXP ELE provisioning-data signing via a Cloud-HSM key provider.
#
# The provisioning recipe generates a signed key-exchange message during
# do_install. Replace the file-based SPSDK signer with the backend's PKCS#11
# signer. The OEM key agreement uses PKCS#11 ECDH, and the fleet key is derived
# from the HMAC key here. Requiring the DERIVE and OEM_KA roles only in this
# recipe means they are needed only when summit-prov-imx is built.

inherit summit-key-provider

DEPENDS:append = " ${SUMMIT_KEY_PROVIDER_DEPENDS} python3-spsdk-pkcs11-native python3-pkcs11-native"

SUMMIT_PROV_IMX_FLEET_KEY = "${WORKDIR}/fleet-key/fleet-aes-256.bin"
SUMMIT_PROV_IMX_PKCS11_MODULE = "${HSM_PKCS11_LIBRARY}"
SUMMIT_PROV_IMX_OEM_KA_TOKEN = "${@summit_key_provider_token_label(d.getVar('HSM_OEM_KA_KEY_ID'))}"
SUMMIT_PROV_IMX_OEM_KA_KEY_LABEL = "${@summit_key_provider_key_label(d.getVar('HSM_OEM_KA_KEY_ID'))}"

SUMMIT_PROV_IMX_SIGNER = "${@';'.join(( \
    'type=pkcs11', \
    'so_path=' + d.getVar('HSM_PKCS11_LIBRARY'), \
    'token_label=' + summit_key_provider_token_label(d.getVar('HSM_AHAB_KEY_ID')), \
    'key_label=' + summit_key_provider_key_label(d.getVar('HSM_AHAB_KEY_ID')), \
    'user_pin=unused'))}"
SUMMIT_PROV_IMX_SIGNER2:mx95-generic-bsp = "${@summit_key_provider_spsdk_signer(d, d.getVar('HSM_AHAB_PQC_KEY_ID'))}"

python () {
    if d.getVar('CLOUD_HSM_BACKEND'):
        d.setVarFlag('do_install', 'network', '1')
}

do_install[cleandirs] += "${WORKDIR}/fleet-key"

summit_prov_imx_prepare_hsm() {
    summit_key_provider_setup_env

    if [ -z "${HSM_PKCS11_LIBRARY}" ] || \
       [ ! -e "${HSM_PKCS11_LIBRARY}" ]; then
        bbfatal "The ${CLOUD_HSM_BACKEND} backend did not provide a usable PKCS#11 library"
    fi

    summit_key_provider_check_roles AHAB DERIVE OEM_KA
    trap 'rm -rf "${WORKDIR}/fleet-key" || bbfatal "Could not remove the provisioning fleet key directory"' 0
    chmod 0700 "${WORKDIR}/fleet-key"
    summit_key_provider_derive_key \
        "summit-key-provider/v1/imx-provisioning-fleet" 32 \
        "${SUMMIT_PROV_IMX_FLEET_KEY}"
}
