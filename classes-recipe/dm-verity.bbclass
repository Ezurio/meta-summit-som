# The dm-verity target of the root filesystem on device $1, expects the
# values of the veritysetup output as variables
verity_table() {
    printf 'vroot,%s,,ro,0 %s verity 1 %s %s %s %s %s %s %s %s %s 0' \
        ${UUID} ${DATA_SECT} ${1} ${1} ${DATA_BLOCK_SIZE} ${HASH_BLOCK_SIZE} \
        ${DATA_BLOCKS} ${HASH_BLOCK} ${HASH_ALGORITHM} ${ROOT_HASH} ${SALT}
}

verity_setup() {
    local type=${1}
    local input=${IMAGE_NAME}.${type}
    local output=${input}.verity
    local output_link=${IMAGE_LINK_NAME}.${type}.verity
    local size=$(stat --printf="%s" ${input})

    cp -a ${input} ${output} || return 1

    # Let's drop the first line of output (doesn't contain any useful info)
    # and feed the rest to another function.
    veritysetup --hash-offset=${size} format ${output} ${output} | \
        sed -r '1d; s/^([^:]+):\s+(.+)/\U\1=\E\2/; s/ /_/g; s/_\[bytes\]$//' > ${output}.env

    ln -sf ${output}.env ${output_link}.env

    fallocate -d ${output}

    # Read values from file
    while read -r line; do eval ${line}; done < ${output}.env

    # Add partition size
    local HASH_BLOCK=$(expr ${DATA_BLOCKS} + 1)
    local DATA_SECT=$(expr ${DATA_BLOCKS} \* ${DATA_BLOCK_SIZE} / 512)

    printf "HASH_BLOCK=${HASH_BLOCK}\nDATA_SECT=${DATA_SECT}\n" >> ${output}.env

    local nand="${@bb.utils.contains('MACHINE_FEATURES', 'nand', '1', '', d)}"
    local ubi_arg=""
    [ -z "${nand}" ] || ubi_arg=' ${ubi_args}'

    # Boot script for U-Boot proper
    {
        if [ -n "${nand}" ]; then
            # mmcdev is unset by u-boot when booting from NAND (see set_bootside())
            printf 'if test -z "${mmcdev}"; then\n'
            printf '    boot_dev="/dev/ubiblock0_${bootvol}"\n'
            printf '    ubi_args="ubi.fm_autoconvert=1 ubi.mtd=ubi,0,0,0,1 ubi.block=0,${bootvol}"\n'
            printf 'else\n'
            printf '    boot_dev="/dev/mmcblk${mmcdev}p${rootvol}"\n'
            printf '    ubi_args="ubi.fm_autoconvert=1"\n'
            printf 'fi\n'
        else
            printf 'boot_dev="/dev/mmcblk${mmcdev}p${rootvol}"\n'
        fi
        printf 'dm_table="%s"\n' "$(verity_table '${boot_dev}')"
        printf 'setenv bootargs "${bootargs} ${IMAGE_BOOTSTR}%s dm-mod.create=\\"${dm_table}\\" ' "${ubi_arg}"
        printf 'dm-mod.waitfor=${boot_dev} root=/dev/dm-0 rootwait rootfstype=%s ro"\n' \
            ${type%%-*}
    } > ${output}.scr

    ln -sf ${output}.scr ${output_link}.scr

    # The same command line for the boot flows that take it from the DT (the
    # SPL falcon boot and U-Boot, which put it in /chosen/bootargs). The MMC
    # device is the only thing it can not know, ${rootdev} is replaced by
    # whoever sets the command line, along with ${bootside}. The UBI arguments
    # of the NAND are added by the SPL or U-Boot.
    {
        printf '%s' "${IMAGE_BOOTSTR}"
        printf ' dm-mod.create="%s" ' "$(verity_table '${rootdev}')"
        printf 'dm-mod.waitfor=${rootdev} root=/dev/dm-0 rootwait rootfstype=%s ro\n' \
            ${type%%-*}
    } > ${output}.bootargs

    ln -sf ${output}.bootargs ${output_link}.bootargs
}

IMAGE_TYPES += "verity"
CONVERSIONTYPES += "verity"
CONVERSION_CMD:verity = "verity_setup ${type}"
CONVERSION_DEPENDS_verity = "cryptsetup-native"

python __anonymous() {
    image_fstypes = d.getVar('IMAGE_FSTYPES')
    pn = d.getVar('PN')

    if "wic" not in image_fstypes:
        return

    fstypes_list = image_fstypes.split()

    # If we're using wic: we'll have to use partition images and not the rootfs
    # source plugin so add the appropriate dependency.
    #
    # image.bbclass keys do_image_<type> tasks by the BASE type - the
    # "verity" conversion command is appended into that same task's body
    # rather than getting a separate task of its own - so depend on the base
    # type's task, not a task named after the full "<type>.verity" string.
    for fst in fstypes_list:
        if ".verity" in fst:
            f = fst[:fst.index(".verity")]
            dep = ' %s:do_image_%s' % (pn, f.replace('-', '_'))
            d.appendVarFlag('do_image_wic', 'depends', dep)
}
