# AWS KMS implementation of the summit-key-provider interface.

AWS_KMS_KEY_ARN ??= ""
AWS_KMS_CSF_KEY_ARN ??= ""
AWS_KMS_IMG_KEY_ARN ??= ""
AWS_KMS_FIT_KEY_ARN ??= ""
AWS_KMS_AHAB_KEY_ARN ??= ""
# Optional ML-DSA key of the second signature of an i.MX95 AHAB container
AWS_KMS_AHAB_PQC_KEY_ARN ??= ""
AWS_KMS_UPDATE_KEY_ARN ??= ""
# HMAC_256 key that the symmetric keys, the TI SMEK and the i.MX DEK, are
# derived from. KMS cannot export symmetric keys, so each one is the HMAC of a
# fixed context string. Required with any Cloud HSM signing; it needs
# kms:DescribeKey and kms:GenerateMac.
AWS_KMS_DERIVE_KEY_ARN ??= ""

HSM_KEY_ID = "${AWS_KMS_KEY_ARN}"
HSM_CSF_KEY_ID = "${AWS_KMS_CSF_KEY_ARN}"
HSM_IMG_KEY_ID = "${AWS_KMS_IMG_KEY_ARN}"
HSM_FIT_KEY_ID = "${AWS_KMS_FIT_KEY_ARN}"
HSM_AHAB_KEY_ID = "${AWS_KMS_AHAB_KEY_ARN}"
HSM_AHAB_PQC_KEY_ID = "${AWS_KMS_AHAB_PQC_KEY_ARN}"
HSM_UPDATE_KEY_ID = "${AWS_KMS_UPDATE_KEY_ARN}"
HSM_DERIVE_KEY_ID = "${AWS_KMS_DERIVE_KEY_ARN}"

SUMMIT_KEY_PROVIDER_TOOL_DEPENDS = "\
    aws-kms-pkcs11-native \
    aws-kms-pkcs11-config-native \
    pkcs11-provider-native \
    "
SUMMIT_KEY_PROVIDER_DEPENDS = "${SUMMIT_KEY_PROVIDER_TOOL_DEPENDS} summit-signing-keys-native"
SUMMIT_KEY_PROVIDER_TASK_DEPS = "\
    aws-kms-pkcs11-native:do_populate_sysroot \
    aws-kms-pkcs11-config-native:do_populate_sysroot \
    pkcs11-provider-native:do_populate_sysroot \
    summit-signing-keys-native:do_populate_sysroot \
    "
HSM_PKCS11_LIBRARY = "${STAGING_LIBDIR_NATIVE}/pkcs11/aws_kms_pkcs11.so"
CLOUD_HSM_SPSDK_PKCS11_OPTIONS = "rsa_pkcs_mechanism=true"
CLOUD_HSM_SPSDK_PKCS11_CONFIG_ENV = "AWS_KMS_PKCS11_CONFIG"
CLOUD_HSM_SPSDK_PKCS11_CONFIG_PATH = "${STAGING_DATADIR_NATIVE}/aws-kms-pkcs11/aws-kms-pkcs11-config.json"

# Space-separated NAME=value pairs; values must not contain spaces.
SUMMIT_KEY_PROVIDER_ENV = "\
    AWS_KMS_PKCS11_CONFIG=${CLOUD_HSM_SPSDK_PKCS11_CONFIG_PATH} \
    SPSDK_PKCS11_CONFIG_ENV=${CLOUD_HSM_SPSDK_PKCS11_CONFIG_ENV} \
    SPSDK_PKCS11_CONFIG_PATH=${CLOUD_HSM_SPSDK_PKCS11_CONFIG_PATH} \
    OPENSSL_CONF=${STAGING_ETCDIR_NATIVE}/ssl/openssl.cnf \
    "

summit_key_provider_setup_env() {
    # shellcheck disable=SC2086,SC2163 # BitBake expands this to separate NAME=value words.
    export ${SUMMIT_KEY_PROVIDER_ENV}
}

# CK_TOKEN_INFO.label is exactly 32 bytes. aws-kms-pkcs11 uses the key UUID as
# the token label and truncates it to that limit.
def summit_key_provider_token_label(key_id):
    return (key_id or '').rsplit('/', 1)[-1][:32]

