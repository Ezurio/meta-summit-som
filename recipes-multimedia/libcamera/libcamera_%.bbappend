PACKAGECONFIG:summitsom ?= "gst pycamera"

# Sign/verify IPA modules with OpenSSL (already in the image) instead of
# pulling in gnutls; meson only falls back to libcrypto when gnutls is absent.
DEPENDS:remove:summitsom = "gnutls"
DEPENDS:append:summitsom = " openssl"
