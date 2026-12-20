#!/usr/bin/env bash
#
# SPDX-FileCopyrightText: 2025-2026 Roger Ortiz (@R0rt1z2) <roger@r0rt1z2.com>
# SPDX-FileCopyrightText: 2025-2026 Shomy (@shomykohai) <git@itssho.my>
#
# SPDX-License-Identifier: AGPL-3.0-or-later
#

if [ -z "${BASH_VERSION:-}" ]; then
    exec bash "$0" "$@"
fi

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ANTUMBRA="$SCRIPT_DIR/bin/antumbra"
FASTBOOT="$SCRIPT_DIR/bin/fastboot"
DA="$SCRIPT_DIR/bin/DA_BR.bin"
BACKUPS_DIR="$SCRIPT_DIR/backups"
LOG_DIR="$SCRIPT_DIR/logs"

if [ -t 1 ] && [ "${TERM:-dumb}" != "dumb" ]; then
    C_RESET=$'\033[0m'; C_WHITE=$'\033[1;37m'; C_CYAN=$'\033[0;36m'
    C_GREEN=$'\033[0;32m'; C_YELLOW=$'\033[0;33m'; C_RED=$'\033[0;31m'; CLEAR=$'\033[H\033[2J'
else
    C_RESET=''; C_WHITE=''; C_CYAN=''; C_GREEN=''; C_YELLOW=''; C_RED=''; CLEAR=''
fi

mkdir -p "$BACKUPS_DIR" "$LOG_DIR"
LOG_FILE="$LOG_DIR/tanuki_$(date +%Y%m%d_%H%M%S).txt"
exec > >(tee -a "$LOG_FILE") 2>&1

log()  { echo -e "${C_WHITE}[$(date +%H:%M:%S)]${C_RESET} ${C_CYAN}$*${C_RESET}"; }
warn() { echo -e "${C_WHITE}[$(date +%H:%M:%S)]${C_RESET} ${C_YELLOW}$*${C_RESET}"; }
ok()   { echo -e "${C_WHITE}[$(date +%H:%M:%S)]${C_RESET} ${C_GREEN}$*${C_RESET}"; }
die()  { echo -e "${C_WHITE}[$(date +%H:%M:%S)]${C_RESET} ${C_RED}ERROR: $*${C_RESET}" >&2; exit 1; }

trap 'trap - INT TERM; echo; kill 0 2>/dev/null; exit 130' INT TERM

set_byte_at_offset() {
    printf "\\x$(printf '%02x' "$3")" | dd of="$1" bs=1 seek="$2" count=1 conv=notrunc status=none
}

set_last_byte() {
    local size
    size=$(wc -c < "$1")
    set_byte_at_offset "$1" $((size - 1)) "$2"
}

PRELOADER="$BACKUPS_DIR/preloader.bin"
PRELOADER_BACKUP="$BACKUPS_DIR/preloader_backup.bin"
OEM_MFD="$BACKUPS_DIR/oem_mfd.bin"
PROINFO="$BACKUPS_DIR/proinfo.bin"
FRP="$BACKUPS_DIR/frp.bin"
PRELOADER_RAW="$SCRIPT_DIR/bin/preloader_raw.img"
KAERU="$SCRIPT_DIR/bin/lamu-kaeru.bin"
BOOT_MSG="$SCRIPT_DIR/bin/boot-bootloader.bin"

printf '%s' "$CLEAR"
rm -rf "$SCRIPT_DIR/.antumbra_state" .antumbra_state 2>/dev/null || true

log ""
warn "!! THIS IS A FREE TOOL BY r0rt1z2 & shomy !!"
warn "!! If you paid for it, you have been scammed !!"
log ""

log "Connect your powered-off phone now..."

log "Reading preloader..."
"$ANTUMBRA" read --da "$DA" preloader "$PRELOADER" || die "Failed to read preloader"
"$ANTUMBRA" read --da "$DA" preloader_backup "$PRELOADER_BACKUP" || die "Failed to read preloader_backup"

log "Reading oem_mfd..."
"$ANTUMBRA" read --da "$DA" oem_mfd "$OEM_MFD" || die "Failed to read oem_mfd"

log "Reading proinfo..."
"$ANTUMBRA" read --da "$DA" proinfo "$PROINFO" || die "Failed to read proinfo"

log "Reading frp..."
"$ANTUMBRA" read --da "$DA" frp "$FRP" || die "Failed to read frp"

log "Reading extra critical partitions (extra safety backups)..."
for extra_part in nvram nvdata persist nvcfg lk_a lk_b seccfg protect1 protect2; do
    "$ANTUMBRA" read --da "$DA" "$extra_part" "$BACKUPS_DIR/$extra_part.bin" || die "Failed to read $extra_part"
done

log "Patching partitions..."
set_byte_at_offset "$OEM_MFD" 4096 1
set_byte_at_offset "$PROINFO" 552 1
set_last_byte "$FRP" 1

log "Flashing oem_mfd..."
"$ANTUMBRA" x-flash rsc-flash oem_mfd "$OEM_MFD" --da "$DA" || die "Failed to flash oem_mfd"

log "Flashing proinfo..."
"$ANTUMBRA" x-flash rsc-flash proinfo "$PROINFO" --da "$DA" || die "Failed to flash proinfo"

log "Flashing frp..."
"$ANTUMBRA" x-flash rsc-flash frp "$FRP" --da "$DA" || die "Failed to flash frp"

log "Flashing preloader..."
"$ANTUMBRA" write --da "$DA" preloader "$PRELOADER_RAW" || die "Failed to flash preloader"

log "Flashing preloader_backup..."
"$ANTUMBRA" write --da "$DA" preloader_backup "$PRELOADER_RAW" || die "Failed to flash preloader_backup"

log "Rebooting to bootloader..."
"$ANTUMBRA" x-flash rsc-flash misc "$BOOT_MSG" --da "$DA" || die "Failed to write misc"

log ""
ok "STAGE1_DONE: respaldos en $BACKUPS_DIR; oem_mfd/proinfo/frp parcheados; preloader/preloader_backup escritos; misc listo para fastboot."
ok "Siguiente fase (manual/fastboot): encender a fastboot, flashing unlock, flashear kaeru lk_a/lk_b."
