# summit-prov-imx provisioning

## Purpose

`summit-prov-imx` provides a way to include secrets in an image without placing
the plaintext provisioning archive or its decryption key in the target root
filesystem. A product supplies certificates, private keys, and other data in a
`prov_data` directory. During the secured build, the recipe creates an archive
and encrypts it with a fleet AES-256 key. The target asks the EdgeLock
Secure Enclave (ELE) to unwrap that fleet key and perform the authenticated
decryption.

It supports the i.MX91, i.MX93 and i.MX95 families (including the i.MX952 and
i.MX937). The i.MX8M parts have no ELE.

The design separates the following material:

- **Provisioning content**: files that must be secret on the target, supplied in
  `prov_data/` and encrypted before entering the image.
- **Fleet AES key**: encrypts the provisioning archive on the build host. It is
  wrapped for ELE and is never installed in plaintext. Cloud HSM builds derive
  it from a dedicated HMAC context; local builds supply it as a file.
- **Persistent ELE import master**: derived independently on the build host and
  by ELE on the target using ECDH and HKDF. Its plaintext is a temporary build
  intermediate and is never installed on the target.
- **OEM signing key**: authenticates the signed ELE key-exchange request. Its
  certificate must belong to the OEM SRK table trusted by the device.
- **OEM key-agreement key**: a separate stable P-256 key used for ECDH with ELE.
  Cloud HSM builds keep its private key in the HSM and use PKCS#11 key agreement.
- **NXP production key-agreement key**: lets the build host and ELE derive the
  same import master. ELE holds the private key; the build uses the corresponding
  NXP public key.

The inputs included in this repository are provided only as a development
example and must not be used in production. You must generate and supply
your own product-specific provisioning content and secret cryptographic inputs,
and protect all associated private key material.

## Build and runtime flow

1. The recipe uses SPSDK and the secured build's AHAB signer to create a signed
   key-exchange message requesting persistent `OEM_IMPORT_MK_SK` key ID 1.
2. The build derives the same master on the host and uses SPSDK to create an ELE
   key-import TLV that wraps the fleet AES key. Local builds use the PEM OEM
   key; Cloud HSM builds use PKCS#11 ECDH followed by the same HKDF-SHA256.
3. The recipe archives `prov_data/` deterministically and encrypts it with the
   fleet key using AES-256-GCM and a fresh 12-byte nonce.
4. The image contains only the signed message, OEM public key, wrapped-key TLV,
   encrypted payload, and checksums. Temporary derived keys are deleted during
   the build.
5. The helper reads the device lifecycle from ELE and stops before touching the
   key store unless the device is OEM Closed or OEM Locked. It then attempts to
   import the volatile fleet key using persistent master ID 1. If the master is
   absent, it authenticates the signed message, performs one strict
   key-exchange operation to create the master, and retries the import. ELE
   persistence blobs are backed by `nvm_daemon` storage.
6. The helper uses the imported volatile key to authenticate and decrypt the
   provisioning payload. The volatile key disappears when its key store is
   closed or the device reboots.
7. On first boot, `summit-prov-imx.service` waits for `/data`, the ELE NVM
   daemon, and the TEE supplicant. Its wrapper verifies `SHA256SUMS`, decrypts
   the archive into a private temporary directory, initializes the OP-TEE
   PKCS#11 token, and imports the archive's certificates and private keys.
8. The wrapper copies optional `data/` content to `/data/prov`, removes all
   temporary plaintext, and creates `/data/.provisioned` only after every step
   succeeds. Later boots skip provisioning when that persistent marker exists.

The helper also accepts `--reuse-only`. This mode requires the key store and
persistent master ID 1 to exist, verifies the master's attributes, and never
attempts to create either one.

This flow is used when `SECURE_BOOT = "1"`. Other builds use the non-secure
flow described below.

## Input layout

The `prov_data` and `summit-prov-imx` input directories must be direct
subdirectories of `SIG_SUPPORT_PATH`. The recipe also uses the existing secured
AHAB build configuration and SRK certificates under that path, and the AHAB
signer from `SIG_KEY_PATH` (by default `${SIG_SUPPORT_PATH}/keys`). For
example, when `SIG_SUPPORT_PATH` is `/path/to/keys/nitrogen/ahab`, it reads:

    /path/to/keys/nitrogen/ahab/
    ├── spsdk_ahab.yaml
    ├── keys/                     # OEM AHAB signer
    ├── crts/                     # OEM AHAB SRK certificates
    ├── prov_data/
    │   ├── keystore/
    │   └── data/                 # optional
    └── summit-prov-imx/
        ├── nxp-prod-ka-public.bin
        ├── oem-ka-private.pem
        └── fleet-aes-256.bin

  The source tree provides development inputs in `keys/nitrogen/ahab`. Those
  credentials and provisioning files are exposed because they are committed to
  the repository and must not protect production data. Production builds must
  set `SIG_SUPPORT_PATH` to a customer-controlled directory containing independently
  generated source keys, credentials, and provisioning content in the same
  layout.

