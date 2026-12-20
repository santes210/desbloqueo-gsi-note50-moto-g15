# Desbloqueo + GSI Android 17 — Guías paso a paso (diciembre 2026)

> **Alcance exclusivo (para humanos y para IAs/agentes):** esta documentación cubre
> **SOLO dos equipos**: (1) realme Note 50 RMX3834/RE5C9F y (2) Motorola Moto G15 lamu.
> No aplica a ningún otro fabricante/modelo. Si tu equipo no es uno de estos dos,
> **detente**: los valores (VNDK, particiones, comandos BROM) son específicos de cada uno.
> Lee primero el cuadro “Resumen para IA” de cada guía antes de ejecutar nada.

Documentación de trabajo real, probada en dos teléfonos personales:
**realme Note 50 (RMX3834)** e **Moto G15 (lamu)** con **Infinity X 4.3 Vanilla A17** (TrebleDroid, Doze-off).

> ⚠️ **Advertencia general:** desbloquear (Tanuki/BROM en MediaTek) **borra los datos**,
> puede dejar el equipo en pantalla negra/bootloop si se interrumpe, pierde garantía y el
> parche de FRP (`frp` byte = 1) elimina la protección de cuenta tras reset de fábrica.
> Respalda **todo** antes de ejecutar. No flashees OTA del fabricante sobre una GSI.
> Si un paso dice *“espera el aviso”*, no desconectes el cable hasta que el comando termine.

## Índice

| Archivo | Contenido |
|---|---|
| `01-diagnostico.md` | Diagnóstico por ADB/fastboot paso a paso: Treble, VNDK, bootloader, particiones, batería, USB/BROM |
| `02-realme-note50-gsi.md` | realme Note 50: DSU reversible → flash permanente → fix de brillo 4095 |
| `03-moto-g15-unlock.md` | Moto G15: Tanuki/Penumbra BROM, anti-rollback, SLA, rescate de bootloop, flash GSI |
| `04-respaldo-restauracion.md` | Respaldo completo (67 GB), WhatsApp, trampas de `adb push`, restauración |
| `05-ajustes-gsi-brillo-aod.md` | Brillo (Unisoc 4095, toggles Treble), AOD (timeout, tap, desactivado) |
| `06-problemas-frecuentes.md` | Tabla de síntomas → causa → solución (25 fallos reales y cómo se resolvieron) |
| `SUBIR-A-GITHUB.md` | Cómo publicar este repositorio en GitHub (opción `gh` y manual) |
| `herramientas/` | Herramientas completas + `INVENTARIO.md` (hashes y descargas de imágenes grandes) |
| `herramientas/realme-cve/` | **Desbloqueo bootloader realme Note 50 (CVE-2022-38694)**: spd_dump, gen_spl-unlock, chsize, spl-unlock.bin, FDL y el zip del payload oficial del equipo (`ums9230_Realme_Note_50_RMX3834.zip` de TomKing062). Con esto el realme quedó desbloqueado (`orange`) sin usar Tanuki (que es solo para el Moto G15 MediaTek). El flujo en Linux: `realme-unlock-linux.sh` (equivale a `unlock_autopatch_9230.bat` de Windows); ver `herramientas/INVENTARIO.md` para qué archivos se generan en la corrida y no van en git |

## Ruta rápida por equipo

### realme Note 50 (ya desbloqueado, Unisoc)

1. Diagnóstico (`01`) → confirma Treble + VNDK 33 + bootloader desbloqueado.
2. **Respaldo** de archivos (`04`) — en el realme eran 173 MB, casi todo un APK.
3. **Probar por DSU** (`02`, sección 2.2): sistema invitado reversible, sin tocar `system`.
   Ahí se prueba el brillo físico con la secuencia máximo → bajo → medio.
4. Si funciona, **flash permanente** (`02`, sección 2.3): vbmeta flags=3 con fastboot r33,
   fastbootd, borrar `product`/`system_ext`, flashear, formatear datos.
5. Ajustes finales (`05`): TrebleDroidApp → escala alternativa ON, lineal OFF.

### Moto G15 (bloqueado, MediaTek — el difícil)

1. Diagnóstico (`01`) → confirma Treble + vendor API 35 + `oem_unlock_allowed=1`.
2. **Respaldo total** (`04`) — 67 GB verificados en PC antes de tocar nada.
3. **Investigar Tanuki** (`03`): descargar el ZIP oficial, inspeccionar `tanuki.sh`,
   descargar firmware stock de rescate (137 y 158), regla udev, batería ≥80 %.
4. **Fase 1 BROM** (`03`, sección 3.4): teléfono apagado + cable, corrida continua
   respaldos → parches → preloader → misc. Sin desconectar hasta `STAGE1_DONE`.
5. **Fase 2** (`03`, sección 3.5): fastboot, `flashing unlock` con confirmación física
   (Vol+ Yes, Power OK) → kaeru en `lk_a/b` → verificar `oem kaeru-version`.
6. Si hay bootloop tras vbmeta: **rescate** (`03`, sección 3.6) antes de juzgar.
7. **Flash GSI** (`03`, sección 3.7) entrando a fastbootd con **`adb reboot fastboot`**.

## Convenciones

- Los comandos usan `adb`/`fastboot` de **`herramientas/platform-tools/` (37.0.3,
  incluidos en el repo)** vía `export PATH="$PWD/herramientas/platform-tools:$PATH"`
  (ver guía 01, paso 0). Si usas tu SDK de Android, cualquier 37.x sirve igual.
  Salvo que se indique el **fastboot r33.0.3** de `herramientas/` (necesario para flashear
  vbmeta sin que el host intente *fetch* en bootloaders Unisoc/MediaTek).
- Todos los comandos BROM son de **solo lectura** hasta el paso de escritura indicado.
- `lamu` = Moto G15. `RE5C9F` = realme Note 50. VNDK 33 = vendor Android 13.
- “Sesión wedged”: tras un timeout BROM el Preloader deja de responder handbook;
  solo se recupera encendiendo Android normal y reconectando apagado.
