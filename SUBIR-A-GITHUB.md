# Subir este repositorio a GitHub

El repositorio **ya existe** en GitHub: `santes210/desbloqueo-gsi-note50-moto-g15`.
No hay que crearlo de nuevo — solo sincronizar (`fetch` → `rebase` → `push`).

No incluye imágenes grandes (GSI/firmwares): van como enlaces con SHA256 en
`herramientas/INVENTARIO.md` para no exceder límites de Git/GitHub (100 MB/archivo).
El archivo más grande versionado es `platform-tools/adb` (11 MB).

## Estado verificado (diciembre 2026)

- Remote: `origin → https://github.com/santes210/desbloqueo-gsi-note50-moto-g15.git` ✅
- `git fsck` limpio, sin archivos >100 MB, sin secretos ni datos personales en el índice
  (la conversación recuperada lleva el número de teléfono redactado).
- **Antes de pushear, siempre:** `git fetch origin && git status -sb`.
  Si dice `[detrás N]`, primero `git pull --rebase origin main` (si no, el push
  se rechaza con `non-fast-forward`).

## Opción A — con GitHub CLI (`gh`, recomendado si lo tienes)

```bash
gh auth login                  # elige HTTPS, navegador, autoriza
cd repo-desbloqueo-gsi
git fetch origin && git pull --rebase origin main   # por si el remoto se movió
git push origin main
```

> Si `gh` no está instalado, usa la Opción B (no es obligatorio instalarlo).

## Opción B — manual (HTTPS + Personal Access Token)

GitHub ya no acepta la contraseña de la cuenta para push: usa un PAT.

1. GitHub → Settings → Developer settings → Personal access tokens →
   Tokens (classic) → Generate new token (classic) → permiso `repo`.
2. En tu PC, dentro de esta carpeta:

```bash
cd repo-desbloqueo-gsi
git fetch origin && git pull --rebase origin main   # sincroniza primero
git push origin main
# Usuario: santes210 | Contraseña: pega el PAT (no se muestra al escribir)
```

Alternativa SSH (si ya tienes llave en GitHub):

```bash
git remote set-url origin git@github.com:santes210/desbloqueo-gsi-note50-moto-g15.git
git push origin main
```

## Opción C — GitHub Desktop / web

Sube los `.md` y la carpeta `herramientas/` con **Add file → Upload files**.
Lo que NO sube por web (límite 25 MB en navegador): ningún archivo versionado lo
rebasa (el mayor, `adb`, es 11 MB). Los dumps generados (`boot.bin`, `m.bin`,
`pgpt.bin`, `splloader.bin`, `uboot.bin`) no deben subirse en ningún caso:
están excluidos por `.gitignore` a propósito (ver `herramientas/INVENTARIO.md`).

## Publicar las imágenes grandes como Release

GitHub no admite archivos >100 MB en git, pero sí en **Releases** (hasta 2 GB/archivo):

1. Releases → *Draft a new release* → tag `v1.0.0`
2. Adjunta las imágenes (Infinity `.img.xz`, firmwares) o pon los enlaces directos
   que ya están en `herramientas/INVENTARIO.md` en la descripción de la release.

## Contenido verificado antes de publicar

- [x] Sin respaldos personales (excluidos por `.gitignore`)
- [x] `herramientas/INVENTARIO.md` con SHA256 de cada binario
- [x] Sin datos personales: sin IMEI, sin números de teléfono, sin `msgstore`, sin fotos
- [x] Herramientas verificadas: adb/fastboot corren, `vbmeta_flags3.img` flags=3,
      scripts con sintaxis válida y permisos de ejecución en git
