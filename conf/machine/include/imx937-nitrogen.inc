#@TYPE: Machine
#@NAME: Nitrogen i.MX937
#@SOC: i.MX937
#@DESCRIPTION: Machine configuration for Nitrogen i.MX937
#@MAINTAINER: Boris Krasnovskiy <Boris.Krasnovskiy@ezurio.com>

include conf/machine/include/nitrogen-imx95-common.inc

MACHINEOVERRIDES =. "mx937:"

OEI_SOC    = "mx937"

SYSTEM_MANAGER_CONFIG = "mx937evk"
