#!/usr/bin/env bash
# Builds the NandiOS live ISO with mkarchiso.
#
# Runs as root inside a privileged archlinux container (see
# .github/workflows/build-iso.yml). Expects:
#   $WORKSPACE/profile        this repo's archiso profile
#   $WORKSPACE/nandios-repo   checkout of NANDI-Services/nandios-repo (catalog + key)
# Output: $WORKSPACE/out/nandios-<date>-x86_64.iso + SHA256SUMS
set -euo pipefail
set -E
# a failure shows up as an annotation on the Actions run
trap 'echo "::error::failed: $BASH_COMMAND"' ERR

WORKSPACE="${WORKSPACE:-$(pwd)}"
PROFILE_SRC="$WORKSPACE/profile"
REPO="$WORKSPACE/nandios-repo"
PROFILE=/tmp/nandios-profile
WORK=/tmp/nandios-work
OUT="$WORKSPACE/out"
FPR="B62712DF251946895F7A5617504E424481698866"

log() { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }

log "Installing archiso"
pacman -Syu --noconfirm --needed archiso python python-yaml >/dev/null
pacman -Q archiso

log "Trusting the [nandios] signing key"
pacman-key --init >/dev/null 2>&1
pacman-key --populate archlinux >/dev/null 2>&1
pacman-key --add "$REPO/keys/nandios.asc" >/dev/null
pacman-key --lsign-key "$FPR" >/dev/null

log "Assembling the profile"
rm -rf "$PROFILE" "$WORK"
cp -a "$PROFILE_SRC" "$PROFILE"

# Symlinks are declared in symlinks.list (Git on Windows can't keep them).
while IFS= read -r line; do
  [[ -z "${line// }" || "$line" == \#* ]] && continue
  path="${line%% -> *}"; target="${line#* -> }"
  mkdir -p "$PROFILE/$(dirname "$path")"
  ln -sfn "$target" "$PROFILE/$path"
done < "$PROFILE/symlinks.list"
rm "$PROFILE/symlinks.list"
echo "  $(find "$PROFILE/airootfs" -type l | wc -l) symlinks"

# Packages from the NandiOS catalog (single source of truth).
python3 "$WORKSPACE/scripts/catalog-packages.py" "$REPO/catalog/nandios-apps.yaml" \
  | tee /tmp/catalog-packages.txt >> "$PROFILE/packages.x86_64"
echo "  $(wc -l < /tmp/catalog-packages.txt) packages from the catalog:"
tr '\n' ' ' < /tmp/catalog-packages.txt; echo
# Drop duplicates, keep order.
awk '!/^[[:space:]]*(#|$)/ && !seen[$0]++' "$PROFILE/packages.x86_64" > /tmp/pkgs \
  && mv /tmp/pkgs "$PROFILE/packages.x86_64"
echo "  $(wc -l < "$PROFILE/packages.x86_64") packages in total"

# What people and support see: which ISO a PC was installed from.
printf 'NAME=%s\nDATE=%s\n' "$(cat "$WORKSPACE/VERSION")" "$(date +%Y.%m.%d)" > "$PROFILE/airootfs/etc/nandios-iso"

log "Building the ISO"
mkdir -p "$OUT"
mkarchiso -v -w "$WORK" -o "$OUT" "$PROFILE"

log "The installer starts (libraries of packages built by us)"
ROOT="$WORK/x86_64/airootfs"
missing=$(chroot "$ROOT" ldd /usr/bin/calamares | grep 'not found' || true)
if [[ -n $missing ]]; then
  echo "::error::calamares has missing libraries (bump its pkgrel in nandios-repo): $(echo $missing)"; exit 1
fi

# KPMCore 26.12 broke the installer's fstab (no /home): the fixed calamares
# calls untranslatedNameForType. See docs/15-instalador.md in nandios-repo.
if ! grep -q untranslatedNameForType "$ROOT"/usr/lib/libcalamares.so*; then
  echo "::error::calamares without nandios-fs-names.patch: installed systems would not mount /home"; exit 1
fi

log "Checksums"
cd "$OUT"
for iso in ./*.iso; do cp "$WORK/iso/arch/pkglist.x86_64.txt" "${iso%.iso}.pkglist.txt"; done
sha256sum ./*.iso | tee SHA256SUMS
ls -lh
