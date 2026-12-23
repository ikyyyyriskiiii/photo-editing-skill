#!/usr/bin/env bash
# Self-contained checks for scripts/edit.sh. Copy to tests/edit_test.sh and
# adjust paths/assertions to the repository. No test framework needed.
set -u

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPT="$REPO_ROOT/scripts/edit.sh"
TMP_DIR="$(mktemp -d)"
FAILURES=0

cleanup() { rm -rf "$TMP_DIR"; }
trap cleanup EXIT

pass() { printf 'ok   - %s\n' "$1"; }
fail() { FAILURES=$((FAILURES + 1)); printf 'FAIL - %s\n' "$1" >&2; }
check() {
  local description="$1"; shift
  if "$@"; then pass "$description"; else fail "$description"; fi
}

check "scripts/edit.sh exists" test -f "$SCRIPT"

mkdir -p "$TMP_DIR/scripts" "$TMP_DIR/photos/originals"
cp "$SCRIPT" "$TMP_DIR/scripts/edit.sh"

convert -size 3000x2000 gradient:red-blue -quality 95 \
  -comment "QA metadata" "$TMP_DIR/photos/originals/landscape.JPG"
convert -size 1000x2400 gradient:green-yellow -quality 95 \
  "$TMP_DIR/photos/originals/portrait space.JPG"
convert -size 800x600 gradient:white-black -quality 95 \
  "$TMP_DIR/photos/originals/small.JPG"
printf 'not a photo\n' > "$TMP_DIR/photos/originals/notes.txt"

SRC="$TMP_DIR/photos/originals"
OUT="$TMP_DIR/photos/edits"

if bash "$TMP_DIR/scripts/edit.sh"; then pass "first run exits 0"; else fail "first run exits 0"; fi
check "photos/edits/ is created" test -d "$OUT"

for name in "landscape.JPG" "portrait space.JPG" "small.JPG"; do
  check "output keeps the name: $name" test -f "$OUT/$name"
done
check "non-JPEG input is ignored" test ! -e "$OUT/notes.txt"
check "no unexpected output files" \
  test "$(find "$OUT" -maxdepth 1 -type f | wc -l)" -eq 3

for name in "landscape.JPG" "portrait space.JPG" "small.JPG"; do
  file="$OUT/$name"
  [ -f "$file" ] || continue
  dimensions="$(identify -format '%w %h' "$file" 2>/dev/null)"
  width="${dimensions%% *}"; height="${dimensions##* }"
  longest=$(( width > height ? width : height ))
  check "$name long edge <= 2048 (got ${width}x${height})" test "$longest" -le 2048
  quality="$(identify -format '%Q' "$file" 2>/dev/null)"
  check "$name JPEG quality is 92 (got ${quality:-?})" test "$quality" = "92"
  colorspace="$(identify -format '%[colorspace]' "$file" 2>/dev/null)"
  check "$name colorspace is sRGB (got ${colorspace:-?})" test "$colorspace" = "sRGB"
  comment="$(identify -format '%[comment]' "$file" 2>/dev/null)"
  exif="$(identify -format '%[EXIF:*]' "$file" 2>/dev/null)"
  check "$name metadata is stripped" test -z "$comment$exif"
done

md5sum "$OUT"/* > "$TMP_DIR/sums-before"
md5sum "$SRC"/* > "$TMP_DIR/originals-before"
if bash "$TMP_DIR/scripts/edit.sh"; then pass "second run exits 0"; else fail "second run exits 0"; fi
md5sum "$OUT"/* > "$TMP_DIR/sums-after"
md5sum "$SRC"/* > "$TMP_DIR/originals-after"
check "second run produces byte-identical output" diff -q "$TMP_DIR/sums-before" "$TMP_DIR/sums-after"
check "photographs in photos/originals/ are untouched" diff -q "$TMP_DIR/originals-before" "$TMP_DIR/originals-after"

if [ "$FAILURES" -ne 0 ]; then
  printf '\n%d check(s) failed\n' "$FAILURES" >&2
  exit 1
fi
printf '\nall checks passed\n'
