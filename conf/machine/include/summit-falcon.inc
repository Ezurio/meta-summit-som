# Falcon boot: there is no U-Boot. flash.bin holds the SPL and a FIT with BL31
# and OP-TEE. The SPL loads the kernel FIT from the FAT partition, then starts
# BL31, OP-TEE and the kernel. The kernel DT goes to OP-TEE (for the DRAM size)
# and to the kernel through BL31.
#
# On TI K3 the R5 SPL (tiboot3.bin) loads tifalcon.bin (BL31, OP-TEE, DM) from the
# eMMC boot partition and the kernel FIT from the FAT partition. There is no
# A53 SPL or u-boot.img in the images. uboot.env, the default environment, is
# in them for the SPL to read the conf variable from.
#
# Machines that boot this way require this file. Recipes can use the
# summit-falcon override for what differs.
MACHINEOVERRIDES =. "summit-falcon:"

IMAGE_BOOT_FILES:remove:k3 = "u-boot.${UBOOT_SUFFIX}"
SWUPDATE_IMAGES:remove:k3 = "u-boot.${UBOOT_SUFFIX}"

# The falcon payload is tifalcon.bin, the A53 build has no tispl.bin
SPL_BINARY:k3 = "tifalcon.bin"
SPL_BINARYNAME:k3 = "tifalcon.bin"
