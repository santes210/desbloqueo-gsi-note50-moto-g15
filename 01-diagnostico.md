# 01 — Diagnóstico por ADB / fastboot

Hacer **antes** de cualquier cambio. Nada de esto modifica el teléfono.

## 1.1 Comandos base (teléfono encendido)

```bash
export PATH=$HOME/android-sdk-local/platform-tools:$PATH
adb devices -l
adb shell 'getprop ro.product.model; getprop ro.product.device; getprop ro.build.version.release; getprop ro.build.version.sdk; getprop ro.build.display.id'
# Treble / VNDK / vendor
adb shell 'getprop ro.treble.enabled; getprop ro.vndk.version; getprop ro.vendor.build.version.sdk; getprop ro.product.first_api_level; getprop ro.product.cpu.abi; getprop ro.boot.dynamic_partitions; getprop ro.build.ab_update; getprop ro.boot.slot_suffix'
# Bootloader
adb shell 'getprop ro.boot.verifiedbootstate; getprop ro.boot.vbmeta.device_state; getprop ro.boot.flash.locked; getprop sys.oem_unlock_allowed'
# Batería (mínimo 50% para BROM; ideal 80%+)
adb shell 'dumpsys battery | grep -E "level|status|powered"'
```

## 1.2 Lectura de claves

| Clave | realme Note 50 | Moto G15 |
|---|---|---|
| `ro.treble.enabled` | `true` | `true` |
| Vendor / VNDK | Android 13 / **33** | Android 15 / **35** |
| `ro.product.first_api_level` | 33 | 35 |
| ABI | `arm64-v8a` (con 32 bits) | `arm64-v8a` (solo 64) |
| Bootloader | desbloqueado (`orange`) | bloqueado (`green/locked`) |
| `sys.oem_unlock_allowed` | 1 | 1 |
| Super | 8 GiB | 8 GiB |

La GSI debe ser **arm64-ab** (dynamic + A/B) e incluir APEX VNDK **≥ el del vendor**
(realme necesita v33; Moto G15 trae v34 — Infinity A17 trae v28–v34).

## 1.3 Particiones lógicas (fastbootd)

```bash
adb reboot bootloader
fastboot getvar unlocked; fastboot getvar current-slot
fastboot reboot fastboot            # solo funciona con bootloader stock; con kaeru puede mandar a recovery
fastboot getvar is-userspace        # debe decir yes
fastboot getvar partition-size:system_a
fastboot getvar partition-size:product_a
fastboot getvar partition-size:system_ext_a
fastboot getvar partition-size:vendor_a
fastboot getvar partition-size:super
```

En el Moto G15 con kaeru, `fastboot reboot fastboot` **no** entra a fastbootd
(manda a Recovery “No Command”). La vía que funciona es **`adb reboot fastboot`
desde Android** (ver `03-moto-g15-unlock.md`).

## 1.4 Vigilar el USB/BROM (MediaTek)

- `lsusb`: `0e8d:2000` = Preloader, `0e8d:0003` = BootROM real, `22b8:2e80/81` = Android/fastboot Motorola.
- Regla udev necesaria en Linux (`/etc/udev/rules.d/52-mtk.rules`):
  ```
  SUBSYSTEM=="usb", ATTR{idVendor}=="0e8d", MODE="0666", TAG+="uaccess", ATTR{power/control}="on"
  ```
  (el `power/control="on"` desactiva el autosuspend que corta sesiones BROM).
- **Sesión fresca:** tras cualquier crash/timeout BROM, el Preloader queda *wedged*
  (handshake falla en todo). Solo se recupera **encendiendo Android normal** y reconectando apagado.

## 1.5 Brillo / luces (diagnóstico rápido)

```bash
adb shell 'getprop persist.sys.qcom-brightness; getprop persist.sys.phh.backlight.scale; getprop persist.sys.phh.linear_brightness; getprop debug.tracing.screen_brightness; settings get system screen_brightness'
adb shell 'service check android.hardware.light.ILights/default'
```
Ver `05-ajustes-gsi-brillo-aod.md`.
