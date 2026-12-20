# 06 — Problemas frecuentes (diagnóstico encontrado → solución)

| # | Síntoma | Causa | Solución que funcionó |
|---|---|---|---|
| 1 | `fastboot` no existe en PATH | No estaba en el PATH (antes solo en el SDK local / carpeta MVT) | Usar el incluido en el repo: `export PATH="$PWD/herramientas/platform-tools:$PATH"` (guía 01, paso 0) |
| 2 | `fastboot fetch` / vbmeta con `--disable-*` se cuelga en “Fetching super” | El fastboot 37 intenta leer el vbmeta actual y el LK Unisoc/MediaTek no responde el fetch | vbmeta vacía **flags=3** + **fastboot r33.0.3** en flash plano (sin `--disable-*`) |
| 3 | `fastboot reboot fastboot` manda a **Recovery “No Command”** (kaeru/Moto G15) | El `reboot fastboot` de kaeru no entra a fastbootd | Desde Android: **`adb reboot fastboot`** (vía documentada para G15) |
| 4 | DSU instalada pero el invitado no bootea en equipo bloqueado; `sys.boot.reason = reboot,dm-verity_device_corrupted` | El bootloader bloqueado rechaza GSI sin firma del fabricante | Desbloquear primero (Moto: Tanuki; realme ya venía desbloqueado) |
| 5 | Antumbra se atora tras “Handshake completed” (timeout, sin leer) | v1 (Tanuki julio) no trae parche para este preloader; DA viejo choca anti-rollback | **Penumbra v2.0.0** + DA del firmware **158-2**; y para SLA: **DA_BR de Tanuki** |
| 6 | `DA version Anti-Rollback error (0xc0020053)` | DA del firmware 137 < contador anti-rollback del teléfono (137-2-11) | DA del firmware **más nuevo** (158-2, `DA_A15_lamu_v1.bin`) |
| 7 | `No signer available for DA SLA` (DA2 cargado, SLA rechazado) | El oficial del 158 pide SLA que stock no pasa; dummy rechazado | DA_BR (ya parcheado por Penumbra en RAM) → **DA SLA signature accepted** |
| 8 | mtkclient crashea en `setreg_disablewatchdogtimer` | Su `init()` intenta escribir el watchdog en este Preloader | Flag **`--skipwdt` DESPUÉS del subcomando** (`mtk.py gettargetconfig --skipwdt`) |
| 9 | mtkclient se cuelga tras *target config* | `get_meid()` nunca responde en este Preloader | Parche local: saltar `get_meid()` (`meid = None`) en `mtk_preloader.py` |
| 10 | Sesión BROM “wedged”: todo handshake/timeout tras un crash | El Preloader queda trabado tras sesión fallida | **Encender Android normal** y reconectar apagado sin botones (sesión fresca) |
| 11 | `adb root` = *cannot run as root in production builds* | Builds `user` de producción | DSU por actividad oficial (`VerificationActivity`), no por `gsi_tool install` directo |
| 12 | GSI no cabe en super (`out of space`) | Solo 0.84 GiB libres en el grupo realme / 3.3 GiB en Moto | Borrar `product_a` **y** `system_ext_a` lógicas antes de `flash system` |
| 13 | `-w` borra pero no formatea userdata (`raw not supported`); `cache` no borra | El LK de Unisoc no formatea; r33 además trae `make_f2fs` sin permiso de ejecución | `format:f2fs userdata` con **fastboot SDK37** + `TMPDIR` en disco real (no tmpfs) |
| 14 | Android en **logo loop** tras cambiar vbmeta | vbmeta stock del ZIP base no calza con la variante (137-2-11); `/data` creado con verity-off | Restaurar vbmeta del propio equipo o flags=3 **después** de formatear datos+metadata; si persiste, restaurar `lk` stock del respaldo BROM |
| 15 | GSI tampoco cabe / system_a desaparece tras `erase` | erase de la lógica | `create-logical-partition system_a 0` y flashear |
| 16 | `adb push` crea `Android/media/media/...` duplicado (11 GB) | El destino existe: push anida la carpeta fuente | Push por carpeta paquete a la vez; verificar `msgstore.db.crypt14` = 84 MB en ruta correcta |
| 17 | Desinstalar WhatsApp borra sus `.db` del teléfono | Android borra archivos externos al desinstalar | **No desinstalar** tras copiar; detenerla (`force-stop`) para fusionar carpetas |
| 18 | WhatsApp crea copia nueva vacía de 55 KB y pisa la restaurada | App ya instalada monitorea la carpeta | `am force-stop` antes/durante la fusión; borrar la copia vacía antes de copiar la buena |
| 19 | Brillo no sube (Unisoc) | `persist.sys.qcom-brightness=-1` (default 255 sobre panel 4095) | `setprop ... 4095` + toggles Treble (escala alt. ON, lineal OFF) y reiniciar |
| 20 | La barrita del brillo rebota al soltarla | Toggles Treble App en OFF mientras las props están en ON (UI pelea con el backlight real) | Apagar/encender *Force alternate backlight scale* en TrebleDroidApp + lineal OFF |
| 21 | AOD no respeta timeout / tap / levantar | Infinity/Lineage ignora timeouts AOSP; GSI Unisoc sin tap-detector ni feature `ambient_display` | Desactivar AOD (`ambient_enabled=0`) o dejar Siempre sin límite |
| 22 | Timeout AOD “no funciona” con USB conectado | Con ADB el equipo no entra en Doze (queda ACTIVE) | Probar **desconectado**; de todos modos en esta ROM el timeout se ignora |
| 23 | `gsi_tool install --help` = *must be root to install a GSI* | En builds user hace falta la actividad DSU, no gsi_tool directo | Intent `android.os.image.action.START_INSTALL` (ver 02-realme) |
| 24 | Batería 5 %: el teléfono desaparece del USB al reiniciar | Descarga + reinicios BROM repetidos | Cargar ≥50 % (ideal 80 %+); no forzar BROM con batería baja |
| 25 | `partition 'vbmeta_a' not found` en antumbra (intermitente) y lecturas encadenadas que fallan tras minutos de inactividad | La sesión DA se cierra si hay pausa entre comandos | Corrida **continua sin pausas** (estilo Tanuki) o relanzar la cadena; reintentar la lectura suelta suele funcionar |
| 26 | `get_unlock_data` / `device-id` = *unknown command* (Moto G15) | Motorola eliminó esa vía en este equipo | Vía BROM Tanuki/Penumbra (ver 03) |
| 27 | `oem_unlock_allowed=1` pero sin interruptor OEM en Opciones de desarrollador | La propiedad sola no basta: hace falta el interruptor o una vía BROM/permitida por el fabricante | Verificar en pantalla que el interruptor exista; si no existe, usar la vía documentada del equipo (Moto G15: Tanuki BROM) o dejar en stock |

## Reglas de oro

1. **Sesión fresca siempre:** tras un timeout BROM, Android normal → apagar → reconectar.
2. **Solo lectura primero** cuando hay un DA/herramienta nueva: lee `preloader` antes de escribir.
3. **Cada escritura BROM incluye respaldos previos** en el mismo run (Tanuki lo hace por diseño).
4. **No mezclar métodos:** o DSU (reversible) o flash vivo (irreversible en el slot).
5. **vbmeta flags=3 solo con Android arrancando limpio**; después, entrada a fastbootd por `adb reboot fastboot`.
