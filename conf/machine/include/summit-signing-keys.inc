CLOUD_HSM_BACKEND ??= "${@'aws-kms' if any(d.getVar(v) for v in ('AWS_KMS_KEY_ARN', 'AWS_KMS_CSF_KEY_ARN', 'AWS_KMS_IMG_KEY_ARN', 'AWS_KMS_FIT_KEY_ARN', 'AWS_KMS_AHAB_KEY_ARN', 'AWS_KMS_UPDATE_KEY_ARN')) else ''}"
CLOUD_HSM_BACKENDS = "aws-kms"

# Private signing keys; machine includes set SIG_KEY_PATH_LOCAL. Recipes that
# sign through a Cloud HSM switch to the generated PKCS#11 wrappers.
SIG_KEY_PATH ??= "${SIG_KEY_PATH_LOCAL}"

# "1" authenticates the kernel FIT with HAB or AHAB, as the boot loader built with
# CONFIG_SUMMIT_IMX_KERNEL_ROM_AUTH does, instead of a FIT signature. It takes
# SECURE_BOOT = "1"
SUMMIT_KERNEL_ROM_AUTH ?= "0"

# "1" encrypts the boot images, whatever the boot method: the kernel FIT of
# SUMMIT_KERNEL_ROM_AUTH and the containers of U-Boot. It needs the encryption key
# material in SIG_SUPPORT_PATH: dek.bin and dek_blob.bin for HAB, the blob in
# spsdk_ahab.yaml for AHAB
SUMMIT_BOOT_ENCRYPT ?= "0"

# Length of the DEK that a Cloud HSM derives: 128, 192 or 256. It must be the
# length that the DEK blob in SIG_SUPPORT_PATH was made for.
SUMMIT_DEK_BITS ?= "256"
