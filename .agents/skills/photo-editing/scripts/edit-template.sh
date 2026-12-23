#!/usr/bin/env bash
# Batch photo edit skeleton: copy to scripts/edit.sh and adjust the parameters
# and folder names to the repository. Reads the originals, writes the edits,
# never touches the originals.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
SRC_DIR="$ROOT_DIR/photos/originals"
OUT_DIR="$ROOT_DIR/photos/edits"

if [ ! -d "$SRC_DIR" ]; then
  echo "Missing source directory: $SRC_DIR" >&2
  exit 1
fi

mkdir -p "$OUT_DIR"

while IFS= read -r -d '' src; do
  name="${src##*/}"
  dest="$OUT_DIR/$name"
  tmp="$OUT_DIR/.${name}.tmp"

  convert "$src" \
    -auto-orient \
    -colorspace sRGB \
    -level 1%,99% \
    -sigmoidal-contrast 2.5,45% \
    -modulate 100,110,100 \
    -color-matrix "1.03 0 0  0 1.0 0  0 0 0.96" \
    -resize '2048x2048>' \
    -unsharp 0x0.8+0.7+0.008 \
    -type TrueColor \
    -colorspace sRGB \
    -strip \
    -interlace Plane \
    -sampling-factor 4:2:0 \
    -quality 92 \
    "jpg:$tmp"

  mv -f "$tmp" "$dest"
done < <(find "$SRC_DIR" -maxdepth 1 -type f \( -iname '*.jpg' -o -iname '*.jpeg' \) -print0 | sort -z)
