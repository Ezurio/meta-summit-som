DEPENDS:append = " ${@bb.utils.contains('MACHINE_FEATURES', 'optee-efuse', 'optee-ewriter', '', d)}"

SUMMIT_VENDOR_DT_FILE ?= ""
SUMMIT_VENDOR_DT_FILE:genio-510 = "tungsten-mt8370-smarc.dtsi"
SUMMIT_VENDOR_DT_FILE:genio-700 = "tungsten-mt8390-smarc.dtsi"

do_configure[prefuncs] += " \
    ${@bb.utils.contains('MACHINE_FEATURES', 'optee-efuse', 'summit_apply_vendor_device_tree_patch', '', d)} \
    "

summit_apply_vendor_device_tree_patch() {
    [ -n "${SUMMIT_VENDOR_DT_FILE}" ] || \
        bbfatal "No vendor device-tree patch target configured for MACHINE=${MACHINE}; set SUMMIT_VENDOR_DT_FILE for this machine"
    device_tree="${DT_FILES_PATH}/${SUMMIT_VENDOR_DT_FILE}"
    [ -f "$device_tree" ] || bbfatal "Missing vendor patch target: $device_tree"
    vendor_patch="${RECIPE_SYSROOT}${datadir}/optee-ewriter/device-tree-patches/0001-GENIO-arm64-dts-mediatek-genio-700-evk-add-fsource-d.patch"
    [ -f "$vendor_patch" ] || bbfatal "Missing vendor device-tree patch: $vendor_patch"
    if patch --dry-run --batch --forward --fuzz=0 "$device_tree" < "$vendor_patch"; then
        patch --batch --forward --fuzz=0 --no-backup-if-mismatch "$device_tree" < "$vendor_patch" || \
            bbfatal "Cannot apply $vendor_patch"
    elif patch --dry-run --batch --reverse --fuzz=0 "$device_tree" < "$vendor_patch"; then
        bbnote "$vendor_patch is already applied"
    else
        bbfatal "Cannot apply $vendor_patch"
    fi
}
