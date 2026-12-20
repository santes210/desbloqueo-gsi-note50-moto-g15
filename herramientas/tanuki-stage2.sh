#!/usr/bin/env bash
# Copia de compatibilidad: la corrida real vive en tanuki/tanuki-stage2.sh
# (usa tanuki/bin/fastboot + tanuki/bin/lamu-kaeru.bin).
# La versión anterior apuntaba a extracted/bin/, carpeta que no existe en el
# repo: por eso fallaba con "No existe el fichero o el directorio".
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
exec bash "$SCRIPT_DIR/tanuki/tanuki-stage2.sh" "$@"
