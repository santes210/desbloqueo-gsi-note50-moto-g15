# 02 — realme Note 50 (RMX3834 / RE5C9F) — GSI Android 17

Equipo: Unisoc UMS9230H (T7225), vendor Android 13 / VNDK **33**, bootloader **ya desbloqueado**,
super 8 GiB con solo ~0.84 GiB libres en `group_unisoc_a`.

## 2.1 Imagen elegida

**Infinity X 4.3 Vanilla A17** (TrebleDroid, Doze-off, 2026-12-05):
`Infinity-X-4.3-GSI_treble_arm64-ab-VANILLA-Official-20261205.img.xz` (987 MiB) →
`system.img` **2.823.573.504 B (2.63 GiB)**, ext4, Android 17 SDK 37, build CP2A.260605.016.
Verificado por debugfs: APEX VNDK v28–**v34 (incluye v33)**, sin GApps, trae TrebleApp.
Hash del `.xz`: `0a3f6398577128cdbe0bb0d06227daa6ab388bb1b65065e6ecb57f43b7e82648`.
Respaldo alternativo: crDroid 13.1 Vanilla A17 (2.906 GiB descomprimida).

## 2.2 Prueba reversible por DSU (recomendada primero)

DSU **no** toca `system` ni el super. Requiere *decisión del usuario desbloqueado*;
en builds `user` de producción `adb root` no existe, así que se usa la actividad oficial:

```bash
gzip -1 -c system.img > system.img.gz            # DSU pide .gz sin sparse
adb push system.img.gz /storage/emulated/0/Download/
adb shell am start-activity -n com.android.dynsystem/com.android.dynsystem.VerificationActivity \
  -a android.os.image.action.START_INSTALL \
  -d file:///storage/emulated/0/Download/system.img.gz \
  --el KEY_SYSTEM_SIZE 2823573504 --el KEY_USERDATA_SIZE 8589934592
# esperar notificación "El sistema dinámico está listo"
adb shell 'gsi_tool enable -s'   # single-boot: al reiniciar vuelve solo a stock
adb reboot
```

Resultado probado: **booteó Android 17 completo** (2.5 min aprox. a Android),
`persist.sys.qcom-brightness=4095` ya aplicado por TrebleDroid y el **brillo físico respondió**
al slider (confirmado por el usuario). Se regresó a stock con `gsi_tool disable` + `wipe`.

## 2.3 Flasheo permanente por fastbootd

> ⚠️ El `fastboot` 37 **se cuelga** en este bootloader al flashear vbmeta
> (“Fetching super…” interminable, porque intenta leer el vbmeta actual para parcharlo
> y el LK de Unisoc no responde el fetch). Solución: flashear una vbmeta vacía ya
> generada con **flags=3** (verificación+verity off) usando el **fastboot r33.0.3**
> (`herramientas/fastboot-r33.0.3`, flash plano, sin `--disable-*`).

```bash
FB33=herramientas/fastboot-r33.0.3    # vbmeta: el viejo no hace fetch
FB=~/android-sdk-local/platform-tools/fastboot   # resto: SDK 37

# vbmeta (flags=3, generado con avbtool — ver herramientas/)
$FB33 flash vbmeta_a herramientas/vbmeta_flags3.img
$FB33 flash vbmeta_system_a herramientas/vbmeta_flags3.img
# en este LK cada escritura de vbmeta reinicia solo a Android: es normal

$FB reboot fastboot                     # entra a fastbootd (is-userspace: yes)
$FB delete-logical-partition product_a
$FB delete-logical-partition system_ext_a   # la imagen no cabe sin esto (quedan 3.49 GiB libres)
$FB erase system
$FB flash system Infinity-X-4.3-GSI_treble_arm64-ab-VANILLA-Official-20261205.img
# esperado: system_a resultante 0xA84C5000 (2.848.387.072 B), 11 chunks OK
TMPDIR=$HOME/Downloads/gsi-a17/tmpfmt $FB format:f2fs userdata   # -w de r33 no formatea en este LK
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
