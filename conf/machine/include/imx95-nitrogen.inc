#@TYPE: Machine
#@NAME: Nitrogen i.MX95
#@SOC: i.MX95
#@DESCRIPTION: Machine configuration for Nitrogen i.MX95
#@MAINTAINER: Boris Krasnovskiy <Boris.Krasnovskiy@ezurio.com>

require conf/machine/include/imx95-nitrogen-common.inc

MACHINEOVERRIDES =. "mx95:"

# for better sstate cache reuse
DEFAULTTUNE:mx95-generic-bsp = "armv8a-crc-crypto"

OEI_SOC    = "mx95"

SYSTEM_MANAGER_CONFIG = "mx95evk"
