#!/bin/sh
# SPDX-License-Identifier: LicenseRef-Ezurio-Clause
# Copyright (C) 2026 Ezurio

set -e

SCRIPT_DIR=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
# Give both run-time and DFU-mode IDs so dfu-util does not fall back to
# matching any device in DFU mode.
ROM_DFU_DEVICE=0451:6165,0451:6165
GADGET_DFU_DEVICE=1fa3:0003,1fa3:0003
# Time for a stage to drop off the bus and the next one to initialize USB.
STAGE_DELAY=2

die() {
    printf 'ti-ram: %s\n' "$*" >&2
    exit 1
}

command -v dfu-util >/dev/null 2>&1 || die "dfu-util is required"
command -v sha256sum >/dev/null 2>&1 || die "sha256sum is required"
if [ -f "${SCRIPT_DIR}/tispl.bin" ]; then
    command -v fastboot >/dev/null 2>&1 || die "fastboot is required"
fi

# Prepend the DFU options to the caller's arguments so every dfu-util call
# below receives them via "$@" without relying on word splitting.
FASTBOOT_SERIAL=
if [ -n "${DFU_PATH:-}" ]; then
    set -- -p "${DFU_PATH}" "$@"
    FASTBOOT_SERIAL="usb:${DFU_PATH}"
elif [ -n "${DFU_SERIAL:-}" ]; then
    set -- -S "${DFU_SERIAL}" "$@"
    FASTBOOT_SERIAL="${DFU_SERIAL}"
fi

fb() {
    if [ -n "${FASTBOOT_SERIAL}" ]; then
        fastboot -s "${FASTBOOT_SERIAL}" "$@"
    else
        fastboot "$@"
    fi
}

dfu_download() (
    device=$1
    alt=$2
    file=$3
    shift 3

    output=$(dfu-util -w "$@" -d "${device}" -a "${alt}" \
        -D "${file}" 2>&1) || true
    printf '%s\n' "${output}"
    printf '%s\n' "${output}" | grep -Fq "Download done." || \
        die "$(basename "${file}") transfer failed"
)

(cd "${SCRIPT_DIR}" && sha256sum -c manifest.sha256) || \
    die "rescue archive integrity check failed"

printf '%s\n' "Waiting for ROM DFU and downloading tiboot3.bin"
dfu_download "${ROM_DFU_DEVICE}" bootloader \
    "${SCRIPT_DIR}/tiboot3.bin" "$@"

if [ ! -f "${SCRIPT_DIR}/tispl.bin" ]; then
    printf '%s\n' "No tispl.bin in archive; tiboot3.bin transferred"
    exit 0
fi

# tiboot3.bin returns to the ROM (or the R5 SPL, which presents the same DFU
# identity), which then asks for tispl.bin via the "bootloader" entity.
printf '%s\n' "Waiting for ROM DFU and downloading tispl.bin"
sleep "${STAGE_DELAY}"
dfu_download "${ROM_DFU_DEVICE}" bootloader \
    "${SCRIPT_DIR}/tispl.bin" "$@"
# The R5 SPL stays in its DFU loop until the host detaches, whereas the ROM
# has already moved on. Do not wait, so this fails fast when the ROM did it.
dfu-util "$@" -d "${ROM_DFU_DEVICE}" -a bootloader -e || true

# The A53 SPL DFU serves u-boot.img; the detach request makes it start the
# image it received.
printf '%s\n' "Waiting for A53 SPL DFU and downloading u-boot.img"
sleep "${STAGE_DELAY}"
dfu_download "${GADGET_DFU_DEVICE}" u-boot.img \
    "${SCRIPT_DIR}/u-boot.img" "$@"
dfu-util "$@" -d "${GADGET_DFU_DEVICE}" -a u-boot.img -e || true

# U-Boot proper runs 'fastboot -l ${loadaddr}', so the download lands at
# loadaddr. U-Boot commands can be sent before 'continue' with
# 'fastboot oem run:<command>', e.g. to set 'conf' as set-mode does.
printf '%s\n' "Waiting for U-Boot fastboot and downloading kernel.itb"
fb stage "${SCRIPT_DIR}/kernel.itb"

# 'continue' makes the U-Boot 'fastboot' command return; bootcmd then boots
# the downloaded FIT with bootm.
fb continue

printf '%s\n' "FIT transferred; target is booting"
