# Falcon boot: there is no U-Boot. flash.bin holds the SPL and a FIT with BL31
# and OP-TEE. The SPL loads the kernel FIT from the FAT partition, then starts
# BL31, OP-TEE and the kernel. The kernel DT goes to OP-TEE (for the DRAM size)
# and to the kernel through BL31.
#
# Machines that boot this way require this file. Recipes can use the
# summit-falcon override for what differs.
MACHINEOVERRIDES =. "summit-falcon:"

# The SPL does not decompress zstd
FIT_KERNEL_COMP_ALG = "none"
FIT_KERNEL_COMP_ALG_EXTENSION = ""

# There is no U-Boot to apply the overlays
FIT_EXTERNAL_DTB_OVERLAYS = "0"

# There is no boot script to set the command line, the SPL gets it from the DT
FIT_DTB_BOOTARGS_FILE = "${IMGDEPLOYDIR}/${IMAGE_ROOTFS_VERITY_NAME}.bootargs"
