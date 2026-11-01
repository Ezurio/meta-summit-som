FILESEXTRAPATHS:prepend := "${THISDIR}/${PN}:"

SRC_URI:append:summitsom = " \
    file://0001-ts3a227-jack.patch \
    file://0006-sound_ts3a227_support.patch \
    file://0011-lvds-codec-output-bridge.patch \
    file://0012-lvds-codec-frequency-limit.patch \
    file://0008-fsl_aud2htx-probe.patch \
    file://0010-imx-sdma.patch \
    file://0011-fsl-sai.patch \
    file://0012-fsl-easrc.patch \
    file://0013-lcdifv3.patch \
    file://0014-phy-fsl-samsung-hdmi.patch \
    file://0014-fsl-easrc-distinguish-debugfs-components.patch \
    file://0015-imx8mp-hdmi-pavi.patch \
    file://0019-dm-verity-partition-wait-fix.patch \
    file://0047-media-ov5645-Add-support-for-streams.patch \
    file://0048-media-ov5640-digient-rc-delay-compensation.patch \
    file://0054-rtc-rv3028-fix-eeprom-device-tree-support.patch \
    file://0055-rtc-rv3028-fix-name-collisions.patch \
    file://0056-media-i2c-ov5645-Report-streams-using-frame-descript.patch \
    file://0057-media-nxp-dwc-mipi-csi2.patch \
    file://0058-sn65dsi83-ignore-pll-lock-failure.patch \
    file://0061-mxc-viv-disable-vg-fix.patch \
    file://0062-gpio-Add-GPIO-fanout-driver.patch \
    file://0063-phy-freescale-imx8mq-usb-set-vbus-depending-on-mode.patch \
    file://0064-media-imx-isi-cap-add-pivariety-workaround.patch \
    file://0065-media-imx-isi-cap-fix-subdev-stream-default-value.patch \
    file://0070-imx93-clk-fracn-gppll-add-504mhz-rate.patch \
    file://0071-media-imx8-media-dev-tolerate-optional-link_setup.patch \
    file://0072-media-imx8-mipi-csi2-sam-fix-s_power-null-deref.patch \
    file://0073-media-imx8-isi-cap-tolerate-optional-get_frame_inte.patch \
    file://0074-media-imx8-mipi-csi2-sam-quiet-phy-reset-no-sensor.patch \
    file://0075-media-imx7-media-csi-validate-pixelformat-against-s.patch \
    file://0076-media-imx7-media-csi-hold-a-cpu-latency-qos-request.patch \
    file://0077-rtc-rv3028-skip-eeprom-update-if-value-unchanged.patch \
    file://0078-rtc-rv3028-add-backup-switchover-dsm-dt-property.patch \
    file://0079-fs_crypt-accept-trusted-keys-via-key_id.patch \
    file://0080-media-dwc-mipi-csi2-tolerate-s_power-enoioctlcmd.patch \
    file://0081-Lontium-LT9611C-UXD-UXE-LT2611UXD-UXE.patch \
    file://0082-drm-imx-dw_mipi_dsi-defer-component_add-to-host-a.patch \
    file://0085-drm-imx-sec_mipi_dsim-defer-component_add-to-host-a.patch \
    file://0086-usb-gadget-f_fs-add-capability-for-dfu-functional-de.patch \
    file://0087-phy-freescale-imx8mq-usb-eprobe-defer.patch \
    file://0088-tty-serial-max310x-unique-regmap-names.patch \
    file://0089-edac-layerscape-enable-imx.patch \
    file://0090-media-staging-dwc-mipi-csi2-uyvy-continuous-clock.patch \
    file://0091-media-v4l2-subdev-support-implicit-stream-0.patch \
    file://0092-media-v4l2-subdev-s-stream-helper-non-routing.patch \
    file://0093-media-i2c-ov5645-Remove-software-reset-entry-from-ov.patch \
    file://0094-LF-16618-1-arm64-dts-imx93-relocate-media-clock-assi.patch \
    file://0095-staging-neutron-use-dma-barriers-for-coherent-buffers.patch \
    file://0096-media-mxc-csi-select-input-endpoint.patch \
    file://0097-media-mxc-csi-ov5645-uyvy-format.patch \
    file://0098-of-net-add-nvmem-mac-offset.patch \
    ${@bb.utils.contains('MACHINE_FEATURES', 'optee', '', 'file://no-optee.cfg', d)} \
    ${KERNEL_CONFIG_SUMMIT} \
    "

SRC_URI:append:imx8mp-summitsom = " \
    file://0004-Introduce-the-BQ25790-charger-driver.patch \
    "

SRC_URI:append:summitsom-rescue = " \
    file://kernel-rescue.cfg \
    "

SRC_URI:append:summitsom-initramfs = " \
    file://kernel-initramfs.cfg \
    "

# DTBs and overlays are built by summit-device-trees (virtual/dtb)
KERNEL_DEVICETREE:summitsom = ""

KERNEL_CONFIG_SUMMIT:mx8mm-generic-bsp = "file://nitrogen_imx8mm_defconfig"
KERNEL_CONFIG_SUMMIT:mx8mp-generic-bsp = "file://nitrogen_imx8mp_defconfig"
KERNEL_CONFIG_SUMMIT:mx93-generic-bsp = "file://nitrogen_imx93_defconfig"
KERNEL_CONFIG_SUMMIT:mx95-generic-bsp = "file://nitrogen_imx95_defconfig"
KERNEL_CONFIG_SUMMIT:imx8mp-summitsom = "file://summitsom_defconfig"
KERNEL_CONFIG_SUMMIT ?= ""

LOCALVERSION:summitsom = ""
SCMVERSION:summitsom = "n"

# Use our defconfig
KBUILD_DEFCONFIG:summitsom = ""

# Remove kernel binary from rootfs
RRECOMMENDS:${KERNEL_PACKAGE_NAME}-base:summitsom = ""

python __anonymous() {
    if 'summitsom' in d.getVar('OVERRIDES', True).split(':'):
        d.setVarFlag('do_copy_defconfig', 'noexec', '1')
}

# Build SDMA firmware into kernel
DEPENDS:append:summitsom:mx8m-generic-bsp = " firmware-imx"
do_compile:prepend:summitsom:mx8m-generic-bsp () {
    cp -af -t "${S}" "${STAGING_LIBDIR}/firmware"
}
