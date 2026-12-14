# Sign the kernel FIT for the secure boot ROM with a Cloud-HSM key provider.
# Inherited by summit-kernel-fit-rom-auth-imx when CLOUD_HSM_BACKEND is set.

DEPENDS:append = " python3-spsdk-pkcs11-native"

SPSDK_HAB_CSF_SIGNER = "${@summit_key_provider_spsdk_signer(d, d.getVar('HSM_CSF_KEY_ID'))}"
SPSDK_HAB_IMG_SIGNER = "${@summit_key_provider_spsdk_signer(d, d.getVar('HSM_IMG_KEY_ID'))}"
SUMMIT_KERNEL_ROM_AUTH_AHAB_SIGNER = "${@summit_key_provider_spsdk_signer(d, d.getVar('HSM_AHAB_KEY_ID'))}"
SUMMIT_KERNEL_ROM_AUTH_AHAB_SIGNER2:mx95-generic-bsp = "${@summit_key_provider_spsdk_signer(d, d.getVar('HSM_AHAB_PQC_KEY_ID'))}"

do_sign_kernel_fit[network] = "1"
do_sign_kernel_fit[depends] += "python3-spsdk-pkcs11-native:do_populate_sysroot ${SUMMIT_KEY_PROVIDER_TASK_DEPS}"

SUMMIT_KERNEL_ROM_AUTH_SETUP_ENV = "summit_key_provider_setup_env"
