# Falcon boot on the carbon AM6xx with an R5 SPL. The ROM loads tiboot3.bin from
# the eMMC boot partition. The SPL loads tispl.bin from the same partition, at
# EMMC_SPL_OFFSET, as the regular boot does, and the kernel FIT from the FAT
# partition of the active side. tispl.bin only has BL31, OP-TEE and DM, there
# is no A53 SPL or u-boot.img in the images. uboot.env, the default
# environment, is in them for the SPL to read the conf variable from.
require conf/machine/include/summit-falcon.inc

FALCON_BOOT_FILES = "tiboot3.bin tispl.bin uboot.env prov_data.tar.gz_sign_enc.bin"
IMAGE_BOOT_FILES = "${FALCON_BOOT_FILES}"
SWUPDATE_IMAGES = "${FALCON_BOOT_FILES}"
