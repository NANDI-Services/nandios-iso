#!/bin/sh
# remove from airootfs!
# Run by 90-nandios-live-user.hook at ISO build time, once every package (and
# the system groups made by systemd-sysusers) is installed.
set -e

# Passwordless "live" user (sudo: /etc/sudoers.d/live; installer: polkit rule).
if ! id live >/dev/null 2>&1; then
  useradd -m -u 1000 -U -G wheel,audio,video,network,lp,storage,input \
          -s /bin/bash -c 'NandiOS Live' live
  passwd -d live
fi

# "Instalar NandiOS" on the live desktop (executable: Plasma runs it without asking).
install -Dm755 /usr/share/applications/install-nandios.desktop /home/live/Desktop/install-nandios.desktop

# Hide Calamares' generic "Install System" entry; "Instalar NandiOS" replaces it.
mkdir -p /home/live/.local/share/applications
printf '[Desktop Entry]\nNoDisplay=true\n' > /home/live/.local/share/applications/calamares.desktop

chown -R live:live /home/live
