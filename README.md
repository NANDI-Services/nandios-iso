# NandiOS · ISO

Perfil de [archiso](https://gitlab.archlinux.org/archlinux/archiso) y pipeline
que construye la **ISO live de NandiOS**: arranca directo a un escritorio KDE
Plasma con el software de fábrica de NandiOS, sin instalar nada en el disco.

> **Etapa 2 (actual): ISO live base.** Sin tema visual propio ni logos,
> todavía sin instalador. La selección de apps al instalar llega en la
> etapa 3 con **Calamares**.

```
nandios-repo (catálogo + paquetes firmados en repo.rettercorp.com)
        │
        ▼
GitHub Actions ─ contenedor archlinux privilegiado ─ mkarchiso
        │
        ▼
nandios-AAAA.MM.DD-x86_64.iso → Cloudflare R2 (repo.rettercorp.com/iso/, últimas 3)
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

1. Descargar desde `https://repo.rettercorp.com/iso/` (la última está en
   [`latest.txt`](https://repo.rettercorp.com/iso/latest.txt)). Se publican
   las 3 más recientes.
2. Verificar con [`SHA256SUMS`](https://repo.rettercorp.com/iso/SHA256SUMS).
3. Grabar en un pendrive con Ventoy, Rufus (modo DD) o
   `dd if=nandios-*.iso of=/dev/sdX bs=4M status=progress`.

Compilar: *Actions* → **Build ISO** → *Run workflow*. También se compila sola
con cada push a `main` que toque `profile/` o `scripts/`.

## Documentación

| Documento | Para qué |
|---|---|
| [Perfil y decisiones](docs/01-perfil.md) | Qué se cambió respecto de `releng` y por qué |
| [Compilar y probar](docs/02-compilar-y-probar.md) | Pipeline, compilación local, prueba en VM, checklist |
