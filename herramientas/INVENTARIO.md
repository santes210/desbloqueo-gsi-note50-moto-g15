# Herramientas — inventario (diciembre 2026)

Carpeta **separada del trabajo diario**: todo lo necesario para repetir los procedimientos
sin volver a buscar ni descargar lo pequeño. Las imágenes grandes (GB) quedan referenciadas
con URL + SHA256 en su propia carpeta de trabajo `~/Downloads/gsi-a17/`.

## En esta carpeta (`herramientas/`)

| Archivo | Para qué | Nota |
|---|---|---|
| `vbmeta_flags3.img` (8 KB) | Desactivar AVB (flags=3) para GSI | Generado con `avbtool.py make_vbmeta_image --padding_size 8192 --flags 3`. SHA256: `0d2daeac90d0a389427bfa6f653ae294a2ce6bab337c574ecf90b4bb7d891ee1` |
| `avbtool.py` (AOSP oficial) | Crear/verificar vbmeta | `python3 avbtool.py info_image --image ...` |
| `antumbra-penumbra-v2.0.0` (7 MB) | **El que funciona** en Moto G15 (Penumbra v2, oct-2026) | sha256 `931b4614cded71b2d9a7bdfceb1b08dd2c2021020ae68d042909f78256436ee4` |
| `antumbra-v1-tanuki-julio` (1.7 MB) | Versión que trae Tanuki (se atora en este equipo) | Referencia/histórico |
| `DA_BR.bin` (625 KB) | DA con parche SLA de Tanuki — **combinación ganadora con Penumbra v2** | sha256 `e564554d2188d8b4b74cbb6e8ad6d5602ab51915f7b0d819ae28b9f846144a93` |
| `DA_A15_lamu.bin` (621 KB) | DA stock firmware **137** | Choca con anti-rollback del equipo (137-2-11) |
| `DA_A15_lamu_v1.bin` (625 KB) | DA stock firmware **158-2** (pasa anti-rollback) | sha256 `8a859219db4e436b4513d2380ca43bac4d2b084d17a2424a082718a52e0135cf`. Con este, mtkclient sube DA1/DA2 pero el SLA lo frena |
| `lamu-kaeru.bin` (1.8 MB) | Bootloader parcheado kaeru (se flashea en `lk_a/b`) | De Tanuki v2.0.0 |
| `preloader_raw-tanuki137.bak` / `preloader_raw-158.img` (324 KB) | Preloader stock a escribir en fase 1 | Tanuki137 ≡ firmware 137 por SHA256; el 158 es el de la generación del equipo |
| `tanuki-stage1.sh` | Fase BROM continua (respaldos+parches+preloader+misc, con lecturas extra) | Copiado de `tanuki-investigacion/extracted/` — correr **dentro** de esa carpeta (usa `bin/`) |
| `tanuki-stage2.sh` | Desbloqueo + kaeru por fastboot | Correr desde `tanuki-investigacion/` (usa `extracted/bin/fastboot`) |
| `fastboot-r33.0.3` | fastboot viejo para flashear vbmeta sin fetch (Unisoc) | https://dl.google.com/android/repository/platform-tools_r33.0.3-linux.zip |
| `platform-tools/adb` + `platform-tools/fastboot` (37.0.3) | **ADB y fastboot incluidos** para no descargar nada | De `platform-tools-latest-linux.zip` (Google). Uso: `export PATH="$PWD/herramientas/platform-tools:$PATH"` |
| `52-mtk.rules` | Regla udev MediaTek ya configurada (con `power/control="on"`) | `sudo cp 52-mtk.rules /etc/udev/rules.d/ && sudo udevadm control --reload-rules && sudo udevadm trigger` |
| `tanuki/` (carpeta lista para correr) | `tanuki-stage1.sh` + `tanuki-stage2.sh` con su `bin/` completo | `cd tanuki && ./tanuki-stage1.sh` — ya trae antumbra v2, DA_BR, preloader 158, kaeru, boot-bootloader.bin y fastboot |
| `mtk_preloader-patched.py` | Copia del parche de mtkclient (salta `get_meid()` que se cuelga) | Reemplaza `mtkclient/Library/mtk_preloader.py` en tu clon de mtkclient |

## Imágenes grandes (descargas, no duplicadas aquí)

| Archivo | Tamaño / SHA256 | Origen |
|---|---|---|
| `Infinity-X-4.3-GSI_treble_arm64-ab-VANILLA-Official-20261205.img.xz` | 988 MB · `0a3f6398577128cdbe0bb0d06227daa6ab388bb1b65065e6ecb57f43b7e82648` | github.com/Doze-off/ProjectInfinity-X_gsi/releases/tag/2026-12-05 |
| `Infinity-X-...VANILLA....img` (descomprimida) | 2.63 GiB (2.823.573.504 B) | `xz -dk` del anterior |
| `crDroid-13.1-GSI_treble_arm64-ab-VANILLA-20261202.img.xz` (respaldo) | 914 MB · `3802ef2a6a56170e07afc0cd092d1492f81e5aa5e99c63c242ccfcae32267b7c` | github.com/Doze-off/crdroid_gsi_treble |
| Firmware Moto `fastboot_lamu_g_user_15_VVTA35.51-137_...zip` | 5.5 GB · `d72a75aaf6a7cad0417d4004936b488e7c9f9d87b6b31f078d33fd4d6d5be7e8` | mirrors.lolinet.com/firmware/lenomola/2025/lamul/official/RETAIL |
| Firmware Moto `..._VVTAS35.51-158-2_...zip` | 5.9 GB | mismo espejo; de ahí salen DA/preloader nuevos |
| Tanuki ZIP oficial (`tanuki-lamu-v2.0.0.zip`) | 13 MB · `e1349f76a17341b24d47a04d275fccb5e0d19bb9b298bc4b2c69704c6ef07ea3` | cdn.r0rt1z2.com/blog/tanuki-lamu-v2.0.0.zip |
| Penumbra v2.0.0 | — | github.com/shomykohai/penumbra/releases/tag/v2.0.0 |

