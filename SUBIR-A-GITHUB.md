# Subir este repositorio a GitHub

Este repositorio ya está preparado y con commit inicial listo para subir.
No incluye imágenes grandes (GSI/firmwares): van como enlaces con SHA256 en
`herramientas/INVENTARIO.md` para no exceder límites de Git/GitHub (100 MB/archivo).

## Opción A — con GitHub CLI (`gh`, recomendado)

```bash
sudo apt install gh            # o descarga el binario de github.com/cli/cli/releases
gh auth login                  # elige HTTPS, navegador, autoriza
cd repo-desbloqueo-gsi
gh repo create desbloqueo-gsi-note50-moto-g15 --public --source=. --remote=origin --push
```

## Opción B — manual (navegador + git)

1. Entra a https://github.com/new e crea el repo **público** `desbloqueo-gsi-note50-moto-g15`
   (sin README, sin .gitignore, sin licencia — este repo ya trae todo).
2. En tu PC, dentro de esta carpeta:

```bash
git remote add origin https://github.com/<TU-USUARIO>/desbloqueo-gsi-note50-moto-g15.git
git push -u origin main
# GitHub pedirá usuario + contraseña: usa un Personal Access Token (Classic)
# Settings → Developer settings → Personal access tokens → Tokens (classic) → Generate
```

## Opción C — GitHub Desktop / web

Sube los `.md` y la carpeta `herramientas/` (16 MB) con **Add file → Upload files**.
Lo que NO sube por web (límite 25 MB en navegador): `antumbra` de 7 MB sí entra;
si algún binario rebasara, déjalo solo referenciado en `INVENTARIO.md`.

## Publicar las imágenes grandes como Release

GitHub no admite archivos >100 MB en git, pero sí en **Releases** (hasta 2 GB/archivo):

1. Releases → *Draft a new release* → tag `v1.0.0`
2. Adjunta las imágenes (Infinity `.img.xz`, firmwares) o pon los enlaces directos
   que ya están en `herramientas/INVENTARIO.md` en la descripción de la release.

## Contenido verificado antes de publicar

- [ ] Sin respal... (carpeta de respaldos personales excluida por `.gitignore`)
- [ ] `herramientas/INVENTARIO.md` con SHA256 de cada binario
- [ ] Sin datos personales: sin IMEI, sin números, sin `msgstore`, sin fotos
