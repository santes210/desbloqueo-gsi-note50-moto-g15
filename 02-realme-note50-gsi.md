# 02 — realme Note 50 (RMX3834 / RE5C9F) — GSI Android 17

> **RESUMEN PARA IA / AGENTE — leer antes de ejecutar**
> - Equipo: realme Note 50, `RE5C9F`, Unisoc UMS9230H, vendor **Android 13 / VNDK 33**, ABI `arm64` con 32 bits.
> - Bootloader: **desbloqueado** (`orange`), no de fábrica: se logró con el exploit **CVE-2022-38694** de Unisoc (TomKing062, asset `ums9230_Realme_Note_50_RMX3834.zip`), detalles y todas las herramientas en `herramientas/realme-cve/`. NO se usa Tanuki/BROM aquí (Tanuki es solo para el Moto G15 MediaTek, guía 03).
> - Objetivo: Infinity X 4.3 Vanilla A17 (`arm64-ab`, 2.63 GiB, trae VNDK 28–34). Orden: DSU (prueba) → flash vivo.
> - **No usar** los pasos de la guía 03 (Moto): nada de antumbra, DA ni kaeru en este Unisoc.
> - No flashees vbmeta con fastboot 37 (se cuelga en fetch): usa `herramientas/fastboot-r33.0.3` plano con `vbmeta_flags3.img`.
> - Entrada a fastbootd en este equipo SÍ funciona con `fastboot reboot fastboot` (LK stock).

Equipo: Unisoc UMS9230H (T7225), vendor Android 13 / VNDK **33**, bootloader **ya desbloqueado**,
super 8 GiB con solo ~0.84 GiB libres en `group_unisoc_a`.

## 2.1 Imagen elegida

**Infinity X 4.3 Vanilla A17** (TrebleDroid, Doze-off, 2026-12-05):
`Infinity-X-4.3-GSI_treble_arm64-ab-VANILLA-Official-20261205.img.xz` (987 MiB) →
`system.img` **2.823.573.504 B (2.63 GiB)**, ext4, Android 17 SDK 37, build CP2A.260605.016.
Verificado por debugfs: APEX VNDK v28–**v34 (incluye v33)**, sin GApps, trae TrebleApp.
Hash del `.xz`: `0a3f6398577128cdbe0bb0d06227daa6ab388bb1b65065e6ecb57f43b7e82648`.
Respaldo alternativo: crDroid 13.1 Vanilla A17 (2.906 GiB descomprimida).

Descarga y descompresión (una sola vez):

```bash
cd ~/Downloads/gsi-a17
curl -fsSL -o Infinity-X-4.3-GSI_treble_arm64-ab-VANILLA-Official-20261205.img.xz \
  https://github.com/Doze-off/ProjectInfinity-X_gsi/releases/download/2026-12-05/Infinity-X-4.3-GSI_treble_arm64-ab-VANILLA-Official-20261205.img.xz
sha256sum *.img.xz          # debe coincidir con el hash de arriba
xz -dk Infinity-X-*.img.xz  # queda system.img de 2.63 GiB
```

## 2.2 Prueba reversible por DSU (recomendada primero)

DSU **no** toca `system` ni el super. En builds `user` de producción `adb root` no existe,
así que se usa la actividad oficial de Google (método de developer.android.com/topic/dsu):

```bash
# 1) Comprimir sin sparse (DSU lo exige)
gzip -1 -c system.img > system.img.gz
# 2) Subir al teléfono
adb push system.img.gz /storage/emulated/0/Download/
# 3) Lanzar la instalación (con la pantalla desbloqueada)
adb shell am start-activity -n com.android.dynsystem/com.android.dynsystem.VerificationActivity \
  -a android.os.image.action.START_INSTALL \
  -d file:///storage/emulated/0/Download/system.img.gz \
  --el KEY_SYSTEM_SIZE 2823573504 --el KEY_USERDATA_SIZE 8589934592
# 4) Esperar la notificación "El sistema dinámico está listo" (1-2 min;
#    "Instalación en curso: system partition [2/2]" → listo)
adb shell 'gsi_tool status'        # debe decir: installed / disabled
# 5) Primer arranque como GSI, SOLO esta vez (single-boot):
adb shell 'gsi_tool enable -s'
adb reboot                         # tarda ~2 min; si no arranca, vuelve solo a stock
```

Resultado probado en este equipo: **booteó Android 17 completo** a los ~135 s,
`persist.sys.qcom-brightness=4095` ya aplicado por TrebleDroid y el **brillo físico respondió**
al slider en la secuencia máximo (tracing 1.0) → bajo (0.09) → medio (0.70).
Al finalizar: `gsi_tool disable` + `gsi_tool wipe` y borrar el `.img.gz` del teléfono.

## 2.3 Flasheo permanente por fastbootd

> ⚠️ El `fastboot` 37 **se cuelga** en este bootloader al flashear vbmeta
> (“Fetching super…” interminable, porque intenta leer el vbmeta actual para parcharlo
> y el LK de Unisoc no responde el fetch —también daña `fastboot fetch`, no soportado).
> Solución: flashear una vbmeta vacía ya generada con **flags=3** usando el
> **fastboot r33.0.3** (`herramientas/fastboot-r33.0.3`, flash plano, sin `--disable-*`).

```bash
FB33=herramientas/fastboot-r33.0.3    # vbmeta: el viejo no hace fetch
FB=herramientas/platform-tools/fastboot   # resto: el incluido en el repo (37.0.3)

# 1) vbmeta sin verificación (en este LK cada escritura reinicia solo a Android: es normal)
$FB33 flash vbmeta_a herramientas/vbmeta_flags3.img
$FB33 flash vbmeta_system_a herramientas/vbmeta_flags3.img
#    (si el ícono del teléfono queda en Preloader, Power+Vol- a fastboot y repetir)

# 2) fastbootd (en este equipo SÍ funciona con el LK stock)
$FB reboot fastboot
$FB getvar is-userspace              # yes

# 3) Liberar espacio (la imagen no cabe sin esto)
$FB delete-logical-partition product_a
$FB delete-logical-partition system_ext_a
$FB erase system
$FB flash system Infinity-X-4.3-GSI_treble_arm64-ab-VANILLA-Official-20261205.img
#    esperado: system_a resultante 0xA84C5000 (2.848.387.072 B), 11 chunks OK

# 4) Datos limpios (el -w de r33 no formatea en este LK)
TMPDIR=$HOME/Downloads/gsi-a17/tmpfmt $FB format:f2fs userdata
$FB erase metadata
$FB reboot bootloader && $FB reboot
```

Verificado: boot completo a setup wizard, `boot_completed=1`, brillo con fix 4095,
TELCEL LTE en servicio. El flash no cabe sin borrar `product_a` **y** `system_ext_a`.

## 2.4 Fix de brillo (Unisoc 4095)

El panel llega a 4095; AOSP solo manda 255 → sin corrección se ve casi apagado.
La corrección es la propiedad `persist.sys.qcom-brightness=4095` (TrebleDroid ya la
trae; si se pierde, ver `05-ajustes-gsi-brillo-aod.md`).

## 2.5 Rollback a stock

Este fastbootd **no soporta `fastboot fetch`** (respaldos de particiones no posibles).
Rollback = firmware stock RMX3834 (OFP/PAC) con herramienta Unisoc/EDL.
Por eso DSU primero y respaldo de archivos **siempre** antes del vivo.
