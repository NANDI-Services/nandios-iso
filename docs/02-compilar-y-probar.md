# 2 · Compilar y probar

## En GitHub Actions (normal)

`.github/workflows/build-iso.yml`:

1. Libera ~30 GB en el runner (SDKs que no se usan): una ISO con Plasma
   necesita ~15 GB de espacio temporal.
2. Hace checkout de este repo y de `nandios-repo` (catálogo y clave pública).
3. Corre `scripts/build-iso.sh` en un contenedor `archlinux:latest`
   **privilegiado**, porque `mkarchiso` necesita root y montajes.
4. **Publica en Cloudflare R2** (`scripts/publish-iso.sh`), deja solo las
   **2 más recientes** con fecha y actualiza el **link fijo**
   `nandios-latest-x86_64.iso` (copia dentro de R2 de la más nueva).
5. Además guarda una copia como artifact por 3 días, para depurar.

Costo: Actions no cobra minutos en repos públicos y R2 no cobra descargas
(egress), así que miles de descargas desde LinkedIn no cuestan nada. Lo único
que se paga es almacenamiento por encima de 10 GB: 2 ISO con fecha + el link
fijo (~3,6 GB cada una) más el repo de paquetes son ~13 GB, unos USD 0,05 por
mes. `KEEP` está en `.github/workflows/build-iso.yml`.

## Descargar

| URL | Qué es |
|---|---|
| `https://repo.rettercorp.com/iso/nandios-latest-x86_64.iso` | **Link fijo**: siempre la ISO más nueva. Es el que va en la web y en publicaciones |
| `https://repo.rettercorp.com/iso/nandios-latest-x86_64.iso.sha256` | Su checksum |
| `https://repo.rettercorp.com/iso/latest.txt` | Nombre de la ISO más nueva |
| `https://repo.rettercorp.com/iso/nandios-AAAA.MM.DD-x86_64.iso` | La ISO |
| `https://repo.rettercorp.com/iso/SHA256SUMS` | Checksums de todas las ISO publicadas |

```bash
ISO=$(curl -fsSL https://repo.rettercorp.com/iso/latest.txt)
curl -fLO "https://repo.rettercorp.com/iso/$ISO"
curl -fsSL https://repo.rettercorp.com/iso/SHA256SUMS | sha256sum -c --ignore-missing
```

### Historial

- Cada ISO lleva la fecha de compilación en el nombre. Las más nuevas son las
  últimas en orden alfabético.
- Se conservan las `KEEP` (2) más nuevas con fecha (el link fijo no cuenta); al publicar una nueva se borra la
  más vieja con su `.sha256`.
- Compilar dos veces el mismo día **reemplaza** la ISO de ese día.
- Para conservar una ISO para siempre (por ejemplo, una versión "estable"),
  bajarla y guardarla aparte. Por ejemplo, en el NAS.

## Localmente (Arch o contenedor)

```bash
git clone https://github.com/NANDI-Services/nandios-iso && cd nandios-iso
git clone https://github.com/NANDI-Services/nandios-repo
sudo WORKSPACE=$PWD bash scripts/build-iso.sh     # en Arch
# o con Docker/Podman en cualquier Linux:
docker run --rm --privileged -v "$PWD":/workspace -e WORKSPACE=/workspace \
  -w /workspace archlinux:latest bash scripts/build-iso.sh
```

## Probar en una máquina virtual

Requisitos mínimos de la VM: 4 GB de RAM (mejor 8), 2 CPU, video con
aceleración 3D si está disponible. Probar las dos variantes: UEFI y BIOS.

```bash
# QEMU, UEFI
qemu-system-x86_64 -enable-kvm -m 8G -smp 4 -cpu host \
  -bios /usr/share/edk2/x64/OVMF.4m.fd \
  -device virtio-vga-gl -display gtk,gl=on \
  -cdrom nandios-*.iso
```

### Checklist de la sesión live

- [ ] Arranca en UEFI y en BIOS, y el menú dice "NandiOS Live"
- [ ] Llega solo al escritorio Plasma, sin pedir contraseña
- [ ] Teclado latinoamericano (ñ, tildes), idioma español, hora de Argentina
- [ ] Red cableada y Wi-Fi desde el ícono de red
- [ ] Sonido (y micrófono en hardware real)
- [ ] `pacman -Sl nandios` lista el repo; `sudo pacman -Sy` sin errores de firma
- [ ] `cat /etc/os-release` dice NandiOS con `ID_LIKE=arch`
- [ ] UniGetUI abre y muestra Pacman y Flatpak
- [ ] **Ctrl+Shift+Esc** abre Mission Center
- [ ] **Win+Shift+S** abre la captura de región de Spectacle
- [ ] Bloq Num encendido
- [ ] `swapon --show` muestra `/dev/zram0`
- [ ] WhatsApp (WebApp) abre en ventana propia. Sin Chrome en la ISO abre en el
      navegador disponible; con Chrome (Flatpak) instalado, en ventana de app
- [ ] Compartir pantalla en Meet (necesita navegador)
- [ ] Splash `nandi-os` al arrancar (barra de progreso) y al apagar
- [ ] Fondo de NandiOS en el escritorio y en la pantalla de bloqueo
- [ ] "Instalar NandiOS" en el escritorio abre Calamares sin pedir contraseña

### Checklist de la instalación (Calamares)

- [ ] Borrar disco con btrfs (UEFI y BIOS); y una vez junto a Windows
- [ ] Destildar una app por defecto (por ejemplo, RustDesk) → no queda instalada
- [ ] Tildar una app opcional (por ejemplo, Kdenlive) → queda instalada
- [ ] Chrome (Flatpak): con internet, instalado; sin internet, se instala en
      el primer arranque con red
- [ ] El sistema instalado arranca con el splash, sin autologin, sin usuario `live`
- [ ] `snapper list` muestra la config `root`; `sudo pacman -Syu` crea instantáneas
- [ ] `pacman -Q calamares` no está instalado

## Antes de publicar (desde Beta 1)

El workflow no publica una ISO que no pasa estas comprobaciones:

1. `calamares` encuentra todas sus librerías dentro de la ISO.
2. `scripts/smoke-test.sh`: la ISO arranca en QEMU, en BIOS y en UEFI, hasta el
   escritorio en vivo (el servicio `nandios-smoke` avisa por el puerto serie).
   No reemplaza la prueba de instalación en una PC real.

Además se publica `nandios-AAAA.MM.DD-X.Y.Z-x86_64.pkglist.txt` (paquetes y
versiones, para la oferta de código fuente), `SHA256SUMS` incluye el link fijo
y la versión sale de `VERSION` (SemVer, por ejemplo `1.0.0-beta.1`: va en el
nombre del archivo después de la fecha y queda en `/etc/nandios-iso`). Cuando
se saca una versión nueva de NandiOS (ver `docs/35-versiones.md` de
`nandios-repo`), se sube `VERSION` acá y eso arma la ISO.

**Firma:** si existe el secret `ISO_SIGNING_KEY` (clave privada en formato
armored) se publican `SHA256SUMS.asc` y el `.sha256.asc` del link fijo.
