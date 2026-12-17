# NandiOS · ISO

Perfil de [archiso](https://gitlab.archlinux.org/archlinux/archiso) y pipeline
que construye la **ISO de NandiOS**: arranca en vivo a un escritorio KDE Plasma
con todo lo de NandiOS, para probarla sin tocar el disco, y trae el
**instalador gráfico** (Calamares) con la selección de apps.

> **¿Querés probar NandiOS?** Descargá la ISO desde
> **https://repo.rettercorp.com/iso/nandios-latest-x86_64.iso** y seguí los
> pasos de instalación (incluido **desactivar Secure Boot**) en el
> [README principal](https://github.com/NANDI-Services/nandios-repo#instalar).
> Para sumarte al proyecto:
> [CONTRIBUTING.md](https://github.com/NANDI-Services/nandios-repo/blob/main/CONTRIBUTING.md).
> Licencias: el código propio es [MIT](LICENSE); `profile/` es GPL-3.0-or-later
> (deriva de archiso). NandiOS está basado en Arch Linux y no está afiliado a ese
> proyecto.

```
nandios-repo (catálogo + paquetes firmados en repo.rettercorp.com)
        │
        ▼
GitHub Actions ─ contenedor archlinux privilegiado ─ mkarchiso
        │
        ▼
nandios-AAAA.MM.DD-X.Y.Z-x86_64.iso → Cloudflare R2 (repo.rettercorp.com/iso/: últimas 2 + nandios-latest)
```

## Qué trae la ISO

| Capa | Contenido |
|---|---|
| Base | Perfil `releng` de archiso v92: kernel, firmware, herramientas de disco y rescate, accesibilidad (lector de pantalla), soporte de VMs |
| Escritorio | KDE Plasma (Wayland) + SDDM con inicio automático, NetworkManager, PipeWire, Bluetooth, CUPS, drivers Mesa/Vulkan |
| Apps básicas | Dolphin, Konsole, Kate, Ark, Gwenview, Okular, KCalc, Partition Manager |
| Catálogo NandiOS | Todo lo `preinstalado` + lo `por_defecto` de [`catalog/nandios-apps.yaml`](https://github.com/NANDI-Services/nandios-repo/blob/main/catalog/nandios-apps.yaml), excepto Flatpak |
| Regional | Español (Argentina), teclado latinoamericano, hora de Buenos Aires |
| Repos | `core`, `extra`, `multilib` y `[nandios]` (firmado), en la ISO y en el sistema |

Sesión live: usuario `live` sin contraseña, con `sudo` sin contraseña.

## Obtener la ISO

1. Descargar el **link fijo**
   [`nandios-latest-x86_64.iso`](https://repo.rettercorp.com/iso/nandios-latest-x86_64.iso)
   (siempre la más nueva). También quedan las 2 más recientes con fecha
   (`nandios-AAAA.MM.DD-X.Y.Z-x86_64.iso`; el nombre de la última está en
   [`latest.txt`](https://repo.rettercorp.com/iso/latest.txt)).
2. Verificar con
   [`nandios-latest-x86_64.iso.sha256`](https://repo.rettercorp.com/iso/nandios-latest-x86_64.iso.sha256)
   o [`SHA256SUMS`](https://repo.rettercorp.com/iso/SHA256SUMS).
3. Grabar en un pendrive con Rufus (modo DD), balenaEtcher o
   `dd if=nandios-*.iso of=/dev/sdX bs=4M status=progress`.
4. **Secure Boot desactivado:** la ISO todavía no arranca con Secure Boot
   (no está firmada con shim).

Compilar: *Actions* → **Build ISO** → *Run workflow*. También se compila sola
con cada push a `main` que toque `profile/` o `scripts/`.

## Antes de instalar junto a Windows

NandiOS es Beta. Si la PC tiene Windows:

1. **Copiá tus archivos** a un disco externo o a la nube.
2. **Guardá la clave de BitLocker** (o "cifrado de dispositivo"), si está
   activado: Windows puede pedirla al desactivar Secure Boot.
3. **Desactivá el inicio rápido** (Panel de control → Opciones de energía →
   "Elegir el comportamiento de los botones de inicio/apagado") y **apagá
   Windows del todo**. El instalador no avisa si quedó a medio apagar, y
   achicar la partición así puede hacerte perder datos.

## Documentación

| Documento | Para qué |
|---|---|
| [Perfil y decisiones](docs/01-perfil.md) | Qué se cambió respecto de `releng` y por qué |
| [Compilar y probar](docs/02-compilar-y-probar.md) | Pipeline, compilación local, prueba en VM, checklist |
