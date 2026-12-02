#!/usr/bin/env bash
# Publishes the built ISO to Cloudflare R2 and keeps only the newest $KEEP.
#
#   https://repo.rettercorp.com/iso/nandios-AAAA.MM.DD-x86_64.iso
#   https://repo.rettercorp.com/iso/nandios-AAAA.MM.DD-x86_64.iso.sha256
#   https://repo.rettercorp.com/iso/latest.txt     name of the newest ISO
#   https://repo.rettercorp.com/iso/SHA256SUMS     checksums of every ISO kept
#
# ISO names carry the build date, so "newest" = last in name order. Rebuilding
# on the same day replaces that day's ISO instead of adding one.
#
# Environment: KEEP (default 3), R2_BUCKET, RCLONE_CONFIG_R2_* (rclone remote "r2").
set -euo pipefail

KEEP="${KEEP:-3}"
BUCKET="${R2_BUCKET:-nandios-repo}"
DEST="r2:$BUCKET/iso"
NOCACHE=(--header-upload 'Cache-Control: no-cache, max-age=0')

cd "${1:-out}"
iso=$(ls nandios-*-x86_64.iso)
sha256sum "$iso" > "$iso.sha256"

echo "==> Uploading $iso ($(du -h "$iso" | cut -f1))"
rclone copyto "$iso" "$DEST/$iso" "${NOCACHE[@]}" \
  --s3-chunk-size 64M --s3-upload-concurrency 8 --stats 30s --stats-one-line -v
rclone copyto "$iso.sha256" "$DEST/$iso.sha256" "${NOCACHE[@]}"

echo "==> Retention: keep the newest $KEEP"
mapfile -t isos < <(rclone lsf --files-only "$DEST" --include 'nandios-*-x86_64.iso' | sort -r)
for old in "${isos[@]:$KEEP}"; do
  echo "  - $old"
  rclone deletefile "$DEST/$old"
  rclone deletefile "$DEST/$old.sha256" 2>/dev/null || true
done

echo "==> Index"
mapfile -t kept < <(rclone lsf --files-only "$DEST" --include 'nandios-*-x86_64.iso' | sort -r)
: > SHA256SUMS
for f in "${kept[@]}"; do rclone cat "$DEST/$f.sha256" >> SHA256SUMS; done
printf '%s\n' "${kept[0]}" > latest.txt
rclone copyto SHA256SUMS "$DEST/SHA256SUMS" "${NOCACHE[@]}"
rclone copyto latest.txt "$DEST/latest.txt" "${NOCACHE[@]}"
cat SHA256SUMS
echo "latest: https://repo.rettercorp.com/iso/${kept[0]}"
