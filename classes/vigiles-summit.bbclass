# Report the Vigiles manifest "machine" field as <image>-<machine>.
#
# meta-timesys always writes MACHINE there. Rather than patching it, rewrite
# the field in the manifest right after do_vigiles_image writes it and before
# do_vigiles_check uploads it.

VIGILES_MACHINE_NAME ?= "${IMAGE_BASENAME}-${MACHINE}"

python vigiles_summit_machine_name() {
    import json

    machine = d.getVar('VIGILES_MACHINE_NAME')
    if not machine:
        return

    max_len = int(d.getVar('VIGILES_MANIFEST_NAME_MAX_LENGTH'))
    suffix = d.getVar('VIGILES_MANIFEST_SUFFIX')
    name = d.getVar('VIGILES_MANIFEST_NAME')[:max_len]

    # Same link name vigiles_write_manifest() creates; it points at the
    # timestamped manifest, so writing through it updates both.
    link = os.path.join(d.getVar('VIGILES_DIR'), name[:max_len - len(suffix) - 1] + suffix)

    with open(link) as f:
        manifest = json.load(f)
    manifest['machine'] = machine
    with open(link, 'w') as f:
        json.dump(manifest, f, sort_keys=True, separators=(",", ":"))
}

do_vigiles_image[postfuncs] += "vigiles_summit_machine_name"
