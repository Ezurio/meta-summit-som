include ${@'u-boot-imx-summit-secure-ahab.inc' if 'ahab' in d.getVar('OVERRIDES').split(':') and d.getVar('SECURE_BOOT') == '1' else ''}
include ${@'u-boot-imx-summit-secure-hab4.inc' if 'hab4' in d.getVar('OVERRIDES').split(':') and d.getVar('SECURE_BOOT') == '1' else ''}

# The kernel FIT is signed for the load address in it, see summit-kernel-fit-rom-auth-imx
do_deploy:append() {
    install -D -m 0644 "${B}/.config" "${DEPLOYDIR}/u-boot-summit.config"
}