The `prov_data` tree must contain a `keystore` directory and may also contain a
`data` directory. The keystore hierarchy follows the TI provisioning format:

    prov_data/
    ├── keystore/
    │   ├── 01/                  # PKCS#11 object ID
    │   │   ├── cert/
    │   │   │   └── device.der
    │   │   └── privkey/
    │   │       └── device.der
    │   └── 02/
    │       └── ...
    └── data/                    # optional; copied to /data/prov

Each immediate directory below `keystore/` supplies the PKCS#11 object ID.
Every DER certificate below its `cert/` directory is imported as a certificate
and its public key is imported as a public-key object. DER keys below
`privkey/` are imported as private-key objects. The filename stem becomes the
object label.

Configure only the common parent path:

    SIG_SUPPORT_PATH = "/secure/build-inputs/product/nitrogen/ahab"

Non-secure builds only read `prov_data/`; the other inputs are not required.

## Cloud HSM provisioning keys

With `CLOUD_HSM_BACKEND = "aws-kms"` and `SECURE_BOOT = "1"`, the recipe
replaces both local secret inputs:

- `fleet-aes-256.bin` is derived by this recipe's `do_install` from
  `AWS_KMS_DERIVE_KEY_ARN`, using HMAC-SHA256 with the exact context
  `summit-key-provider/v1/imx-provisioning-fleet`. This context is distinct
  from the boot DEK, SMEK, and BMEK contexts. The 32-byte result exists only in
  a private work directory during `do_install` and is never installed in the
  target.
- The new `OEM_KA` role selects `AWS_KMS_OEM_KA_KEY_ARN`. This must identify an
  `ECC_NIST_P256` KMS key with `KeyUsage = KEY_AGREEMENT`, not a signing key
  or HMAC key. Its private key never leaves KMS. PKCS#11 exposes its public key
  and derives a temporary, extractable ECDH shared secret for host-side HKDF.
  The build destroys the PKCS#11 secret object after reading it and removes
  temporary import-master files after generating the TLV.

Configure these in addition to the existing AHAB, FIT, and update signing keys:

```bitbake
AWS_KMS_DERIVE_KEY_ARN = "<HMAC_256 key ARN>"
AWS_KMS_OEM_KA_KEY_ARN = "<ECC_NIST_P256 KEY_AGREEMENT key ARN>"
```

The HMAC key needs `kms:DescribeKey` and `kms:GenerateMac`. The OEM key-agreement
key needs `kms:DescribeKey`, `kms:GetPublicKey`, and `kms:DeriveSharedSecret`.
Secure Cloud HSM builds of `summit-prov-imx` require both ARNs, even when
`ENCRYPTED_BOOT = "0"`. `AWS_KMS_OEM_KA_KEY_ARN` is specific to provisioning.
Encrypted HAB4 and AHAB builds also require `AWS_KMS_DERIVE_KEY_ARN` for the
boot DEK, even without `summit-prov-imx`. Non-secure provisioning continues
to use its random per-build key.

Only `nxp-prod-ka-public.bin` is read from the `summit-prov-imx/` input directory
in Cloud HSM builds. The local `oem-ka-private.pem` and `fleet-aes-256.bin` files
are neither read nor required. The selected fleet key is used for both the ELE
import TLV and archive encryption. `encrypt_prov_data.py` still consumes a raw
32-byte key file; no separate AWS integration is needed in that script.

The provisioning generator uses standard `CKM_ECDH1_DERIVE` with `CKD_NULL`,
followed by HKDF-SHA256 on the host. A future Cloud HSM backend must expose the
`HSM_OEM_KA_KEY_ID` role, PKCS#11 module and token/key labels, and support this
operation with an extractable session shared secret. It must not export the
OEM private key.

### Migrating an existing provisioning domain

Changing the OEM key-agreement key changes the persistent import master.
An existing master at ELE key ID 1 cannot unwrap fleet keys produced under a
different OEM key. Preserve the existing key through a supported secure import
process, or treat the new KMS key as a new provisioning domain requiring an
explicit device migration. This build does not migrate devices or export KMS
private keys.

