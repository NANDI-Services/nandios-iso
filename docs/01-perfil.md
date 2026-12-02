# 1 · Perfil y decisiones

El perfil vive en `profile/`. Es una copia del perfil oficial `releng` de
**archiso v92** (la ISO de Arch Linux) con los cambios de esta página. Partir
de `releng` en lugar de escribir uno desde cero trae arranque BIOS + UEFI,
soporte de VMs y accesibilidad ya probados por Arch.

## Cambios respecto de `releng`

### Identidad (`profiledef.sh`, menús de arranque)

- `iso_name=nandios`, etiqueta `NANDIOS_AAAAMM`, aplicación "NandiOS Live".
- Menús de arranque (systemd-boot, syslinux, GRUB): "NandiOS Live" en lugar de
  "Arch Linux install medium". Sin tema visual todavía.
- `install_dir` queda en `arch`: lo usan los hooks de initramfs de archiso.
- squashfs con **zstd** (nivel 15) en lugar de xz: compila ~4 veces más rápido
  y arranca más rápido, a cambio de una ISO un poco más grande.

### Escritorio en lugar de consola

| `releng` | NandiOS |
|---|---|
| Arranque a consola, root con login automático en tty1 | `graphical.target` → SDDM → Plasma, con login automático del usuario `live` |
| systemd-networkd + iwd + systemd-resolved | NetworkManager (`plasma-nm`) |
| sshd habilitado | sshd instalado pero **no** habilitado |
| cloud-init | quitado |

Se conservan de `releng`: inicialización del keyring de pacman
(`pacman-init`), que también carga la clave de `[nandios]` porque
`nandios-keyring` está instalado; selección de mirror por parámetro de kernel;
lector de pantalla (`accessibility=on`); servicios para Hyper-V, VirtualBox y
VMware.

### Usuario `live`

Lo crea el hook de pacman `90-nandios-live-user.hook`, que ejecuta
`nandios-live-user.sh`, al terminar de instalar los paquetes, cuando ya
existen los grupos del sistema. Los dos archivos llevan la marca
`remove from airootfs!`, así que el hook de `releng` los borra de la ISO final.
Grupos: `wheel`, `audio`, `video`, `network`, `lp`, `storage`, `input`.
`sudo` sin contraseña, solo en la sesión live (`/etc/sudoers.d/live`).

### Regional

- `LANG=es_AR.UTF-8` (vía `glibc-locales`, sin `locale-gen`).
- Teclado latinoamericano: consola (`la-latin1`), SDDM/X11 (`latam`) y Plasma
  (`/etc/xdg/kxkbrc`).
- Zona horaria `America/Argentina/Buenos_Aires`.

### Repos

`profile/pacman.conf` (lo usa la compilación) y `airootfs/etc/pacman.conf`
(el del sistema live) agregan `[multilib]` (Steam, drivers de 32 bits) y
`[nandios]` con `SigLevel = Required`.

### Enlaces simbólicos: `symlinks.list`

Git en Windows guarda los enlaces simbólicos como archivos de texto, y eso
rompería la ISO. Por eso el perfil **no tiene enlaces**: están declarados en
`profile/symlinks.list` (`ruta -> destino`) y `scripts/build-iso.sh` los crea
antes de llamar a `mkarchiso`. Servicios habilitados, `default.target` y
zona horaria se definen ahí.

### Pantalla de arranque (Plymouth)

- `airootfs/etc/mkinitcpio.conf.d/archiso.conf`: hooks `kms` y `plymouth` justo
  después de `udev`.
- Menús de arranque: `quiet splash` en las entradas normales. Las entradas con
  lector de pantalla quedan **sin** splash, para no tapar la consola de
  accesibilidad.
- `airootfs/etc/plymouth/plymouthd.conf`: `Theme=nandi-os`. El tema viene del
  catálogo (`plymouth-theme-nandi-os`).

### Instalador (Calamares)

- `calamares` y `nandios-calamares` están en `packages.x86_64`, sección
  *Installer*: van en la ISO, pero el paso de limpieza del instalador los
  quita del sistema instalado.
- Acceso **"Instalar NandiOS"** en el escritorio live. Lo crea
  `nandios-live-user.sh`, que además oculta la entrada genérica de Calamares.
- `airootfs/etc/polkit-1/rules.d/49-nandios-live.rules`: el usuario `live`, que
  no tiene contraseña, puede abrir el instalador sin que se la pida. Solo en
  la ISO; la limpieza la borra del sistema instalado.
- Configuración, pasos y selección de apps: `nandios-calamares` en
  `nandios-repo` (`docs/15-instalador.md`).

## Paquetes

`profile/packages.x86_64` = base de `releng` (sin `cloud-init`, `iwd`,
`dhcpcd`, `systemd-resolvconf`) + Plasma y apps básicas + lo que agrega el
catálogo al compilar:

```
scripts/catalog-packages.py nandios-repo/catalog/nandios-apps.yaml
```

Toma todo lo `preinstalado` y lo `seleccionable` con `modo: por_defecto`,
salvo los Flatpak (Chrome, Stremio), que necesitan internet y se instalan
durante la instalación o en el primer arranque. El catálogo es la única
fuente de verdad: un cambio ahí cambia la próxima ISO.

## Actualizar la base de archiso

Cuando Arch publique una versión nueva de archiso, comparar `configs/releng`
de esa versión con `profile/` y traer los cambios que correspondan (sobre todo
`efiboot/`, `syslinux/`, `grub/` y `mkinitcpio.conf.d/`). `build-iso.sh`
imprime la versión de archiso usada en cada compilación.
