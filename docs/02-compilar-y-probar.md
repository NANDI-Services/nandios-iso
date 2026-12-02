# 2 · Compilar y probar

## En GitHub Actions (normal)

`.github/workflows/build-iso.yml`:

1. Libera ~30 GB en el runner (SDKs que no se usan): una ISO con Plasma
   necesita ~15 GB de espacio temporal.
2. Hace checkout de este repo y de `nandios-repo` (catálogo y clave pública).
3. Corre `scripts/build-iso.sh` en un contenedor `archlinux:latest`
   **privilegiado**, porque `mkarchiso` necesita root y montajes.
4. Sube la ISO y `SHA256SUMS` como artifact (14 días).

Costo: cero. El repo es público y Actions no cobra minutos en repos públicos.

Bajar la última ISO a la PC:

```bash
gh run download -R Rettercorp/nandios-iso -n nandios-iso -D F:/NandiOS/iso
```

## Localmente (Arch o contenedor)

```bash
git clone https://github.com/Rettercorp/nandios-iso && cd nandios-iso
git clone https://github.com/Rettercorp/nandios-repo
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
