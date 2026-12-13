CLOUD_HSM_BACKEND ??= "${@'aws-kms' if any(d.getVar(v) for v in ('AWS_KMS_KEY_ARN', 'AWS_KMS_CSF_KEY_ARN', 'AWS_KMS_IMG_KEY_ARN', 'AWS_KMS_FIT_KEY_ARN', 'AWS_KMS_AHAB_KEY_ARN', 'AWS_KMS_AHAB_PQC_KEY_ARN', 'AWS_KMS_OEM_KA_KEY_ARN', 'AWS_KMS_UPDATE_KEY_ARN', 'AWS_KMS_DERIVE_KEY_ARN')) else ''}"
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

# The boot loader verifies the FIT signature unless the boot ROM authenticates it.
UBOOT_SIGN_ENABLE ?= "${@oe.utils.conditional('SUMMIT_KERNEL_ROM_AUTH', '1', '0', '1', d)}"

# "1" encrypts the boot images, whatever the boot method: the kernel FIT of
# SUMMIT_KERNEL_ROM_AUTH and the containers of U-Boot. HAB needs dek.bin and
# dek_blob.bin in SIG_SUPPORT_PATH. AHAB needs the blob section of spsdk_ahab.yaml.
# With a Cloud HSM, both use the derived dek.bin in SIG_KEY_PATH instead of a
# local DEK. Supply a blob wrapping that same key; the build does not wrap it.
# For AHAB, set blob.dek_keyblob to the wrapped key and match blob.dek_key_size
# to SUMMIT_DEK_BITS. The Cloud HSM path ignores blob.dek_key.
# TI K3 uses smek.key in SIG_KEY_PATH, also needed to encrypt provisioning data.
ENCRYPTED_BOOT ?= "0"

# Length of the DEK that a Cloud HSM derives: 128, 192 or 256. It must be the
# length that the DEK blob in SIG_SUPPORT_PATH was made for.
SUMMIT_DEK_BITS ?= "256"

# Symmetric keys that summit-signing-keys-native derives from the Cloud HSM HMAC
# key into SIG_KEY_PATH, as <context name>:<bytes>:<file>. Each machine include
# sets SUMMIT_DERIVED_KEYS to the list of its platform: native recipes do not
# see the machine overrides, so it cannot be selected with them.
SUMMIT_TI_DERIVED_KEYS = "smek:32:smek.key bmek:32:bmek.key"
SUMMIT_IMX_DERIVED_KEYS = "${@'dek:%d:dek.bin' % (int(d.getVar('SUMMIT_DEK_BITS')) // 8) if d.getVar('ENCRYPTED_BOOT') == '1' else ''}"
SUMMIT_IMX_DERIVE_ROLE = "${@'DERIVE' if d.getVar('SUMMIT_IMX_DERIVED_KEYS') else ''}"
