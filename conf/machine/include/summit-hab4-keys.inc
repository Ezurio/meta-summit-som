# HAB4 (i.MX8M) SPSDK signing inputs, shared by the boot loader and the kernel
# FIT signing. `password-file` is resolved by spsdk_hab4_sign.py at build time,
# keeping the key passphrase out of BitBake metadata and logs. With a Cloud HSM,
# the signers are PKCS#11 ones from the key provider.
SPSDK_HAB_SRK_TABLE ?= "${SIG_SUPPORT_PATH}/crts/SRK_1_2_3_4_table.bin"
SPSDK_HAB_CSF_CERT ?= "${SIG_SUPPORT_PATH}/crts/CSF1_1_sha256_2048_65537_v3_usr_crt.pem"
SPSDK_HAB_IMG_CERT ?= "${SIG_SUPPORT_PATH}/crts/IMG1_1_sha256_2048_65537_v3_usr_crt.pem"
SPSDK_HAB_CSF_SIGNER ?= "type=file;file_path=${SIG_KEY_PATH}/CSF1_1_sha256_2048_65537_v3_usr_key.pem;password-file=${SIG_KEY_PATH}/key_pass.txt;password-index=0"
SPSDK_HAB_IMG_SIGNER ?= "type=file;file_path=${SIG_KEY_PATH}/IMG1_1_sha256_2048_65537_v3_usr_key.pem;password-file=${SIG_KEY_PATH}/key_pass.txt;password-index=1"
