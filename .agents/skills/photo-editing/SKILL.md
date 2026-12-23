---
name: photo-editing
description: >-
  Grade, retouch and deliver photographs with ImageMagick to a professional,
  consistent, web-ready result. Covers measuring a photo, correcting exposure
  and white balance, tone and color grading that stays natural on skin, sharpening,
  batch scripting that is repeatable and idempotent, full-resolution (Full HD,
  2048 px long edge, JPEG quality 92, sRGB, stripped metadata) export, and
  verification of the output contract. Use for any photographic batch: editing
  originals into deliverables, fixing a flat or color-cast shoot, matching a
  look across many frames, auditing an edit script, or checking edited outputs
  for consistency.
allowed-tools: Bash, Read, Write, Edit, Glob, Grep
---

# Photo Editing

A professional edit is not a filter. It corrects what the camera got wrong,
shapes the light and color to look good, keeps what makes the photograph feel
real, and delivers a technically clean file. This Skill is the whole loop:
measure, correct, grade, sharpen, export, verify.

## Quality bar

An edit is finished only when all of these are true:

- **The photograph still looks like a photograph.** Natural skin tones, no
  crushed or blown highlights, no halo, no plastic smoothing, no heavy vignette
  unless the brief asked for one.
- **It is consistent across the batch.** The same fixed parameter set is used for
  every frame, so brightness and contrast do not bounce from photo to photo.
- **It is repeatable.** One versioned script reproduces every output byte for
  byte, and running it twice changes nothing.
- **The originals are untouched.** Originals are read-only inputs; every result
  is a new file.
- **The delivery spec is measured, not guessed.** Dimensions, JPEG quality,
  color space and stripped metadata are checked with `identify` before handing
  over.

## Non-negotiables

1. **Never edit in place.** Read from the originals folder, write to a separate
   edits folder with the same file name. Never write a temporary file into the
   originals folder.
2. **One deterministic recipe for the whole set.** Use fixed, known parameters
   (`-level`, `-sigmoidal-contrast`, `-modulate`, a fixed color matrix). Do not
   use per-image adaptive operators such as `-contrast-stretch 0%` or
   `-auto-level` as the batch default: they key off each image's own histogram,
   so an under-exposed frame and a correctly exposed frame come out with
   visibly different contrast. That is the classic source of "outlier" frames.
   If a single frame truly needs an exception, write it as an explicit, named
   rule for that file and comment why; never hide it inside an auto operator.
3. **Correct first, then grade.** Exposure/white balance and neutral contrast
   come before the look. Sharpening comes last, after resizing.
4. **Never upscale.** Resize with `'2048x2048>'` so small images stay at their
   native size.
5. **Sharpening after resize, never before.** Sharpening at native resolution
   and then downscaling wastes detail and causes halos.
6. **Verify with measurements.** `identify` for the contract, pixel statistics
   for exposure/contrast consistency, checksums for idempotency and untouched
   originals.

## Workflow

### 1. Survey the shoot

List the files and check what you are working with before touching pixels:

```bash
find photos/originals -maxdepth 1 -type f \( -iname '*.jpg' -o -iname '*.jpeg' \) | wc -l
identify -format '%f %wx%h %Q %[colorspace]\n' photos/originals/*.JPG | head -20
```

Read the repository's own files first (README, existing script, existing tests,
brief) — follow the spec and conventions the repository already has. If an
`scripts/edit.sh` or test already exists, extend it; do not replace it with a
parallel script.

Pick a representative sample: a dark frame, a bright frame, a portrait, a
landscape, and a backlit scene. Grade and compare on those before running the
whole folder.

### 2. Measure

Quantitative checks tell you what to correct:

```bash
# mean (0..1) and standard deviation of luminance
convert photo.jpg -colorspace Gray -format 'brightness=%[fx:mean] contrast=%[fx:standard_deviation]\n' info:
# per-channel means reveal a color cast (R, G, B)
convert photo.jpg -format 'R=%[fx:mean.r] G=%[fx:mean.g] B=%[fx:mean.b]\n' info:
# clipped pixel clue: highlights near 1.0 / shadows near 0
convert photo.jpg -colorspace Gray -format 'max=%[fx:maxima] min=%[fx:minima]\n' info:
```

Interpretation:

- `mean` around 0.35–0.55 is normal for a well-exposed scene; lower is dark,
  higher is bright. Do not chase one number — judge the subject.
- A channel mean clearly higher than the others means a cast in that direction
  (red higher → warm cast, blue higher → cool cast).
- `minima` 0 with a low `mean` suggests blocked shadows; `maxima` 1 with a high
  `mean` suggests clipped highlights.

Record the batch statistics before and after editing so consistency is proven
later.

### 3. Choose the edit

Apply the operations in this order (each is optional, but the order is fixed):

1. `-auto-orient` — obey the camera's orientation tag.
2. `-colorspace sRGB` — normalize to sRGB as the working space.
3. **Exposure and white balance** — `-level 1%,99%` gives a consistent black
   and white point without using per-image statistics; a small gain or channel
   multiplier fixes a cast.
4. **Contrast** — `-sigmoidal-contrast 2.5,45%` adds editorial punch around a
   slightly lifted midpoint so shadows keep detail and highlights do not clip.
5. **Color** — `-modulate 100,110,100` lifts saturation about 10%; a modest
   warm/cool matrix (`-color-matrix`) sets the mood.
