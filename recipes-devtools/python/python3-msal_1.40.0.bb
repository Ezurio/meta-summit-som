DESCRIPTION = "Microsoft Authentication Library (MSAL) for Python makes it easy to authenticate to Microsoft Entra ID."
HOMEPAGE = "https://github.com/AzureAD/microsoft-authentication-library-for-python"
LICENSE = "MIT"
LIC_FILES_CHKSUM = "file://LICENSE;md5=96e6ceb9fdbb835a67d769806fc98f9b"


SRC_URI[sha256sum] = "333d1bd95a4cf81034b187b96077db46d7e501a2e4eb3ccad10e3d842ea92b8b"

inherit pypi setuptools3

RDEPENDS:${PN} += " \
    ${PYTHON_PN}-requests \
    ${PYTHON_PN}-cryptography \
    ${PYTHON_PN}-pyjwt \
    "

BBCLASSEXTEND = "native nativesdk"