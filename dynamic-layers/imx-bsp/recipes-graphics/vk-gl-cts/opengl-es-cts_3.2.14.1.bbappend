FILESEXTRAPATHS:prepend := "${THISDIR}/${BP}:"

# meta-imx only provides a 3.2.14.0 bbappend (masked in layer.conf); carry the
# same patches for the 3.2.14.1 recipe from meta-openembedded.
SRC_URI += " \
    file://0001-MGS-4031-Report-NotSupported-for-OpenVG-tests-on-non.patch \
    file://0002-CL489625-escts-3.2.8-Fix-escts3.2.8-fail-on-8mm-boar.patch"