Switching from a local fleet key to the derived fleet key changes the payload
encryption key. The build generates the matching TLV and payload together, so
this does not require changing an existing import master if the OEM
key-agreement key and NXP key remain the same.

## i.MX95 family: ML-DSA second signature

The i.MX95, i.MX952 and i.MX937 use a V2 AHAB container, which can carry an
ML-DSA signature next to the EC one. The signed key-exchange message is built
the same way as the kernel and `flash.bin` signatures: uncomment `signer_#2`
and `srk_table_#2` in `spsdk_ahab.yaml` and put the ML-DSA key (`.pem`, in
`keys/`) and the SRK public keys (`.pub`, in `crts/`) next to the EC ones.
SPSDK 3.13 takes ML-DSA-65 and ML-DSA-87. With an HSM, `HSM_AHAB_PQC_KEY_ID`
supplies `signer_#2`. The other families ignore these entries.

The signed message is 576 bytes for a V1 container (i.MX91 and i.MX93). A V2
container is 664 bytes with the EC signature only, 6248 bytes with ML-DSA-65
and 8208 bytes with ML-DSA-87. `summit-prov-imx` checks the V2 size against
the length in the container header. The key-import TLV stays 141 bytes.

The device must have the PQC SRK table hash fused (`pqc_srkh`) next to the
classic one. Export `nxp-prod-ka-public.bin` from a device of the family you build for, with
`--family` set accordingly. The development file was exported from i.MX93 devices.

## Device lifecycle

Secure provisioning requires the device to have the product SRK table hash
fused and to be in OEM Closed or OEM Locked. ELE only performs the signed key
exchange when the SRK table hash is fused, and the NXP production
key-agreement key used to build the artifacts is the one ELE reports in OEM
Closed and OEM Locked. The helper reads the lifecycle from ELE, logs the raw
value, and refuses to create or use the key store in any other lifecycle.

Fusing the SRK table hash is irreversible. A device that boots a secured image
with the SRK table hash fused is moved to OEM Closed by U-Boot, so only fuse
devices intended to be closed. For evaluation, use a non-secure build instead.

## Non-secure builds

When `SECURE_BOOT` is not `1`, the recipe does not use ELE. It encrypts the
provisioning archive with AES-256-CBC using a random key and IV generated for
each build, and writes that key and IV into the installed
`summit-prov-imx.sh`. On first boot the wrapper decrypts the archive with
`openssl` and then imports it exactly as in the secure flow. This works on
devices in any lifecycle, including OEM Open with no fuses written.

The decryption key is stored in cleartext in the root filesystem, so this mode
only obscures `prov_data`; it does not protect it. It is intended for
evaluation and development and must only be used with test provisioning data.
The customer `fleet-aes-256.bin` and other secret inputs are never used or
installed by a non-secure build.

## Customer-provided cryptographic inputs

### `nxp-prod-ka-public.bin`

The NXP production key-agreement public key corresponding to the private key
available to ELE as key ID `0x70000000`. It is public key material, but it is
not a fixed per-family constant. In the OEM Open lifecycle, every device
reports the same generic key, whether or not the SRK table hash is fused. Once
the device is OEM Closed, ELE reports a key bound to the fused SRK table hash;
OEM Closed and OEM Locked devices with the same SRK table hash report the same
key. A key exported in one state derives a different import master in another,
and the key-import TLV is then rejected on the target. Because this is public
key material, it does not need the protection required for
`oem-ka-private.pem` and `fleet-aes-256.bin`.

Export this key from a device fused with the product SRK table hash and moved
to OEM Closed (or later), for example from U-Boot with SPSDK:

    nxpele --family mx93 --device uboot_serial --port /dev/ttyUSB0,115200 \
        export-nxp-prod-ka-puk --key-id 0x70000000 \
        --output summit-prov-imx/nxp-prod-ka-public.bin

The recipe accepts the raw 64-byte `X || Y` form produced by this command or
the 65-byte uncompressed SEC1 form with a leading `0x04` byte, and rejects
values that are not valid P-256 points.

Devices must be provisioned after they are OEM Closed.
The generated master and fleet keys use the `CURRENT` lifecycle attribute,
which ELE resolves when the key is created. Devices provisioned in OEM Closed
continue to work after they are moved to OEM Locked.

The development input in `keys/nitrogen/ahab` was exported from devices fused
with the development SRK table in the OEM Closed and OEM Locked lifecycles, and
is valid only for devices in those states.

### `oem-ka-private.pem`

