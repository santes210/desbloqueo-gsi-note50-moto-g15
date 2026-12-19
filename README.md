# Desbloqueo + GSI Android 17 — Guías (diciembre 2026)

Documentación de trabajo real, probada en dos teléfonos personales:
**realme Note 50 (RMX3834)** e **Moto G15 (lamu)** con **Infinity X 4.3 Vanilla A17** (TrebleDroid, Doze-off).

> ⚠️ **Advertencia general:** desbloquear (Tanuki/BROM en MediaTek) **borra los datos**,
> puede dejar el equipo en pantalla negra/bootloop si se interrumpe, pierde garantía y el
> parche de FRP (`frp` byte = 1) elimina la protección de cuenta tras reset de fábrica.
> Respalda **todo** antes de ejecutar. No flashees OTA del fabricante sobre una GSI.

## Índice

| Archivo | Contenido |
|---|---|
| `01-diagnostico.md` | Diagnóstico por ADB/fastboot: Treble, VNDK, bootloader, particiones, batería |
| `02-realme-note50-gsi.md` | realme Note 50: DSU, flash permanente, fix de brillo 4095 |
| `03-moto-g15-unlock.md` | Moto G15: Tanuki/Penumbra BROM, anti-rollback, SLA, rescate de bootloop, flash GSI |
| `04-respaldo-restauracion.md` | Respaldo completo (67 GB), WhatsApp, trampas de `adb push` |
| `05-ajustes-gsi-brillo-aod.md` | Brillo (Unisoc 4095, toggles Treble), AOD (timeout, tap, desactivado) |
| `06-problemas-frecuentes.md` | Tabla de síntomas → causa → solución (todo lo que falló y cómo se resolvió) |
| `herramientas/` | Herramientas completas + `INVENTARIO.md` (hashes y descargas de imágenes grandes) |

## Flujo recomendado (cualquier equipo)

1. **Diagnóstico** (`01-diagnostico.md`): Treble, VNDK/vendor API, bootloader, slots, super, batería.
2. **Respaldo total** (`04-respaldo-restauracion.md`) — fotos, videos, WhatsApp `msgstore`, APKs.
3. **Probar por DSU** si el bootloader ya está desbloqueado: reversible, sin tocar `system`.
4. **Desbloquear** (solo Moto G15: `03-moto-g15-unlock.md`).
5. **Flashear GSI**: vbmeta flags=3 → fastbootd → borrar `product`/`system_ext` → `flash system` → formatear datos.
6. **Ajustes GSI** (`05-ajustes-gsi-brillo-aod.md`): brillo, AOD, WiFi/APN, TrebleDroidApp.

## Convenciones

- Los comandos usan `adb`/`fastboot` de `~/android-sdk-local/platform-tools` (37.0.3)
  salvo que se indique el **fastboot r33.0.3** de `herramientas/` (necesario para flashear
  vbmeta sin que el host intente *fetch* en bootloaders Unisoc/MediaTek).
- Todos los comandos BROM son de **solo lectura** hasta el paso de escritura indicado.
- `lamu` = Moto G15. `RE5C9F` = realme Note 50. VNDK 33 = vendor Android 13.
