# 04 — Respaldo y restauración

## 4.1 Respaldo completo (probado: 67 GB en ~33 min)

```bash
BASE=moto-g15-backup-20261218; DEST=$BASE/shared-storage
for d in DCIM Pictures Movies Music Documents Download Recordings; do
  adb pull "/storage/self/primary/$d" "$DEST/$d"
done
adb pull /storage/self/primary/Android/media "$DEST/Android/media"   # WhatsApp + apps
for p in com.whatsapp com.zhiliaoapp.musically com.instagram.android com.facebook.katana; do
  adb pull "/storage/self/primary/Android/data/$p" "$DEST/Android/data/$p"
done
```

Contenido del Moto respaldado: DCIM 45 GB (3.884 archivos), Movies 14 GB, Pictures
2.2 GB, Android/media 5.5 GB, Download 481 MB, Android/data 239 MB.
El respaldo del realme se hizo igual (173 MB, casi todo un APK de WhatsApp).

**Limitación honesta:** sin root no se copian los datos internos privados de apps
(bases internas de TikTok/Instagram, sesiones). Instagram/Facebook casi no guardan
nada local: su información vive en la nube con tu cuenta. Messenger ni estaba instalado.

## 4.2 WhatsApp: qué se rescata y cómo

Localizados en el respaldo (verificados existentes):

```
Android/media/com.whatsapp/WhatsApp/Databases/msgstore.db.crypt14          84 MB (hoy)
Android/media/com.whatsapp/WhatsApp/Databases/msgstore-2026-12-18.1.db.crypt14  84 MB
Android/media/com.whatsapp/WhatsApp/Databases/msgstore-2026-12-14.1.db.crypt14  81 MB
... + incrementales, Backups/ (ajustes, stickers), Media/ (videos 2.8 GB, imágenes, docs, notas de voz)
```

- La restauración local funciona al registrar el **mismo número en el mismo teléfono**,
  sin la clave de 64 dígitos (esa es para respaldos cifrados de Google Drive).
- **Trampa crítica:** si **desinstalas** WhatsApp, Android borra
  `Android/media/com.whatsapp` — las `.db` desaparecen del teléfono. No desinstalar tras copiar.
- Si WhatsApp ya instalado crea una copia nueva vacía (55 KB), detenerlo
  (`am force-stop com.whatsapp`), copiar la buena encima y recién abrirlo.

## 4.3 Trampa del `adb push` anidado (documentada con realce)

`adb push src/Android/media dst/Android/media/` crea **`dst/Android/media/media/...`**
(no reemplaza en su lugar). En la restauración pasó exactamente eso y WhatsApp leía
su copia vacía. Corrección usada:

```bash
adb shell 'am force-stop com.whatsapp'
adb push respaldos/Android/media/com.whatsapp /storage/self/primary/Android/media/   # una carpeta por vez
```

Y verificar con `ls -lh .../Databases/msgstore.db.crypt14` = **84 MB** antes de abrir WhatsApp.
También: copiar con `cp -a` dentro del teléfono para fusionar carpetas que ya existen
(`mv` no fusiona y falla con *Directory not empty*).

## 4.4 Restauración paso a paso (Moto con GSI)

1. Con copia ya en el teléfono y WhatsApp **detenido**, abre WhatsApp y registra tu número.
2. Elige **Restaurar** cuando ofrezca la copia local (debe detectar el msgstore de 84 MB).
3. Sin tocar nada hasta que termine (varios minutos, batería conectada).
4. Si pide clave/contraseña de 64 dígitos: parar, no inventar; ruta es Google Drive
   con la misma cuenta (verificación con contraseña de Google por FAQ oficial).
5. Sin clave y sin Drive: los chats cifrados no se pueden abrir por nadie (diseño de
   cifrado); la **media sí queda** visible en galería/archivos.
6. Tras restaurar: crear respaldo nuevo y **guardar la clave de 64 dígitos**
   (WhatsApp → Ajustes → Chats → Copia de seguridad → Respaldo cifrado extremo a extremo).

## 4.5 Fondos de pantalla

El archivo original vive en `/data/system/users/0/wallpaper` y **niega acceso sin root**;
el respaldo fiel es la captura de la vista previa del sistema
(Ajustes → Fondo de pantalla y estilo → Pantalla principal, sin íconos),
recortada por coordenadas. Quedaron: `wallpaper-home-clean.png` (inicio),
`wallpaper-lock-clean.png` (bloqueo), copiadas luego a `Pictures/Wallpapers/`.

## 4.6 Pieza que falta en Linux sin root

No hay forma limpia de respaldar el `keystore` de WhatsApp ni bases internas sin root/DFU;
por eso la copia de Google Drive (si la tenías activa) es la red de seguridad real
para los chats si la restauración local pidiera clave.
