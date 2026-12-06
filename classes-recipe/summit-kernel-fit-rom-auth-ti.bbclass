# Sign, and with SUMMIT_BOOT_ENCRYPT encrypt, the kernel FIT for TIFS on K3
# devices, for boot loaders built with CONFIG_SUMMIT_KERNEL_ROM_AUTH. The key
# of the boot loader authenticates it, instead of a FIT signature, so the FIT
# is not signed by mkimage.
#
# The whole FIT, with its images, is behind one certificate. The boot loader
# reads it into memory and gives it to TIFS, which authenticates it, and with
# the SMEK of the device decrypts it, in place. The load addresses, the
# compression and the configurations are authenticated with the images, so
# none is trusted without. With SUMMIT_BOOT_ENCRYPT the structure is encrypted
# too, so the configurations cannot be listed. The R5 SPL with falcon boot loads
# it, U-Boot with the auth_ti_fit command otherwise. summit-kernel-fitimage runs
# FIT_WRAP_CMD on the FIT in do_compile_fit, and deploys the fitImage.signed it
# writes.
#
# Inherited by summit-kernel-fitimage when SUMMIT_KERNEL_ROM_AUTH is 1, for the
# k3 machines, whatever SECURE_BOOT is: the boot loader is signed with the same
# keys in both cases.
#
# The keys are the ones of the boot loader: smpk.key signs, smek.key encrypts,
# both in SIG_KEY_PATH. With a Cloud HSM, smpk.key is a PKCS#11 wrapper that
# openssl signs through the HSM, and smek.key is derived from it, as for the
# boot loader. The environment of the HSM is set up for do_compile_fit by
# fitimage-key-provider-sign.

DEPENDS += "ti-image-sign-native"
do_compile_fit[depends] += "ti-image-sign-native:do_populate_sysroot"

FIT_WRAP_CMD = "ti-image-sign.py --key ${SIG_KEY_PATH}/smpk.key ${@'--enc-key ${SIG_KEY_PATH}/smek.key' if d.getVar('SUMMIT_BOOT_ENCRYPT') == '1' else ''}"
FIT_DEPLOY_SOURCE = "${B}/fitImage.signed"

# The boot loader does not verify a FIT signature
FIT_KERNEL_SIGN_ENABLE = "0"

# The ROM authenticates the whole FIT, so the images have no hash nodes to verify
FIT_HASH_ALG = ""

# A new key wraps again. The Cloud HSM key wrappers are not local files.
SUMMIT_KERNEL_ROM_AUTH_KEYS = "${SIG_KEY_PATH}/smpk.key:True ${@'${SIG_KEY_PATH}/smek.key:True' if d.getVar('SUMMIT_BOOT_ENCRYPT') == '1' else ''}"
do_compile_fit[file-checksums] += "${@'' if d.getVar('CLOUD_HSM_BACKEND') else d.getVar('SUMMIT_KERNEL_ROM_AUTH_KEYS')}"
