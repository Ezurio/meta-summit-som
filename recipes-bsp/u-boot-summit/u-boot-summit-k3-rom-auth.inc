# With SUMMIT_KERNEL_ROM_AUTH TIFS authenticates, and decrypts, the kernel FIT,
# its structure and its images, which the class summit-kernel-fit-rom-auth-ti
# signs, instead of U-Boot verifying a FIT signature. Without the key of the
# kernel in its DTB, U-Boot boots the FIT. With SUMMIT_KERNEL_ROM_AUTH = "0" the
# kernel has a FIT signature, and the default of the boot loader is switched
# off.

python () {
    if d.getVar('SUMMIT_KERNEL_ROM_AUTH') == '1':
        d.setVar('UBOOT_SIGN_ENABLE', '0')
}

do_configure:append() {
    if [ "${SUMMIT_KERNEL_ROM_AUTH}" != "1" ]; then
        echo "# CONFIG_SUMMIT_KERNEL_ROM_AUTH is not set" >> "${B}/.config"
        echo "CONFIG_SUMMIT_KERNEL_FIT_SIG=y" >> "${B}/.config"
    fi
}
