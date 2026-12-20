# 03 — Moto G15 (lamu, XT2521-3) — Desbloqueo con Tanuki/Penumbra + GSI

> **RESUMEN PARA IA / AGENTE — leer antes de ejecutar**
> - Equipo: Motorola Moto G15, `lamu`, MediaTek MT6768/Helio G85, vendor **Android 15 (API 35)**.
> - Bootloader: **BLOQUEADO** (`green/locked`). `get_unlock_data` NO existe en este equipo.
>   La única vía probada es **Tanuki/Penumbra BROM** (guía 03 completa). NO usar fastboot unlock directo.
> - Combinación que funciona y que ninguna otra: **`antumbra` Penumbra v2.0.0 + `DA_BR.bin` de Tanuki**.
>   Con otro DA: anti-rollback (137→137-2-11) o SLA bloquean la carga.
> - Orden obligatorio: **respaldo 67 GB → fase 1 BROM (lecturas+parches+preloader) → fase 2 (unlock+kaeru) → GSI**.
> - Entrada a fastbootd SOLO por **`adb reboot fastboot`** desde Android. Con kaeru,
>   `fastboot reboot fastboot` manda a Recovery “No Command”.
> - Este procedimiento NO aplica al realme Note 50 (ver guía 02): equipos y métodos distintos.

Equipo: MediaTek MT6768/Helio G85, vendor **Android 15 (API 35)**, bootloader bloqueado
(`green/locked`, `unlock_ability=16777216`, `oem_unlock_allowed=1`). Motorola **no** emite
código para este modelo (`fastboot oem get_unlock_data` = *unknown command*), por eso se usa exploit BROM.

## 3.1 Qué es Tanuki / Penumbra y qué escribe (leído del script oficial)

- Herramienta comunidad (R0rt1z2 + Shomy): usa exploit **BROM Penumbra/Kamakiri** para MT6768.
- El script oficial `tanuki.sh` (v2.0.0, julio 2026):
  1. Con el teléfono **apagado**, lee y respalda: `preloader`, `preloader_backup`, `oem_mfd`, `proinfo`, `frp`.
  2. Parchea 1 byte: `oem_mfd` (offset 4096), `proinfo` (offset 552), último byte de `frp`.
  3. Escribe los tres parches + `preloader_raw` en ambos slots de preloader + bandera `misc` (`bootonce-bootloader`).
  4. Reinicia a fastboot (Vol+), `fastboot flashing unlock` (**borra datos**), flashea **kaeru** en `lk_a`/`lk_b`.
  5. Verifica con `fastboot oem kaeru-version`.
- **No toca** `nvram`/`nvdata`/`persist`. El byte de `frp` elimina el bloqueo FRP tras reset.
- Kaeru trae `fastboot oem bldr_spoof on/off` (fingir bloqueado para Play Integrity),
  pero con spoof activo **las GSI no bootean** — debe quedar **off** (default).
- Versiones probadas: `antumbra` v1 (incluido en Tanuki julio) **se atora tras el handshake**;
  **`antumbra` Penumbra v2.0.0 (octubre 2026, repo shomykohai/penumbra)** es la que funciona.
  En `herramientas/` van ambos + el DA parcheado `DA_BR.bin`.

## 3.2 El obstáculo real: DA, anti-rollback y SLA

Target config del chip (leído con mtkclient): **SBC=True, DAA=True, SLA=False**, HW code 0x707, Var1 0x25.

1. **DA viejo → `DA version Anti-Rollback error (0xc0020053)`**: el `DA_BR.bin` de Tanuki y el
   `DA_A15_lamu.bin` del firmware **137** son anteriores al contador anti-rollback del teléfono (build **137-2-11**).
   Solución: usar el DA del firmware **158-2** (`DA_A15_lamu_v1.bin`), que sí pasa la versión
   (stage 1 y stage 2 suben y saltan OK con mtkclient).
2. **SLA del DA2 → `No signer available for DA SLA`**: con DA stock, Penumbra v2 prueba firma dummy
   y el DA2 lo rechaza. Con **DA_BR de Tanuki** (que ya trae el parcheo Penumbra aplicado) el SLA
   resulta **aceptado** → lecturas OK. Combinación ganadora: **`antumbra` Penumbra v2.0.0 + `DA_BR.bin`**.
3. **Sesión BROM wedged**: tras cualquier crash/timeout, los siguientes handshake fallan.
   Solo se recupera **encendiendo Android normal** y reconectando apagado sin botones.
   El autosuspend USB de Linux no era la causa (probado con regla `power/control="on"`).
4. **Truco mtkclient (diagnóstico):** su `init()` crashea en `setreg_disablewatchdogtimer` y se
   cuelga en `get_meid()`. Se usa con **`--skipwdt` DESPUÉS del subcomando**
   (`mtk.py gettargetconfig --skipwdt`) y con `get_meid()` saltado en la copia local
   (`meid = None` en `mtk_preloader.py`). Con eso el *target config* cierra limpio.

## 3.3 Respaldo BROM antes de escribir (ya hecho, 253 MB)

Leídos del teléfono con Penumbra v2 + DA_BR, en `extracted/backups/`:
`preloader`, `preloader_backup`, `oem_mfd`, `proinfo`, `frp`, `nvram`, `nvdata`, `persist`,
`nvcfg`, `lk_a`, `lk_b`, `seccfg`, `protect1`, `protect2`. Los `lk_a/b` respaldados se usaron
luego para revertir kaeru si el bootloop lo exigía (verificado byte a byte idénticos).

