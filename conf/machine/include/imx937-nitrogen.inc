#@TYPE: Machine
#@NAME: Nitrogen i.MX937
#@SOC: i.MX937
#@DESCRIPTION: Machine configuration for Nitrogen i.MX937
#@MAINTAINER: Boris Krasnovskiy <Boris.Krasnovskiy@ezurio.com>

require conf/machine/include/imx95-nitrogen-common.inc

# for better sstate cache reuse
DEFAULTTUNE:mx937-generic-bsp = "armv8a-crc-crypto"

MACHINEOVERRIDES =. "mx937:"

OEI_SOC    = "mx937"

SYSTEM_MANAGER_CONFIG = "mx937evk"
