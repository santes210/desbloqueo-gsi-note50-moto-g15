# 05 — Ajustes de la GSI: brillo y Always On Display (paso a paso)

## 5.1 Brillo que no sube (Unisoc realme Note 50, probado)

**Síntoma:** el slider llega al 100 % pero el panel se ve casi apagado.
**Causa:** el panel Unisoc llega a **4095** niveles; AOSP por defecto solo manda **255**.
La propiedad de corrección es `persist.sys.qcom-brightness=4095` (TrebleDroid la trae,
pero puede perderse a **-1** tras reinicios/cambios de Treble App).

**Corrección (la que funciona):**

```bash
adb shell setprop persist.sys.qcom-brightness 4095
adb shell setprop persist.sys.phh.backlight.scale 1   # escala alternativa 4095
# apagar "linear" si la barrita rebota (abajo)
adb reboot
```

En la práctica se estabilizó con TrebleDroidApp → Misc Settings:
- **Force alternate backlight scale**: ON (rango completo, el panel sí responde)
- **Use linear brightness scale**: OFF (aunque su nombre suena bien, con lineal la
  barrita **rebota al soltarla** porque la UI calcula con la curva 0–255 y pelea con el backlight real)

**Cómo reconocer cada estado por ADB:**

```bash
adb shell 'getprop persist.sys.qcom-brightness; getprop persist.sys.phh.backlight.scale; getprop persist.sys.phh.linear_brightness; getprop debug.tracing.screen_brightness'
# sano: 4095 / 1 / 0, y tracing sigue al slider (0.09 → 0.70 → 1.0)
# roto: -1 (sin corrección) o thumb del slider subiendo solo al soltar
```

**Brillo lineal vs perceptual (duda frecuente):** con lineal, el slider manda exactamente
el % marcado sobre 4095; como la percepción del ojo es logarítmica, un 50 % lineal se
*ve* más brillante (~75 % perceptual). Por eso al activar lineal “se sube solo”.
Con lineal OFF el slider se ve normal y el panel sigue completo gracias a la escala alternativa.

**Barrita que rebota (el último detalle):** si al soltar la barrita vuelve a subir,
apaga y vuelve a encender **Force alternate backlight scale** en TrebleDroidApp
y deja **lineal apagado**. Con eso quedó estable y sobrevive reinicios.

En **MediaTek (Moto G15)** el brillo va en escala 255 normal: no necesita nada de esto;
la prueba 1.0 → 0.09 → 0.70 respondió bien de fábrica en la GSI.

## 5.2 Always On Display: timeout que Infinity IGNORA (probado)

Ajustes verificados por ADB en el realme:

```
global: ambient_enabled=1, ambient_offwrist_timeout_min=-1, ambient_plugged_timeout_min=-1
secure: ambient_offwrist_timeout_min / plugged también existen (¡ojo con el namespace!)
secure: doze_always_on=1, doze_enabled=1
```

- Los timeouts en **minutos enteros** (1 = 1 min; no hay segundos) deben ponerse en
  **global** (y por compatibilidad también en secure). Con `-1` = sin límite.
- **Problema real probado:** aun con timeout = 1 y con `cmd deviceidle force-idle`
  (IDLE confirmado), la pantalla siguió en ON tras 70 s. La AOD de Infinity/Lineage
  **no aplica** los timeouts de AOSP.

## 5.3 AOD “Al tocar” / levantar: sensor ausente en la GSI Unisoc

- El modo *tap* necesita el sensor **tap detector** (tipo 20). En esta GSI el vendor
  Unisoc **no lo declara** (solo Pick Gesture, Tilt, Significant Motion, Anymotion Pick
  de Spreadtrum). `pm list features` tampoco declara `android.hardware.ambient_display`.
- Resultado probado: ni tocar ni levantar disparan el AOD, aunque `ambient_tap_to_wake=1`.
- Con USB conectado por ADB el teléfono además **no entra en Doze** (queda ACTIVE),
  así que las pruebas de gestos deben hacerse **desconectado**.

## 5.4 Decisión final (recomendada en esta ROM)

```bash
# AOD desactivado (ahorra batería, no se queda encendido):
adb shell 'settings put global ambient_enabled 0; settings put secure doze_always_on 0'
```
Alternativa: dejar **Siempre** (`doze_always_on=1`) sabiendo que no hay límite en Infinity.
El modo *tap* queda guardado pero sin efecto útil en este hardware/GSI.

## 5.5 WiFi / datos tras GSI (notas del autor TrebleDroid)

- Si tras conectar WiFi no hay internet: TrebleDroidApp → Misc → **Universal legacy-kernel BPF fallback**, reiniciar.
- Hotspot/DNS privado: en el APN deja solo IPv4 (sin IPv6).
- Desactivar **Private Compute Services** (nota de PixelOS/Infinity en A17).
- En el Moto G15, TELCEL LTE registró bien en servicio (voz+datos) ya en la GSI.
