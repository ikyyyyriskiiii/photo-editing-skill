# Verification

Every batch is checked four ways before it is delivered: the output contract,
consistency, idempotency, and untouched originals.

## 1. Output contract

For every file in `photos/edits/`:

```bash
# same base name, same count
diff <(cd photos/originals && ls -1 | sort) <(cd photos/edits && ls -1 | sort)

# long edge, JPEG quality, colorspace, metadata
identify -format '%f %w %h %Q %[colorspace]\n' photos/edits/*.JPG
```

Pass conditions:

- Same file names and count as the originals (JPEGs only).
- Long edge (max of width, height) ≤ the delivery limit (2048 by default).
- `%Q` equals the specified JPEG quality (92 by default).
- Colorspace is `sRGB`.
- Metadata stripped: `identify -format '%[comment]%[EXIF:*]' file` is empty.

```bash
# metadata check
bad=0
for f in photos/edits/*.JPG; do
  [ -z "$(identify -format '%[comment]%[EXIF:*]' "$f")" ] || { echo "metadata: $f"; bad=$((bad+1)); }
done
echo "metadata leaks: $bad"
```

## 2. Consistency

The batch must not swing. Compute per-image luminance mean and standard
deviation for originals and edits, then look at the spread:

```bash
for f in photos/edits/*.JPG; do
  printf '%s ' "${f##*/}"
  convert "$f" -colorspace Gray -format '%[fx:mean] %[fx:standard_deviation]\n' info:
done > edits-stats.txt
```

Checks:

- Brightness drift: edit mean minus original mean should stay in a small band
  (a few hundredths, e.g. −0.004..+0.025). A frame far outside is an outlier.
  **Check the drift by brightness bucket**, not just the batch average: if the
  darkest originals drift negative and the brightest drift positive, the
  contrast curve is asymmetric (midpoint below 50%, or a level that clips both
  ends). Fix the curve, do not widen the tolerance.
- Contrast ratio: `edit_sd / original_sd` should sit in a tight band (e.g.
  0.91–1.11). Wide ratios mean the recipe is per-image sensitive.
- Highlight clipping: count pixels with gray ≥ 99% and < 1% on originals and
  edits. A frame whose clipped fraction jumps well above the original's is a
  signal, even when the average looks fine.
- Compare in a spreadsheets/script by sorting the drift column, not by eye.

Record the numbers in the PR so consistency is evidence, not an opinion.

## 3. Idempotency

```bash
md5sum photos/edits/* > sums-before
md5sum photos/originals/* > originals-before
bash scripts/edit.sh
md5sum photos/edits/* > sums-after
diff sums-before sums-after
```

A second run must leave every output byte-identical. If not, something in the
recipe depends on time, randomness, or the previous output file.

## 4. Originals untouched

```bash
md5sum photos/originals/* > originals-after
diff originals-before originals-after
```

If they differ, you edited in place — stop and restore from version control.

## 5. Visual sample

Measurements do not judge taste, and they will not tell you that a white sky
has gone beige. Open the images. Check at least:

- one dark frame, one bright frame,
- one portrait, one landscape,
- one backlit frame,
- one high-key beach/snow/white-shirt frame,
- one skin close-up.

side by side with the original at full frame and at 100%. Look for: skin tone,
**whether whites still read as white** (sky, surf, sand, white shirts must not
turn cream/beige), clipped highlights, blocked shadows, framing/permission,
sharpening halo at edges, chroma noise in flat sky. Name the samples you looked
at in the report and say what you saw.

## Test harness pattern

A repository test does not need a test framework. It can build a tiny fixture
with ImageMagick, run the script twice, and assert the contract:

```bash
convert -size 3000x2000 gradient:red-blue -quality 95 -comment "QA" \
  "$TMP/photos/originals/landscape.JPG"
convert -size 1000x2400 gradient:green-yellow -quality 95 \
  "$TMP/photos/originals/portrait space.JPG"
convert -size 800x600 gradient:white-black -quality 95 \
  "$TMP/photos/originals/small.JPG"
printf 'not a photo\n' > "$TMP/photos/originals/notes.txt"
```

Assert: script exits 0, creates the output folder, keeps names with spaces,
ignores non-JPEGs, respects the size limit and never upscales a small image,
quality/colorspace/metadata match, a second run is byte-identical, and the
originals are unchanged. `scripts/edit-test-template.sh` is a starting point.

## Report template

```
Recipe (in order): -auto-orient, -colorspace sRGB, -level 0.2%,99.8%,
-sigmoidal-contrast 2.2,50%, -gamma 1.05, -modulate 100,110,100,
-resize '2048x2048>', -unsharp 0x0.8+0.7+0.008, -strip, -interlace Plane,
-sampling-factor 4:2:0, -quality 92.

Delivery: 273 files, long edge <= 2048, JPEG q92, sRGB, metadata stripped.
Consistency: brightness drift -0.004..+0.025, contrast ratio 0.91..1.11.
Idempotency: second run byte-identical.
Originals: untouched.
Visual check: whites neutral (sky/sand not beige), no clipped highlights,
backlit frame noted.
```
