#@TYPE: Machine
#@NAME: Nitrogen i.MX95
#@SOC: i.MX95
#@DESCRIPTION: Machine configuration for Nitrogen i.MX95
#@MAINTAINER: Boris Krasnovskiy <Boris.Krasnovskiy@ezurio.com>

include conf/machine/include/nitrogen-imx95-common.inc

MACHINEOVERRIDES =. "mx95:"

OEI_SOC    = "mx95"

SYSTEM_MANAGER_CONFIG = "mx95evk"
