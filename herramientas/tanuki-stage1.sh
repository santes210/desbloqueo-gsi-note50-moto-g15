#!/usr/bin/env bash
# Copia de compatibilidad: la corrida real vive en tanuki/tanuki-stage1.sh
# (ahí está su bin/ completo: antumbra, DA_BR, preloader, kaeru, fastboot).
# Este wrapper existe para que `herramientas/tanuki-stage1.sh` también funcione
# sin copiar bin/ duplicado. Equivalente directo:
#   cd herramientas/tanuki && ./tanuki-stage1.sh
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
exec bash "$SCRIPT_DIR/tanuki/tanuki-stage1.sh" "$@"
