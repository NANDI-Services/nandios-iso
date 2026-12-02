#!/usr/bin/env python3
"""Print the pacman packages the live ISO takes from the NandiOS catalog.

Included: every 'preinstalado' package, plus 'seleccionable' apps whose
modo is 'por_defecto'. Flatpak apps are skipped (they need internet and are
installed by the installer / first boot, not baked into the ISO).

usage: catalog-packages.py path/to/nandios-apps.yaml
"""
import sys

import yaml


def main(path: str) -> None:
    with open(path, encoding="utf-8") as fh:
        catalog = yaml.safe_load(fh)

    names: list[str] = []
    for group in catalog.get("preinstalado", []):
        for pkg in group.get("paquetes", []):
            if pkg.get("origen") != "flatpak":
                names.append(pkg["nombre"])
    for group in catalog.get("seleccionable", []):
        for app in group.get("apps", []):
            if app.get("modo") == "por_defecto" and app.get("origen") != "flatpak":
                names.append(app["paquete"])

    seen: set[str] = set()
    for name in names:
        if name not in seen:
            seen.add(name)
            print(name)


if __name__ == "__main__":
    main(sys.argv[1])
