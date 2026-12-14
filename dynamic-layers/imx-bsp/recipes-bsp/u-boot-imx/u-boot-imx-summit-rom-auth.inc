# Kernel in the boot ROM format without SECURE_BOOT: no HAB or AHAB, so
# nothing is authenticated, and U-Boot only skips the container header of
# i.MX9. See summit-kernel-fit-rom-auth-imx for the kernel FIT.

# The kernel FIT is wrapped for the load address in it, see summit-kernel-fit-rom-auth-imx
do_deploy:append() {
    install -D -m 0644 "${B}/.config" "${DEPLOYDIR}/u-boot-summit.config"
}
