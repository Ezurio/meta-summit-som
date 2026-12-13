# Falcon boot of the AM62Lx: the A53 SPL in tispl.bin, started by BL31, loads
# the kernel FIT and starts the kernel with no U-Boot. BL31 and OP-TEE keep the
# addresses they have for U-Boot, because the SPL is their BL33.
# The kernel FIT is the one of the boot side: the FAT partition or boot
# partition of the eMMC, or the kernel UBI volume of the NAND. U-Boot is still
# built and in the images, the SPL never starts it.

# The SPL, its stack and its heap are in the DRAM up to 0x85000000, which is
# where meta-ti's default load address of the kernel, 0x82400000, is. This is
# past them and 2MiB aligned, and the kernel ends below 0x8a000000, where the
# SPL keeps the UBI data, and 0x8c000000, where it reads a compressed kernel.
UBOOT_LOADADDRESS = "0x86000000"
UBOOT_ENTRYPOINT = "0x86000000"
