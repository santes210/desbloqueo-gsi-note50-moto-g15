# 01 — Diagnóstico por ADB / fastboot (paso a paso)

**Objetivo:** saber si el equipo acepta una GSI (Treble + VNDK + espacio) y en qué estado
está el bootloader **antes de cambiar nada**. Todo lo de este archivo es solo lectura.

## Paso 0 — Preparar la PC

El repositorio ya trae `adb` y `fastboot`, no hay que descargarlos:

```bash
cd <carpeta-del-repo>
export PATH="$PWD/herramientas/platform-tools:$PATH"   # adb + fastboot 37.0.3 incluidos
which adb fastboot; adb version; fastboot --version   # deben apuntar a herramientas/platform-tools
```

Si prefieres tu propio SDK, sirve igual cualquiera de las dos rutas. El `fastboot r33.0.3`
de `herramientas/` se reserva **solo** para flashear vbmeta (ver guía 02).

## Paso 1 — Conectar y autorizar

1. En el teléfono: **Ajustes → Acerca del teléfono → toca “Número de versión” 7 veces**
   → *“¡Ya eres desarrollador!”* (pide el PIN de pantalla).
2. **Ajustes → Sistema → Opciones para desarrolladores → Depuración USB: ON**.
3. Conecta el cable USB. Si sale **“¿Permitir depuración USB?”**, marca *Permitir* y OK.
4. Verifica en la PC:

```bash
adb devices -l
# debe salir: <serial> device   (si dice "unauthorized", autorizar en el teléfono;
# si no sale nada, revisar cable/puerto y que el teléfono esté encendido)
adb shell dumpsys battery | grep -E 'level|status'   # batería: mínimo 50% para BROM; ideal 80%+
```

## Paso 2 — Identidad y versión

```bash
adb shell 'getprop ro.product.model; getprop ro.product.device; getprop ro.build.version.release; getprop ro.build.version.sdk; getprop ro.build.display.id'
```
Esperado (ejemplos reales): `RMX3834 / RE5C9F / 15` o `moto g15 / lamu / 15`.

## Paso 3 — Treble y VNDK (la puerta a las GSI)

```bash
adb shell 'getprop ro.treble.enabled; getprop ro.vndk.version; getprop ro.vendor.build.version.sdk; getprop ro.product.first_api_level'
adb shell 'getprop ro.product.cpu.abi; getprop ro.product.cpu.abilist; getprop ro.boot.dynamic_partitions; getprop ro.build.ab_update; getprop ro.boot.slot_suffix'
```

| Dato | realme Note 50 | Moto G15 |
|---|---|---|
| `ro.treble.enabled` | `true` | `true` |
| Vendor / VNDK | Android 13 / **33** | Android 15 / **35** |
| `first_api_level` | 33 | 35 |
| ABI | `arm64-v8a` (con 32 bits) | `arm64-v8a` (solo 64) |
| Particiones | dinámicas + Virtual A/B, slot `_a` | dinámicas + Virtual A/B, slot `_a` |

La GSI debe ser **arm64-ab** (dynamic + A/B) e incluir APEX VNDK **≥ el del vendor**
(realme necesita v33; Moto G15 trae v34 — Infinity A17 trae v28–v34).

## Paso 4 — Bootloader

```bash
adb shell 'getprop ro.boot.verifiedbootstate; getprop ro.boot.vbmeta.device_state; getprop ro.boot.flash.locked; getprop sys.oem_unlock_allowed'
# unlocked de verdad se ve como:  verifiedbootstate=orange + device_state=unlocked + flash.locked=0
# bloqueado: green + locked (aunque oem_unlock_allowed=1 → intentable, no desbloqueado)
```

## Paso 5 — Particiones lógicas en fastbootd (solo lectura)

```bash
adb reboot bootloader
fastboot getvar unlocked; fastboot getvar current-slot; fastboot getvar is-userspace  # debe decir no (LK)
fastboot reboot fastboot                # OJO: con kaeru en el Moto G15 esto manda a Recovery;
                                         # en ese equipo usa "adb reboot fastboot" desde Android
fastboot getvar is-userspace            # debe decir yes (fastbootd)
fastboot getvar partition-size:system_a
fastboot getvar partition-size:product_a
fastboot getvar partition-size:system_ext_a
fastboot getvar partition-size:vendor_a
fastboot getvar partition-size:super
fastboot reboot bootloader && fastboot reboot   # volver a Android
```

Regla de espacio: la imagen GSI (~2.6–2.9 GiB) debe caber en el grupo tras borrar
`product` **y** `system_ext` lógicas. En el realme solo quedaban 0.84 GiB libres;
en el Moto G15 había ~3.3 GiB.

## Paso 6 — Brillo / luces (diagnóstico rápido)

```bash
adb shell 'getprop persist.sys.qcom-brightness; getprop persist.sys.phh.backlight.scale; getprop persist.sys.phh.linear_brightness; getprop debug.tracing.screen_brightness; settings get system screen_brightness'
adb shell 'service check android.hardware.light.ILights/default'
```
Ver `05-ajustes-gsi-brillo-aod.md`.

## Paso 7 — USB/BROM en MediaTek (solo Moto, antes de Tanuki)

1. Regla udev en `/etc/udev/rules.d/52-mtk.rules` (con `power/control="on"`):
   ```
   SUBSYSTEM=="usb", ATTR{idVendor}=="0e8d", MODE="0666", TAG+="uaccess", ATTR{power/control}="on"
   sudo udevadm control --reload-rules && sudo udevadm trigger
   ```
2. `lsusb`: `0e8d:2000` = Preloader, `0e8d:0003` = BootROM real, `22b8:*` = Android/fastboot.
3. **Sesión fresca:** tras cualquier crash/timeout BROM, el Preloader queda *wedged*
   (todo handshake falla). Solo se recupera **encendiendo Android normal** y
   reconectando apagado sin botones. No reintentar sobre la sesión trabada.
4. Conexión para BROM: apagar por completo → conectar cable apagado **sin botones**
   (Preloader) o con **Vol+ sostenido** si se busca BootROM. Sin tocar nada durante la corrida.
