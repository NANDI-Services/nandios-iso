#!/usr/bin/env bash
# Publishes the built ISO to Cloudflare R2 and keeps only the newest $KEEP.
#
#   https://repo.rettercorp.com/iso/nandios-AAAA.MM.DD-x86_64.iso
#   https://repo.rettercorp.com/iso/nandios-AAAA.MM.DD-x86_64.iso.sha256
#   https://repo.rettercorp.com/iso/latest.txt     name of the newest ISO
#   https://repo.rettercorp.com/iso/SHA256SUMS     checksums of every ISO kept
#   https://repo.rettercorp.com/iso/nandios-latest-x86_64.iso         fixed link
#   https://repo.rettercorp.com/iso/nandios-latest-x86_64.iso.sha256  (public posts)
#
# The fixed link is a server-side copy of the newest ISO (R2 has no redirects),
# so links in posts and on the web never break when a new ISO is built.
#
# ISO names carry the build date, so "newest" = last in name order. Rebuilding
# on the same day replaces that day's ISO instead of adding one.
#
# Environment: KEEP (default 3), ISO_SIGNING_KEY (optional), R2_BUCKET, RCLONE_CONFIG_R2_* (rclone remote "r2").
set -euo pipefail

KEEP="${KEEP:-3}"
BUCKET="${R2_BUCKET:-nandios-repo}"
DEST="r2:$BUCKET/iso"
NOCACHE=(--header-upload 'Cache-Control: no-cache, max-age=0')

# the dated ISOs only, never the fixed link. --filter rules apply in order;
# mixed --exclude/--include do not in every rclone version
DATED=(--filter '- nandios-latest-*' --filter '+ nandios-*-x86_64.iso' --filter '- *')

cd "${1:-out}"
iso=$(ls nandios-*-x86_64.iso)
sha256sum "$iso" > "$iso.sha256"

echo "==> Uploading $iso ($(du -h "$iso" | cut -f1))"
rclone copyto "$iso" "$DEST/$iso" "${NOCACHE[@]}" \
  --s3-chunk-size 64M --s3-upload-concurrency 8 --stats 30s --stats-one-line -v
rclone copyto "$iso.sha256" "$DEST/$iso.sha256" "${NOCACHE[@]}"
rclone copyto "${iso%.iso}.pkglist.txt" "$DEST/${iso%.iso}.pkglist.txt" "${NOCACHE[@]}"

echo "==> Retention: keep the newest $KEEP"
mapfile -t isos < <(rclone lsf --files-only "$DEST" "${DATED[@]}" | sort -r)
for old in "${isos[@]:$KEEP}"; do
  echo "  - $old"
  rclone deletefile "$DEST/$old"
  rclone deletefile "$DEST/$old.sha256" 2>/dev/null || true
  rclone deletefile "$DEST/${old%.iso}.pkglist.txt" 2>/dev/null || true
done

echo "==> Index"
mapfile -t kept < <(rclone lsf --files-only "$DEST" "${DATED[@]}" | sort -r)
: > SHA256SUMS
for f in "${kept[@]}"; do rclone cat "$DEST/$f.sha256" >> SHA256SUMS; done
printf '%s\n' "${kept[0]}" > latest.txt
rclone copyto latest.txt "$DEST/latest.txt" "${NOCACHE[@]}"

echo "==> Fixed link: nandios-latest-x86_64.iso = ${kept[0]}"
LATEST=nandios-latest-x86_64.iso
rclone copyto "$DEST/${kept[0]}" "$DEST/$LATEST" "${NOCACHE[@]}" -v
rclone cat "$DEST/${kept[0]}.sha256" | sed "s|  .*|  $LATEST|" > "$LATEST.sha256"
rclone copyto "$LATEST.sha256" "$DEST/$LATEST.sha256" "${NOCACHE[@]}"
# the list names the fixed link too, so "sha256sum -c" works for who used it
cat "$LATEST.sha256" >> SHA256SUMS
rclone copyto SHA256SUMS "$DEST/SHA256SUMS" "${NOCACHE[@]}"

# Signatures (only if the ISO_SIGNING_KEY secret exists; see docs/02).
if [[ -n "${ISO_SIGNING_KEY:-}" ]]; then
  export GNUPGHOME=$(mktemp -d)
  printf '%s\n' "$ISO_SIGNING_KEY" | gpg --batch --quiet --import
  for f in SHA256SUMS "$LATEST.sha256"; do
    gpg --batch --yes --armor --detach-sign -o "$f.asc" "$f"
    rclone copyto "$f.asc" "$DEST/$f.asc" "${NOCACHE[@]}"
  done
  rm -rf "$GNUPGHOME"
else
  echo "ISO_SIGNING_KEY not set: the checksums are not signed"
fi
cat SHA256SUMS
cat "$LATEST.sha256"
echo "latest: https://repo.rettercorp.com/iso/${kept[0]}"
echo "fixed:  https://repo.rettercorp.com/iso/$LATEST"
