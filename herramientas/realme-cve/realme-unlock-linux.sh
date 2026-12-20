#!/usr/bin/env bash
#
# Desbloqueo realme Note 50 (RMX3834, Unisoc UMS9230) — CVE-2022-38694 (TomKing062)
# Equivalente Linux de unlock_autopatch_9230.bat (misma secuencia, mismo payload).
#
# Uso:
#   ./realme-unlock-linux.sh            # corrida real (requiere teléfono en modo download)
#   ./realme-unlock-linux.sh --dry-run  # solo imprime los comandos, no toca el teléfono
#
# Requisitos ANTES de correr:
#   - Teléfono APAGADO, batería al 100 %, cable USB directo a la PC.
#   - Modo download Unisoc: conectar el cable manteniendo Power + Vol- 7-10 s
#     (dispositivo USB 1782:4d00). Si spd_dump dice "find port failed",
#     cierra/reabre: es el aviso conocido del .bat, no un error fatal.
#   - Dumps del equipo en esta carpeta: splloader.bin y uboot.bin.
#     Si faltan, esta corrida los pide y sale SIN escribir nada; el primer
#     comando de abajo los genera (solo lectura):
#       ./spd_dump --wait 300 exec_addr 0x65015f08 fdl fdl1-dl.bin 0x65000800 \
#                  fdl fdl2-dl.bin 0x9efffe00 exec r splloader r uboot reset
#     Vuelve a correr este script ya con los dumps presentes.
#
# ⚠️  Escribir el SPL borra los datos y, si se interrumpe, puede dejar brick
#     duro sin firmware SPD/UBOOT de rescate. No desconectar durante la corrida.
#
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

DRY_RUN=0
[ "${1:-}" = "--dry-run" ] && DRY_RUN=1

run() {
    echo "+ $*"
    if [ "$DRY_RUN" -eq 0 ]; then "$@"; fi
}

confirm() {
    # En --dry-run nunca bloquea esperando entrada.
    if [ "$DRY_RUN" -eq 1 ]; then return 0; fi
    read -r -p "$1 [escribe SI para continuar]: " ans
    [ "$ans" = "SI" ] || { echo "Cancelado por el usuario."; exit 1; }
}

echo "== Desbloqueo realme Note 50 (CVE-2022-38694) =="
echo "Carpeta: $SCRIPT_DIR"
[ "$DRY_RUN" -eq 1 ] && echo "(modo --dry-run: no se ejecuta nada)"

# --- 0) Herramientas e insumos versionados ---
for f in spd_dump gen_spl-unlock chsize fdl1-dl.bin fdl2-dl.bin fdl2-cboot.bin \
         spl-unlock.bin misc-wipe.bin; do
    [ -x "$f" ] || [ -f "$f" ] || { echo "ERROR: falta $f (debe venir con el clone)"; exit 1; }
done

SPD=(./spd_dump --wait 300 exec_addr 0x65015f08 fdl fdl1-dl.bin 0x65000800
     fdl fdl2-dl.bin 0x9efffe00 exec)

# --- 1) SPL desbloqueado (u-boot-spl-16k-sign.bin) ---
if [ ! -f u-boot-spl-16k-sign.bin ]; then
    if [ ! -f splloader.bin ] || [ ! -f uboot.bin ]; then
        echo "ERROR: faltan los dumps del equipo: splloader.bin y/o uboot.bin."
        echo "Son lecturas del teléfono (no vienen en git). Genéralos primero con:"
        echo "  ./spd_dump --wait 300 exec_addr 0x65015f08 fdl fdl1-dl.bin 0x65000800 \\"
        echo "             fdl fdl2-dl.bin 0x9efffe00 exec r splloader r uboot reset"
        echo "y vuelve a correr este script."
        exit 1
    fi
    echo "Generando el SPL desbloqueado (gen_spl-unlock + chsize)..."
    run ./gen_spl-unlock splloader.bin
    run ./chsize uboot.bin
    # Igual que el .bat: el splloader parcheado pasa a llamarse u-boot-spl-16k-sign.bin
    # y el uboot original se respalda como uboot_bak.bin (si ya existe, NO se pisa:
    # el que trae el repo es el respaldo verificado).
    run mv splloader.bin u-boot-spl-16k-sign.bin
    if [ -f uboot_bak.bin ]; then
        echo "uboot_bak.bin ya existe: se conserva (el uboot.bin actual NO se sobreescribe)."
    else
        run mv uboot.bin uboot_bak.bin
    fi
    run "${SPD[@]}" e splloader e splloader_bak reset
else
    echo "u-boot-spl-16k-sign.bin ya existe: verificando carga del SPL..."
    run "${SPD[@]}" e splloader e splloader_bak reset
fi

# --- 2) Escribir el uboot desbloqueado vía fdl2-cboot ---
confirm "Se va a ESCRIBIR el uboot desbloqueado en el equipo. ¿Teléfono en modo download?"
run "${SPD[@]}" w uboot fdl2-cboot.bin reset
echo "Esperando 10 s a que el equipo reinicie en modo download..."
[ "$DRY_RUN" -eq 0 ] && sleep 10

# --- 3) Ejecutar el unlock (spl-unlock.bin) ---
run ./spd_dump exec_addr 0x65015f08 fdl spl-unlock.bin 0x65000800

# --- 4) Verificar: leer miscdata (64 ceros = bloqueado; texto+hashes = desbloqueado) ---
run "${SPD[@]}" verbose 2 read_part miscdata 8192 64 m.bin reset
echo "Revisa m.bin: 64 ceros = sigue bloqueado; 32 caracteres + 16 hash + 16 hash = desbloqueado."
echo "Si quedó bloqueado, el unlock puede necesitar correrse dos veces (nota del .bat)."

# --- 5) Restaurar SPL/uboot/misc originales ---
confirm "Se van a RESTAURAR splloader/uboot/misc originales. ¿Continuar?"
run "${SPD[@]}" r boot w splloader u-boot-spl-16k-sign.bin w uboot uboot_bak.bin w misc misc-wipe.bin reset

echo "DONE. Reinicia a fastboot y verifica con:"
echo "  fastboot getvar unlocked   # debe decir: yes (estado orange)"
