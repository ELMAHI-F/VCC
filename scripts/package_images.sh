#!/usr/bin/env bash
# Compresse et découpe les images (GitHub : 100 Mo max par fichier, 2 Gio max par asset de Release).
# Sortie dans ./images/ : *.qcow2.zst.part-00, -01, ... + SHA256SUMS.txt
# Réassemblage : cat nom.qcow2.zst.part-* | zstd -d -o nom.qcow2
set -euo pipefail
source "$(dirname "$0")/env.sh"
command -v zstd >/dev/null || sudo apt install -y zstd
OUT="$(cd "$(dirname "$0")/.." && pwd)/images"; mkdir -p "$OUT"
for f in "$CAPTURE" "$TEMPLATE"; do
  b=$(basename "$f")
  sudo zstd -T0 -19 -f "$f" -o "$OUT/$b.zst"
  sudo split -b 1900M -d -a 2 "$OUT/$b.zst" "$OUT/$b.zst.part-"
  sudo rm -f "$OUT/$b.zst"
  sudo sha256sum "$f" >> "$OUT/SHA256SUMS.txt"
done
sudo chown -R "$USER": "$OUT"
ls -lh "$OUT"
