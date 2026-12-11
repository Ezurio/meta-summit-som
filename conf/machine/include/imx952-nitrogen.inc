#@TYPE: Machine
#@NAME: Nitrogen i.MX952
#@SOC: i.MX952
#@DESCRIPTION: Machine configuration for Nitrogen i.MX952
#@MAINTAINER: Boris Krasnovskiy <Boris.Krasnovskiy@ezurio.com>

require conf/machine/include/imx95-nitrogen-common.inc

# for better sstate cache reuse
DEFAULTTUNE:mx952-generic-bsp = "armv8a-crc-crypto"

MACHINEOVERRIDES =. "mx952:"

ATF_PLATFORM = "imx952"

OEI_SOC    = "mx952"
OEI_BOARD  = "mx952lp5-19"
OEI_DDR_CONFIG = "NITROGEN_IMX952_LPDDR5_6000MTS_timing"
OEI_DDR_CONFIG_ECC = "NITROGEN_IMX952_LPDDR5_6000MTS_ecc_timing"

SYSTEM_MANAGER_CONFIG = "mx952evk"
