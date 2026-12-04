# Cómo sumarte a NandiOS

La guía para colaborar (formas de ayudar, cómo pensamos NandiOS, cómo proponer
un cambio) está en el repo principal:
**[nandios-repo/CONTRIBUTING.md](https://github.com/NANDI-Services/nandios-repo/blob/main/CONTRIBUTING.md)**.

Los problemas e ideas se reportan en
[nandios-repo/issues](https://github.com/NANDI-Services/nandios-repo/issues/new/choose),
también si son de la ISO o del arranque.

## Lo propio de este repo

- `profile/` es el perfil de archiso: `packages.x86_64` (qué trae la ISO),
  `airootfs/` (archivos de la sesión en vivo), `profiledef.sh`, GRUB y
  syslinux. Ver [docs/01-perfil.md](docs/01-perfil.md).
- La lista de apps del catálogo **no** se edita acá: se agrega sola desde
  `nandios-repo/catalog/nandios-apps.yaml` al compilar.
- Probá cualquier cambio compilando la ISO (localmente o en tu fork con
  *Actions → Build ISO*) e instalándola en una máquina virtual:
  [docs/02-compilar-y-probar.md](docs/02-compilar-y-probar.md). En un fork
  no se publica nada en R2: la ISO queda como artifact de la corrida
  (3 días).
