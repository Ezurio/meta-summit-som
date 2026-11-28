# SPSDK family name mapping for AHAB devices
SPSDK_FAMILY:mx8ulp-generic-bsp = "mx8ulp"
SPSDK_FAMILY:mx8qm-generic-bsp = "mimx8qm"
SPSDK_FAMILY:mx91-generic-bsp = "mx91"
SPSDK_FAMILY:mx93-generic-bsp = "mx93"
SPSDK_FAMILY:mx95-generic-bsp = "mx95"
# SPSDK has no mx937 family, the i.MX937 parts are aliases of the i.MX952 one
SPSDK_FAMILY:mx952-generic-bsp = "mx952"
SPSDK_FAMILY:mx937-generic-bsp = "mimx93714"

# The AHAB container of these has a post-quantum (ML-DSA) second signature. The
# i.MX952 and i.MX937 overrides include mx95-generic-bsp.
SPSDK_AHAB_PQC ?= "0"
SPSDK_AHAB_PQC:mx95-generic-bsp = "1"
