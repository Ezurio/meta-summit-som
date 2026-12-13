# The defconfigs authenticate the kernel with the ROM or firmware, the FIT
# signature is requested with SUMMIT_KERNEL_ROM_AUTH = "0". Its Kconfig selects
# the RSA options, which the defconfig leaves off.
do_configure:append() {
    if [ "${SUMMIT_KERNEL_ROM_AUTH}" != "1" ]; then
        echo "CONFIG_SUMMIT_KERNEL_FIT_SIG=y" >> "${B}/.config"
    fi
}