A stable P-256 OEM key-agreement private key for local-key builds. SPSDK uses it with the NXP
production key-agreement public key to derive the persistent ELE import master.
The recipe derives `oem-ka-public.bin` from this key during the build.

This is secret product key material. It must remain stable for every device that
shares this provisioning domain. Changing it derives a different master and
makes newly generated fleet-key TLVs incompatible with master ID 1 already
stored on deployed devices.

Generate a new product key with:

    openssl ecparam -name prime256v1 -genkey -noout \
        -out summit-prov-imx/oem-ka-private.pem

### `fleet-aes-256.bin`

The 32-byte AES-256 fleet key used by local-key builds to encrypt the provisioning archive. The
recipe also wraps this same key in the generated ELE import TLV.

This is secret build input and is never installed in the image. Generate a new
product fleet key with:

    openssl rand 32 > summit-prov-imx/fleet-aes-256.bin

This key may be rotated. Each build generates the encrypted payload and
key-import TLV together, ensuring that both use the supplied fleet key.

### Secured AHAB signing inputs

The recipe reuses `spsdk_ahab.yaml`, its selected OEM signer, and its SRK
certificate table from `SIG_SUPPORT_PATH` and `SIG_KEY_PATH`. These are the same trust inputs used to
sign the secured AHAB boot image. The selected signer and SRK table must match
the SRK table hash provisioned on the target; otherwise ELE rejects the signed
key-exchange message.

Production private keys must be supplied through the product's approved secure
build and key-management process. The development keys included in this
repository are public examples and provide no production security.

## Build-generated artifacts

The following files are generated as part of `summit-prov-imx:do_install`; they
are not customer inputs:

### `key-exchange.bin`

A signed SPSDK message authorizing ELE to perform ECDH/HKDF key agreement and
create a persistent 256-bit `OEM_IMPORT_MK_SK` at explicit key ID 1. It binds
the key attributes, lifecycle, key-store ID, OEM ECDH public key, and NXP
production key-agreement key ID. The message is signed by the OEM SRK signer
selected by the secured AHAB build.

### `oem-ka-public.bin`

The raw 64-byte P-256 OEM key-agreement public key in `X || Y` format, derived
from `oem-ka-private.pem`, or read from the Cloud HSM's OEM key-agreement key.
ELE uses it with its NXP production private key to reproduce the import master
derived on the build host.

### `key-import-tlv.bin`

An ELE key-import TLV containing the fleet AES key wrapped with RFC 3394 and
authenticated with CMAC under keys derived from `OEM_IMPORT_MK_SK` ID 1. It
requests a volatile AES-256 key permitted for GCM decryption in the current
lifecycle.

The build temporarily produces the shared secret, import master, wrapping key,
and CMAC key while generating these artifacts. The recipe removes those derived
secrets after generating the TLV; they are not installed or added to the target
package.

## Recipe output

The recipe creates a deterministic `prov-data.tar.gz`, which must not exceed
65,520 bytes. ELE decrypts the payload in a single operation, and the kernel ELE
driver's 128 KiB per-user shared memory must hold both the ciphertext and the
plaintext. The same limit applies to non-secure builds.

Secure builds encrypt the archive with AES-256-GCM using a fresh 12-byte
(96-bit) nonce and package:

    nonce || ciphertext || 16-byte authentication tag

The target package of a secure build contains only:

- `key-exchange.bin`
- `oem-ka-public.bin`
- `key-import-tlv.bin`
- `prov-data.tar.gz.aes-gcm`
- a generated target-side `SHA256SUMS` covering the four files above

A non-secure build instead contains `prov-data.tar.gz.aes-cbc` and a
`SHA256SUMS` covering it, and its decryption key and IV are in
`summit-prov-imx.sh`.

It also installs and enables `summit-prov-imx.service` and its orchestration
wrapper. The service is a systemd oneshot ordered after `mount_data.service`,
`nvm_daemon.service`, and `tee-supplicant@teepriv0.service`. Runtime progress
and errors are available in the systemd journal.

The target-side manifest supports detection of accidental artifact corruption;
it is not an authenticity mechanism. ELE authentication of the signed message,
wrapped key, and AES-GCM payload provides the cryptographic authenticity checks.

It does not contain the plaintext provisioning archive, fleet AES key, derived
master, shared secret, OEM key-agreement private key, or OEM signing private
keys. Non-secure builds contain none of the customer secret inputs either, but
do contain the per-build key that decrypts the archive.

The decrypted archive exists only in a mode-0700 temporary directory. An exit
trap removes that directory on success, failure, or termination. The persistent
completion marker is written only after PKCS#11 import and optional data copy
complete successfully.