# CKA_LABEL contains the complete AWS KMS key UUID.
def summit_key_provider_key_label(key_id):
    return (key_id or '').rsplit('/', 1)[-1]

summit_key_provider_materialize_key() {
    nativepython3 "${STAGING_BINDIR_NATIVE}/uri2pem.py" \
        --bypass --verify \
        --out "$2" \
        "pkcs11:token=$1;type=private"
}

# Writes a symmetric key derived from the HMAC key HSM_DERIVE_KEY_ID:
# summit_key_provider_derive_key <context> <bytes, 1 to 32> <out>
# The same context always gives the same key; use a distinct one for each key.
# Only summit-signing-keys-native derives, and it sets SUMMIT_PKCS11_HMAC to
# its copy of pkcs11_hmac.py; consumers read the result from SIG_KEY_PATH.
summit_key_provider_derive_key() {
    nativepython3 "${SUMMIT_PKCS11_HMAC}" \
        --module "${HSM_PKCS11_LIBRARY}" \
        --token "${@summit_key_provider_token_label(d.getVar('HSM_DERIVE_KEY_ID'))}" \
        --key-label "${@summit_key_provider_key_label(d.getVar('HSM_DERIVE_KEY_ID'))}" \
        --context "$1" --length "$2" --out "$3" || \
        bbfatal "Deriving '$1' failed; check the Cloud HSM credentials and that the key is HMAC_256"
}

# Writes the TI SMEK, shared by summit-prov-ti and the U-Boot encryption.
# summit_key_provider_derive_smek <out>
summit_key_provider_derive_smek() {
    summit_key_provider_derive_key "summit-key-provider/v1/smek" 32 "$1"
}

# Writes the i.MX DEK of SUMMIT_DEK_BITS bits.
# summit_key_provider_derive_dek <out>
summit_key_provider_derive_dek() {
    summit_key_provider_derive_key "summit-key-provider/v1/dek" "${@int(d.getVar('SUMMIT_DEK_BITS')) // 8}" "$1"
}

summit_key_provider_materialize_cert() {
    "${STAGING_DIR_NATIVE}/usr/bin/openssl" req -new -x509 \
        -key "$1" \
        -out "$2" \
        -days "${CLOUD_HSM_CERT_DAYS}" -nodes \
        -subj "/CN=$3"
}

# Cloud HSM signing is all-or-nothing: every role in CLOUD_HSM_REQUIRED_ROLES
# needs its ARN, and so does the key that the SMEK and DEK are derived from.
summit_key_provider_check_roles() {
    missing=""
    for role in ${CLOUD_HSM_REQUIRED_ROLES}; do
        case "$role" in
        KEY) [ -n "${AWS_KMS_KEY_ARN}" ] || missing="$missing AWS_KMS_KEY_ARN" ;;
        CSF) [ -n "${AWS_KMS_CSF_KEY_ARN}" ] || missing="$missing AWS_KMS_CSF_KEY_ARN" ;;
        IMG) [ -n "${AWS_KMS_IMG_KEY_ARN}" ] || missing="$missing AWS_KMS_IMG_KEY_ARN" ;;
        AHAB) [ -n "${AWS_KMS_AHAB_KEY_ARN}" ] || missing="$missing AWS_KMS_AHAB_KEY_ARN" ;;
        FIT) [ -n "${AWS_KMS_FIT_KEY_ARN}" ] || missing="$missing AWS_KMS_FIT_KEY_ARN" ;;
        UPDATE) [ -n "${AWS_KMS_UPDATE_KEY_ARN}" ] || missing="$missing AWS_KMS_UPDATE_KEY_ARN" ;;
        *) bbfatal "Unknown Cloud HSM role in CLOUD_HSM_REQUIRED_ROLES: $role" ;;
        esac
    done
    [ -n "${AWS_KMS_DERIVE_KEY_ARN}" ] || missing="$missing AWS_KMS_DERIVE_KEY_ARN"
    [ -z "$missing" ] || \
        bbfatal "AWS KMS signing needs a key for every role; set:$missing"
}
