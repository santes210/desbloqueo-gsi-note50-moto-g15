#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FB="$SCRIPT_DIR/extracted/bin/fastboot"
KAERU="$SCRIPT_DIR/extracted/bin/lamu-kaeru.bin"
echo "== Stage2: desbloquear + kaeru (requiere telefono en fastboot) =="
"$FB" devices
"$FB" getvar unlocked
echo ">>> Confirma el desbloqueo en el telefono con Vol+ si lo pide"
"$FB" flashing unlock
"$FB" flash lk_a "$KAERU"
"$FB" flash lk_b "$KAERU"
"$FB" reboot-bootloader
sleep 3
"$FB" getvar product
"$FB" oem kaeru-version
echo "STAGE2_DONE"
