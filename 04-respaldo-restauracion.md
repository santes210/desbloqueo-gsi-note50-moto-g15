# 04 — Respaldo y restauración (paso a paso)

## 4.1 Respaldo completo (probado: 67 GB en ~33 min)

**Paso 1 — Inventario primero (sin copiar nada):**
```bash
adb shell 'for d in DCIM Pictures Movies Download; do printf "%s: " "$d"; du -sh /storage/self/primary/$d | cut -f1; done'
adb shell 'du -sh /storage/self/primary/Android/media'    # WhatsApp y apps
```
Anota los tamaños: sirven para verificar la copia al final.

**Paso 2 — Carpeta destino y copia (carpeta por carpeta, con registro):**
```bash
BASE=moto-g15-backup-20261218; DEST=$BASE/shared-storage; LOG=$BASE/backup-pull.log
for d in DCIM Pictures Movies Music Documents Download Recordings; do
  adb pull "/storage/self/primary/$d" "$DEST/$d"
done
adb pull /storage/self/primary/Android/media "$DEST/Android/media"   # WhatsApp + apps
for p in com.whatsapp com.zhiliaoapp.musically com.instagram.android com.facebook.katana; do
  adb pull "/storage/self/primary/Android/data/$p" "$DEST/Android/data/$p"
done
touch "$BASE/BACKUP-SHARED-DONE.txt"
```

**Paso 3 — Verificar (antes de cualquier movimiento):**
```bash
du -sh "$DEST"/*          # debe calzar con el inventario (67 GB en el caso probado)
ls -lh "$DEST/Android/media/com.whatsapp/WhatsApp/Databases/msgstore.db.crypt14"  # 84 MB
```
Respaldo del realme: mismo procedimiento (eran 173 MB, casi todo un APK).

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

1. Copia completa ya en el teléfono y WhatsApp **detenido** (`am force-stop com.whatsapp`).
2. Abre WhatsApp y registra tu número (setup de la ROM puede dejarlo preinstalado).
3. Elige **Restaurar** cuando ofrezca la copia local (detecta el msgstore de 84 MB a diciembre).
4. Sin tocar nada hasta que termine (varios minutos, batería conectada).
5. Si pide clave/contraseña de 64 dígitos: parar, no inventar; ruta es Google Drive
   con la misma cuenta (verificación con contraseña de Google por FAQ oficial).
6. Sin clave y sin Drive: los chats cifrados no se pueden abrir por nadie (diseño de
   cifrado); la **media sí queda** visible en galería/archivos.
7. Tras restaurar: crear respaldo nuevo y **guardar la clave de 64 dígitos**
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
