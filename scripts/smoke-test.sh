#!/usr/bin/env bash
# Boots the ISO in QEMU (BIOS and UEFI) and waits for the live desktop to say
# NANDIOS-LIVE-OK on the serial port. Usage: smoke-test.sh file.iso
set -euo pipefail
iso="${1:?usage: smoke-test.sh file.iso}"
accel=(-machine q35)
[[ -w /dev/kvm ]] && accel+=(-enable-kvm -cpu host)

boot() {  # name, extra qemu arguments
  local name=$1 log="smoke-$1.log" pid i
  shift
  echo "==> boot test: $name"
  : > "$log"
  qemu-system-x86_64 "${accel[@]}" -m 4096 -smp 4 -cdrom "$iso" -boot d \
    -display none -vga virtio -serial "file:$log" -monitor none -no-reboot "$@" &
  pid=$!
  for i in $(seq 180); do
    if grep -q NANDIOS-LIVE-OK "$log"; then kill "$pid"; wait "$pid" || true; echo "  OK after $((i * 5)) s"; return 0; fi
    kill -0 "$pid" 2>/dev/null || break
    sleep 5
  done
  kill "$pid" 2>/dev/null || true
  echo "  the $name boot did not reach the desktop"; tail -c 2000 "$log"; return 1
}

boot bios
cp /usr/share/OVMF/OVMF_VARS_4M.fd /tmp/vars.fd
boot uefi -drive if=pflash,format=raw,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd \
          -drive if=pflash,format=raw,file=/tmp/vars.fd
