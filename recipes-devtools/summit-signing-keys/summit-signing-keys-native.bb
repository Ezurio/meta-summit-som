SUMMARY = "PKCS#11 key wrappers for Cloud HSM signing"
DESCRIPTION = "Generates the PEM key wrappers, and the matching FIT \
    certificate, that SIG_KEY_PATH points to when a Cloud HSM backend is \
    selected, and the symmetric keys derived from the Cloud HSM HMAC key."
LICENSE = "MIT"
LIC_FILES_CHKSUM = "file://${COMMON_LICENSE_DIR}/MIT;md5=0835ade698e0bcf8506ecda2f7b4f302"

inherit native
inherit ${@oe.utils.ifelse('${CLOUD_HSM_BACKEND}', 'summit-key-provider', '')}

python () {
    # Machine specific, as the keys depend on the machine, such as the DEK length
    # and which key roles it signs with. native.bbclass sets the build arch after
    # the recipe, so this has to be done here.
    d.setVar('PACKAGE_ARCH', d.getVar('MACHINE_ARCH'))
    if not d.getVar('CLOUD_HSM_BACKEND'):
        raise bb.parse.SkipRecipe('no Cloud HSM backend is selected')
    derived_keys = d.getVar('SUMMIT_DERIVED_KEYS')
    if derived_keys is None or (derived_keys and not derived_keys.split()):
        bb.fatal('summit-signing-keys-native: machine %s must set SUMMIT_DERIVED_KEYS; an empty list is allowed'
                 % d.getVar('MACHINE'))
    d.setVarFlag('do_install', 'network', '1')
}

# The output has the key wrappers and the certificate of the signing keys, and
# the derived keys, such as the SMEK, are secret: never put it in sstate, which
# can be shared. The recipe runs again in a fresh TMPDIR.
SSTATE_SKIP_CREATION = "1"

SRC_URI = "file://pkcs11_hmac.py"
S = "${UNPACKDIR}"
SUMMIT_PKCS11_HMAC = "${UNPACKDIR}/pkcs11_hmac.py"

DEPENDS = "${SUMMIT_KEY_PROVIDER_TOOL_DEPENDS} openssl-native python3-pkcs11-native"

UBOOT_SIGN_KEYNAME ??= "dev"
UBOOT_SIGN_IMG_KEYNAME ??= ""

do_configure[noexec] = "1"
do_compile[noexec] = "1"

summit_signing_keys_wrap() {
    summit_key_provider_materialize_key "$1" "$2" || \
        bbfatal "${CLOUD_HSM_BACKEND} key materialization failed for the $3 key; check the Cloud HSM credentials"
}

do_install() {
    summit_key_provider_check_roles
    summit_key_provider_setup_env

    keydir="${D}${datadir}/summit-signing-keys"
    install -d "$keydir"

    for name in ${UBOOT_SIGN_KEYNAME} ${UBOOT_SIGN_IMG_KEYNAME}; do
        [ ! -e "$keydir/$name.key" ] || continue
        summit_signing_keys_wrap \
            "${@summit_key_provider_token_label(d.getVar('HSM_FIT_KEY_ID'))}" \
            "$keydir/$name.key" FIT
        summit_key_provider_materialize_cert \
            "$keydir/$name.key" "$keydir/$name.crt" "$name"
    done

    case " ${CLOUD_HSM_REQUIRED_ROLES} " in
    *" KEY "*)
        summit_signing_keys_wrap \
            "${@summit_key_provider_token_label(d.getVar('HSM_KEY_ID'))}" \
            "$keydir/smpk.key" SMPK
        summit_key_provider_materialize_cert \
            "$keydir/smpk.key" "$keydir/smpk.crt" smpk
        ;;
    esac

    summit_signing_keys_wrap \
        "${@summit_key_provider_token_label(d.getVar('HSM_UPDATE_KEY_ID'))}" \
        "$keydir/update_signing.key" update

    # Each entry is <context name>:<bytes>:<file in SIG_KEY_PATH>
    for entry in ${SUMMIT_DERIVED_KEYS}; do
        name="${entry%%:*}"
        rest="${entry#*:}"
        bytes="${rest%%:*}"
        file="${rest#*:}"
        case "$name:$bytes:$file" in
        "$entry") ;;
        *) bbfatal "Bad SUMMIT_DERIVED_KEYS entry '$entry'; expected name:bytes:file" ;;
        esac
        [ -n "$name" ] && [ -n "$bytes" ] && [ -n "$file" ] || \
            bbfatal "Bad SUMMIT_DERIVED_KEYS entry '$entry'; expected name:bytes:file"
        summit_key_provider_derive_key \
            "summit-key-provider/v1/$name" "$bytes" "$keydir/$file"
    done

    install -D -m 0755 "${SUMMIT_PKCS11_HMAC}" "${D}${bindir}/pkcs11_hmac.py"
}

FILES:${PN} += "${datadir}/summit-signing-keys"