## mtkclient (uso diagnóstico, parcheado)

- Clonado en `~/Downloads/gsi-a17/mtkclient-src` (venv en `~/Downloads/gsi-a17/mtkvenv`).
- **Parche aplicado** en `mtkclient/Library/mtk_preloader.py`: `get_meid()` saltado
  (se cuelga en el Preloader del lamu) + uso de `--skipwdt` **después** del subcomando.
- Sirvió para *target config* (SBC/DAA/SLA, Var1) y para demostrar que el DA stock
  choca con anti-rollback y SLA. Para el desbloqueo final se usó Penumbra, no mtkclient.

## Regla udev (MediaTek)

```
# /etc/udev/rules.d/52-mtk.rules
SUBSYSTEM=="usb", ATTR{idVendor}=="0e8d", MODE="0666", TAG+="uaccess", ATTR{power/control}="on"
sudo udevadm control --reload-rules && sudo udevadm trigger
```

## Desbloqueo realme Note 50 (CVE-2022-38694 — Unisoc UMS9230, TomKing062)

Carpeta `herramientas/realme-cve/` con las herramientas que se usaron para desbloquear el
bootloader del realme Note 50 RMX3834/RE5C9F y por qué quedó reportado como `orange`.

| Archivo | Para qué |
|---|---|
| `spd_dump` (linux) | Enviar payloads al BootROM del Unisoc en modo download (teléfono apagado, Power + Vol− al conectar USB) | sha256 `c7460757bf2442f93c9b5d8f0d4d939d3b98f72c0719566e9e631b87af108cab` |
| `chsize` (linux) | Ajustar el tamaño de `uboot.bin` para parchear el SPL | sha256 `c9c26dc5c1e22192e5c54545ceb524877be7a6a6c74839424d07bdff52bc527f` |
| `gen_spl-unlock` (linux) | Generar `spl-unlock.bin` con el bypass de firma del BootROM (exploit CVE-2022-38694) | sha256 `ae094616391466af39ae0fc7ca0f43cf12d2c54f0c5878ffa132865bd40318fd` |
| `spl-unlock.bin` | Binario de desbloqueo que se carga vía `spd_dump` | sha256 `dca01cb14047ead34fcea55cbf40cfb818beed2ebc6aa6afbabd5a9c5117758b` |
| `ums9230_Realme_Note_50_RMX3834.zip` (payload oficial) | sha256 `046fe231cbec7350e8ebd4813e4bdb8b339b2ceefee13a35954a743250597db3` | `github.com/TomKing062/CVE-2022-38694_unlock_bootloader/releases` |
| `u-boot-spl-16k-sign.bin`, `uboot_bak.bin`, `fdl1-dl.bin`, `fdl1-sign.bin`, `fdl2-dl.bin`, `fdl2-cboot.bin` | Bloques cargados al BootROM/FDL para entrar al modo download y escribir el SPL desbloqueado. |
| `Channel9.dll`, `Channel.ini`, `misc-wipe.bin`, `custom_exec_no_verify_65015f08.bin`, `pgpt.bin`, `boot.bin`, `m.bin` | Soporte de canal/partición del flujo Unisoc. |
| `unlock_autopatch_9230.bat` | Script de referencia (Windows) que orquesta: buscar puerto → cargar FDL → `gen_spl-unlock` → `spd_dump` → escribir `uboot` → reiniciar → verificar unlock (lectura de `miscdata`). |

**Cómo quedó desbloqueado el realme (resumen):**
1. Los comandos estándar fallaron: `fastboot flashing unlock` → `unknown cmd`, `fastboot oem unlock` → `unlock bootloader fail`. Sin borrado de datos.
2. La vía que funcionó fue el exploit público **CVE-2022-38694** de Unisoc (TomKing062), específico para UMS9230 con el asset `ums9230_Realme_Note_50_RMX3834.zip`.
3. Flujo: teléfono apagado → conectar USB manteniendo **Power + Vol− 7–10 s** (modo download Unisoc, dispositivo `1782:4d00`) → cargar payload con `spd_dump` que evita la firma del BootROM → reiniciar a fastboot → `flashing unlock` → **borrado total de fábrica** y bootloader en estado `orange` (desbloqueado).
4. Riesgo: interrumpiendo puede quedar brick duro; sin el firmware SPD/UBOOT de rescate no se recupera fácilmente. Batería al 100 % y no desconectar durante el proceso.
5. Ese desbloqueo es el motivo por el que el realme Note 50 puede usar DSU/GSI sin pasar por Tanuki (la guía 03 solo aplica al Moto G15 MediaTek).