6. **Resize** — `-resize '2048x2048>'`.
7. **Sharpen** — `-unsharp 0x0.8+0.7+0.008` after the resize.
8. **Export** — `-type TrueColor -colorspace sRGB -strip -interlace Plane
   -sampling-factor 4:2:0 -quality 92`.

A complete, production-tested recipe:

```bash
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
```

Strengths and cautions:

- `-level 1%,99%` is a touch stronger than `-level 0%,100%` but is still a
  fixed rule, so the batch stays consistent.
- `-sigmoidal-contrast S,P%`: `S` is the strength (2–3 is editorial, above 4
  starts to look hard), `P` is the midpoint (50% preserves exposure, 45% lifts
  midtones a little, 40% or lower brightens noticeably).
- `-modulate 100,SAT,100`: 104 is a light correction, 110–115 is a visible
  editorial grade. Above ~120 skin tones start to look orange.
- `-color-matrix` is a 3×3 RGB channel mix: `1.03 / 0 / 0` warms red, `0.96` on
  the blue diagonal cools blue. Keep it subtle (±3–5%) and check skin.
- `-unsharp 0xSIGMA+AMOUNT+THRESHOLD`: sigma ~0.8 is right after a downsize;
  amount 0.5–1.0; a small threshold (0.008) keeps flat areas from getting
  noisy. Zero radius means ImageMagick picks the radius from sigma.

See `references/color-grading.md` for looks and when to use each, and
`references/imagemagick-recipes.md` for the operator-by-operator reference.

### 4. Write the batch script

- `set -euo pipefail`, `SCRIPT_DIR`/`ROOT_DIR` derived from `BASH_SOURCE` so it
  works from any working directory.
- Create the output folder (`mkdir -p`).
- Loop over JPEGs only, null-delimited and sorted so filenames with spaces work
  and the order is stable:
  `while IFS= read -r -d '' src; do ... done < <(find "$SRC" -maxdepth 1 -type f \( -iname '*.jpg' -o -iname '*.jpeg' \) -print0 | sort -z)`
- Write each result to a hidden temp file beside the destination and `mv -f` it
  into place, so a failed convert cannot leave a half-written JPEG.
- Keep one parameter block at the top of the script so the look is easy to find
  and change.
- Use `convert`/`identify` (ImageMagick 6), not `magick`, unless the repository
  already uses the v7 command.

A ready skeleton lives in `scripts/edit-template.sh`.

### 5. Grade samples and compare

Run the script, then compare each sample against its original: side by side,
full frame and at 100%. Check:

- skin tones are believable (not orange, not grey, not magenta),
- shadows still hold detail, highlights are not clipped,
- faces are not darker than the rest of the frame because the grade is global
  (see troubleshooting),
- edges are clean at 100% — no sharpening halo, no chroma noise in the sky.

### 6. Run the full batch and verify

1. **Contract** — every output exists with the same base name, long edge ≤ the
   limit, JPEG quality as specified, colorspace sRGB, no EXIF/comment metadata.
2. **Consistency** — mean brightness and contrast do not swing between frames;
   compare the distribution of `mean` for originals vs edits and flag any frame
   that moved far from the batch.
3. **Idempotency** — snapshot checksums of the outputs, run again, compare:
   byte-identical.
4. **Originals untouched** — checksum the originals before and after.

`references/verification.md` has the checks and the reference test layout.

### 7. Commit and report

Commit the script, its test, and the outputs together. In the PR or report, say
exactly what the edit does in the order it is applied (the levels, contrast,
saturation, tint, resize, sharpen and quality), the delivery spec, and how the
result was verified. Keep the output folder's names identical to the originals
so the mapping is obvious.

## Delivery spec (default)

| Property        | Value                                            |
|-----------------|--------------------------------------------------|
| Format          | JPEG, progressive (`-interlace Plane`)           |
| Long edge       | 2048 px max, never upscale                       |
| Quality         | 92 (light correction 88–92; 95+ only if asked)   |
| Color space     | sRGB, 8-bit TrueColor                            |
| Chroma          | 4:2:0 (`-sampling-factor 4:2:0`)                 |
| Metadata        | stripped (`-strip`)                              |
| File name       | identical to the original                        |

If the repository or the brief states a different spec, the repository wins.

## Troubleshooting

- **Backlit face still dark after grading.** The grade is global; raising the
  midpoint (`-sigmoidal-contrast 2.5,40%`) or lowering the black point lifts the
  face but also the background. Try the midpoint change on the sample first. If
  one frame needs more, add an explicit per-file rule with a comment rather than
  switching the batch to an auto operator.
- **Flat, grey overcast look.** Raise sigmoidal strength (2.5 → 3.0) and check
  the black point; do not stack saturation to compensate for missing contrast.
- **Orange or magenta skin.** Reduce `-modulate` saturation first, then pull
  the red gain of the color matrix back toward 1.0.
- **Halos around branches or hair.** Lower unsharp amount or sigma; confirm the
  sharpen is after the resize and applied once.
- **Output still has a warm/cool cast.** Compare `R/G/B` means before and after.
  A matrix only scales channels; a true white-balance error needs a per-channel
  gain (`-channel R -evaluate multiply 1.05 +channel`) chosen from the sample.
- **Consistency jumped between runs.** You are using an adaptive operator or a
  parameter that depends on the image. Return to fixed parameters.

## Files

- `references/imagemagick-recipes.md` — operators, geometry, edge cases.
- `references/color-grading.md` — correction vs grade, looks, skin safety.
- `references/verification.md` — checks for contract, consistency, idempotency.
- `scripts/edit-template.sh` — batch script skeleton to copy and adapt.
