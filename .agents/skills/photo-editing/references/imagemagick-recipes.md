# ImageMagick 6 recipe reference

All commands use ImageMagick 6 (`convert`, `identify`). On a v7 install, replace
`convert` with `magick`. Operators apply in the order given.

## Orientation and color space

| Operator | Why |
|---|---|
| `-auto-orient` | Applies the camera's EXIF orientation so portrait frames do not land sideways. Must be first. |
| `-colorspace sRGB` | The working and delivery space. Set it once at the start; if the file is already sRGB this is a no-op. |
| `-type TrueColor` | Ensures 8-bit RGB without an alpha channel. |

## Tone

| Operator | Example | Effect |
|---|---|---|
| `-level` | `-level 0.2%,99.8%` | Fixed black/white point: clips the bottom 0.2% and top 0.2% of the *global* range, not per-image statistics. A fixed, repeatable contrast base; wider (1%,99%) pushes more pixels to pure black/white. |
| `-sigmoidal-contrast` | `-sigmoidal-contrast 2.2,50%` | S-curve contrast with a variable midpoint. Strength 1.5–2.0 = gentle; 2.2–2.5 = editorial; 3.0–4.0 = hard; above 4 looks harsh. Keep the midpoint at 50% for a batch: below 50% biases dark frames down and bright frames up. Lift shadows with `-gamma 1.05` instead. |
| `-brightness-contrast` | `-brightness-contrast 3x8` | Simple shift + linear contrast. Fine for a nudge; use sigmoidal for a real grade. |
| `-gamma` | `-gamma 1.05` | Moves midtones without touching black/white; lower (`0.95`) darkens, higher (`1.05`) brightens. |

Avoid as a batch default:

- `-auto-level`, `-contrast-stretch 0%` (no percentage) — per-image histogram
  stretch; different frames get different contrast, which reads as
  inconsistency.
- `-normalize` — same problem.
- `-enhance` / `-despeckle` — alter texture unpredictably.

## Color

| Operator | Example | Effect |
|---|---|---|
| `-modulate` | `-modulate 100,110,100` | `brightness,saturation,hue` in percent of current values. Saturation 104 = light correction, 110 = visible editorial grade, 120+ = strong (skin goes orange). |
| `-color-matrix` | `-color-matrix "1.03 0 0  0 1.0 0  0 0 0.96"` | 3×3 RGB channel mix. Diagonal values scale R, G, B (warm/cool tint), off-diagonals cross-mix channels. Keep each change within ±3–5%. A warm diagonal is a *look*: it turns neutral high-key sky, sand and white shirts beige, so leave it out of a mixed-shoot default. |
| `-channel R -evaluate multiply 1.05 +channel` | per-channel gain | True white-balance correction when the cast is in one channel. Choose the gain from the measured `R/G/B` means. |
| `-separate` + `-combine` | advanced | For channel-level work; rarely needed. |
| `-fill color -tint percentage` | `-tint 10` | Tints toward a color; prefer `-color-matrix` for control. |

## Geometry

| Operator | Example | Notes |
|---|---|---|
| `-resize` | `-resize '2048x2048>'` | Fits inside the box; the `>` means only shrink, never upscale. Keeps aspect ratio. |
| `-resize` (percent) | `-resize 50%` | Only when the brief asks for a relative size. |
| `-thumbnail` | `-thumbnail 400x400` | Fast, strips profile — do not combine with a quality pass on the masters. |
| `-crop` | `-crop 1600x900+100+50 +repage` | Always `+repage` after cropping. |
| `-gravity` | `-gravity center` | Anchor for crops, text, composites. |

Always resize before sharpening.

## Sharpening and noise

| Operator | Example | Notes |
|---|---|---|
| `-unsharp` | `-unsharp 0x0.8+0.7+0.008` | `radiusxsigma+amount+threshold`. Radius 0 lets IM choose from sigma. After a 6000→2048 downsize, sigma ~0.8 and amount 0.5–1.0 is right. Threshold 0.008 avoids sharpening flat areas. |
| `-unsharp` (gentle) | `-unsharp 0x1.0+0.5+0.01` | Larger sigma, lower amount for larger final sizes. |
| `-adaptive-sharpen` | `-adaptive-sharpen 0x1.0` | Edge-only sharpening; sharper look, can look wiry on faces. Use sparingly. |
| `-selective-blur` | `-selective-blur 0x1+5%` | Softens low-contrast noise without killing edges. |

## Export

```bash
-strip                 # remove EXIF/XMP/IPTC/comment/ICC profiles
-interlace Plane       # progressive JPEG
-sampling-factor 4:2:0 # chroma subsampling for smaller files
-quality 92            # JPEG quality
-type TrueColor
-colorspace sRGB
```

To keep color management, set an sRGB profile instead of `-strip` alone:
`-profile /usr/share/color/icc/sRGB.icc`.

## File handling

- `"jpg:$tmp"` — the `jpg:` prefix forces JPEG output even when the temp file
  name has no extension.
- Hidden temp file + `mv -f` — a crash leaves `.name.tmp`, never a half-written
  `photos/edits/name.JPG`.
- `find ... -print0 | sort -z` — handles names with spaces and gives a stable
  order.
- `-format '%f %wx%h %Q %[colorspace]'` — `identify` fields used by the
  verification checks.

## Useful measurements

```bash
# Luminance mean and standard deviation (0..1)
convert img.jpg -colorspace Gray -format 'mean=%[fx:mean] sd=%[fx:standard_deviation]\n' info:
# Channel means (color cast)
convert img.jpg -format 'R=%[fx:mean.r] G=%[fx:mean.g] B=%[fx:mean.b]\n' info:
# Min/max (clipping)
convert img.jpg -colorspace Gray -format 'min=%[fx:minima] max=%[fx:maxima]\n' info:
# Dimensions, quality, colorspace, type
identify -format '%w %h %Q %[colorspace] %[type]\n' img.jpg
# Metadata presence
identify -format '%[comment]%[EXIF:*]\n' img.jpg
```