Firmware de rescate en PC: `fastboot_lamu_g_user_15_VVTA35.51-137_...zip` (5.8 GB, espejo lolinet)
— su `preloader_raw` es **idéntico por SHA256** al que escribe Tanuki.

## 3.4 Corrida que funcionó (fase 1, sin prompts interactivos)

> Preparación (una vez): regla udev con `power/control="on"`, batería alta,
> `antumbra` v2 en `bin/`, `preloader_raw` del 158, DA_BR, script `tanuki-stage1.sh`
> con lecturas extra. Después: **una sola corrida continua** — las pausas entre
> comandos dejan la sesión DA cerrada y las lecturas siguientes fallan el handshake.

```bash
# 1) Teléfono ENCENDIDO en Android (sesión fresca)
# 2) En la PC corre la fase en espera (carpeta lista para correr, con bin/ completo):
cd herramientas/tanuki && ./tanuki-stage1.sh   # ya trae antumbra v2, DA_BR, preloader 158 y kaeru
# 3) Teléfono: apagar por completo → conectar cable APAGADO, sin botones
#    (si no enumera: Power una vez breve para despertar el puerto Preloader)
# 4) Sin desconectar: sola hace 14 lecturas BROM → parches oem_mfd/proinfo/frp
#    → preloader x2 → misc → marca STAGE1_DONE (~1 min)
```

Resultado: `STAGE1_DONE`, 253 MB respaldados, parches y preloader escritos sin error.
Efecto visible: Android muestra la etiqueta **“Factory Mode”** en status bar (cosmético del byte de proinfo).

## 3.5 Desbloqueo + kaeru (fase 2)

```bash
# teléfono en AP Fastboot (Power+Vol- desde apagado), cable USB
cd herramientas/tanuki && ./tanuki-stage2.sh
                       # fastboot flashing unlock → confirmar EN EL TELÉFONO (Vol+ Yes, Power OK)
                       # → flash lk_a/lk_b lamu-kaeru.bin → reboot-bootloader → oem kaeru-version
# (también funciona desde arriba: herramientas/tanuki-stage2.sh delega en esta misma carpeta)
```
Verificado: `unlocked: yes`, `kaeru v2.0.0-gd34d1d7-dirty`. El unlock **borró los datos**
(respaldo de 67 GB ya estaba en PC). Android arrancó al setup inicial.

## 3.6 Bootloop tras vbmeta flags=3 — causa y rescate (documentado)

- Tras flashear `vbmeta_a`/`vbmeta_system_a` flags=3 (para la GSI), Android **dejó de arrancar**
  (fue a Recovery “No Command”, y luego logo en loop): la vbmeta vacía + el estado de cifrado
  creado bajo verity-off no calzaba, y la vbmeta stock del ZIP **base 137** tampoco calza
  con la variante **137-2-11** (su hash-tree de `system` difiere) → verificación rechazada.
- **Rescate que funcionó** (sin reinstalar todo):
  1. Restaurar `vbmeta_a`/`vbmeta_system_a` stock con antumbra (verificado por prefijo).
  2. Formatear `userdata` (f2fs) + borrar `metadata` desde fastboot.
  3. Si el loop persiste, restaurar `lk_a`/`lk_b` **stock del respaldo BROM del propio equipo**
     (con eso el bootloader vuelve a ser el original, que sí entra a fastbootd).
  4. Con Android ya arrancando, flashear vbmeta flags=3 **otra vez** (ahora con datos limpios)
     → Android arrancó al setup (estado `orange`).
- Lección: **no flashees vbmeta flags=3 antes de tener Android arrancando limpio**,
  y tras restaurar vbmeta stock, limpia datos/metadata antes de juzgar el boot.
- Salir del Recovery “No Command” sin botones: `adb reboot bootloader` desde la PC
  (adbd de recovery responde) o Power+Vol- hasta el menú y *Reboot to bootloader*.

## 3.7 Flash de la GSI (entrada a fastbootd que sí funciona)

Con kaeru, `fastboot reboot fastboot` manda a Recovery. La vía documentada para el G15 es:

```bash
# 1) Completar el setup rápido en Android y activar Depuración USB en Opciones de desarrollador
#    (Número de versión x7), autorizar la PC si pide
# 2) Desde Android:
adb reboot fastboot     # → fastbootd (is-userspace: yes) — NO "fastboot reboot fastboot"
fastboot delete-logical-partition product_a
fastboot delete-logical-partition system_ext_a
fastboot erase system
fastboot flash system Infinity-X-4.3-GSI_treble_arm64-ab-VANILLA-Official-20261205.img  # 0xA84C5000
TMPDIR=... fastboot format:f2fs userdata
fastboot erase metadata
fastboot reboot bootloader && fastboot reboot
```

Verificado: Android 17 (SDK 37), `boot_completed=1`, brillo responde en todo el rango
(el MediaTek no necesita el fix 4095 de Unisoc), TELCEL LTE en servicio.

## 3.8 Notas de estado final (Moto G15)

- Bootloader: **desbloqueado**. Tras el rescate, el `lk` activo es el **stock restaurado**
  (no kaeru) — no volver a bloquear nunca (`fastboot flashing lock`) con GSI instalada.
- `bldr_spoof` debe quedar **off** para que la GSI bootee.
- No instalar OTA de Motorola sobre la GSI.
