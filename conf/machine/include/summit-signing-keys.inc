CLOUD_HSM_BACKEND ??= "${@'aws-kms' if any(d.getVar(v) for v in ('AWS_KMS_KEY_ARN', 'AWS_KMS_CSF_KEY_ARN', 'AWS_KMS_IMG_KEY_ARN', 'AWS_KMS_FIT_KEY_ARN', 'AWS_KMS_AHAB_KEY_ARN', 'AWS_KMS_UPDATE_KEY_ARN')) else ''}"
CLOUD_HSM_BACKENDS = "aws-kms"

# Private signing keys; machine includes set SIG_KEY_PATH_LOCAL. Recipes that
# sign through a Cloud HSM switch to the generated PKCS#11 wrappers.
SIG_KEY_PATH ??= "${SIG_KEY_PATH_LOCAL}"

# "1" puts the kernel FIT in the format of the boot ROM (TI certificate, i.MX9
# container, i.MX8M plain FIT), as the boot loader built with
# CONFIG_SUMMIT_KERNEL_ROM_AUTH expects, instead of a FIT signature. On TI K3
# it is authenticated by TIFS with or without SECURE_BOOT, as the boot loader
# is signed with the same keys. On i.MX it is signed with HAB or AHAB only with
# SECURE_BOOT = "1", otherwise the container is unsigned and not authenticated.
#
# "0" requests a FIT signature of the kernel, verified by U-Boot or the Falcon SPL.
SUMMIT_KERNEL_ROM_AUTH ?= "1"

# "1" encrypts the boot images, whatever the boot method: the kernel FIT of
# SUMMIT_KERNEL_ROM_AUTH and the containers of U-Boot. It needs the encryption key
# material in SIG_SUPPORT_PATH: dek.bin and dek_blob.bin for HAB, the blob in
# spsdk_ahab.yaml for AHAB, smek.key in SIG_KEY_PATH for TI K3
SUMMIT_BOOT_ENCRYPT ?= "0"

# Length of the DEK that a Cloud HSM derives: 128, 192 or 256. It must be the
# length that the DEK blob in SIG_SUPPORT_PATH was made for.
SUMMIT_DEK_BITS ?= "256"
