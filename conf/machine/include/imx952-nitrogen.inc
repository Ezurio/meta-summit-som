#@TYPE: Machine
#@NAME: Nitrogen i.MX952
#@SOC: i.MX952
#@DESCRIPTION: Machine configuration for Nitrogen i.MX952
#@MAINTAINER: Boris Krasnovskiy <Boris.Krasnovskiy@ezurio.com>

include conf/machine/include/nitrogen-imx95-common.inc

MACHINEOVERRIDES =. "mx952:"

OEI_SOC    = "mx952"

SYSTEM_MANAGER_CONFIG = "mx952evk"
