# Correction and color grading

## Correct before you grade

**Correction** makes the file neutral and technically right: white balance,
exposure, black and white points. **Grading** is the look on top: contrast
shape, saturation, warm/cool tint. A grade applied over an uncorrected cast or
an under-exposed frame compounds the error.

Order: orient → colorspace → exposure/white balance → contrast → saturation/tint
→ resize → sharpen → export.

## White balance

Measure the channel means. A balanced neutral scene has `R`, `G`, `B` within a
few percent of each other; a clear gap is a cast.

- Blue clearly higher than red: cool cast → warm it (raise red gain, lower
  blue: `-color-matrix "1.03 0 0  0 1.0 0  0 0 0.96"`).
- Red clearly higher than blue: warm cast → cool it
  (`-color-matrix "0.97 0 0  0 1.0 0  0 0 1.04"`).
- Green clearly higher: fluorescent/green cast → lower the green gain
  (`-channel G -evaluate multiply 0.97 +channel`).

Judge on skin and neutral objects (white shirt, grey concrete, clouds), not on
the whole frame: a sunset *is* warm.

## Contrast shape

`-sigmoidal-contrast strength,midpoint%` is the main contrast tool.

| Strength | Character | Use |
|---|---|---|
| 1.5–2.0 | Gentle, clean | Light correction, documentary |
| 2.5 | Editorial, punchy | The default professional look |
| 3.0–3.5 | Strong | Flat/overcast frames, stylized set |
| 4.0+ | Hard | Only if the brief asks; crushes detail |

Midpoint: 50% keeps overall exposure and is the safe batch default. Midpoints
below 50% are **not** free: 45% lifts midtones a little, but it also makes the
curve asymmetric — dark frames come out darker and bright frames clip harder.
If a single frame needs that lift, make it an explicit per-file rule; for a
mixed shoot use 50% and lift shadows with `-gamma 1.05` instead.

## Saturation and color

`-modulate 100,SAT,100`:

- 100 = unchanged.
- 104–106 = light correction, safe on every skin tone.
- 110–112 = visible editorial grade; rich color, still natural.
- 118+ = strong; skin turns orange, reds clip, greens go neon.

Selective adjustment (per color range) is not an ImageMagick one-liner; when a
specific color is wrong (e.g. sky too cyan), a small channel mix is simpler and
repeatable. If you must target a hue, do it on a copy and mask with
`-fuzz`/`-opaque`, or use `-modulate` with a hue rotation and check the
neutrals.

## Looks (starting points, always check skin)

| Look | Recipe | Notes |
|---|---|---|
| Natural editorial (default) | `-level 0.2%,99.8% -sigmoidal-contrast 2.2,50% -gamma 1.05 -modulate 100,110,100` | Balanced, keeps whites neutral (sky, sand, white shirts). Good default for a mixed shoot. |
| Warm golden-hour | `-level 0.2%,99.8% -sigmoidal-contrast 2.2,50% -gamma 1.05 -modulate 100,110,100 -color-matrix "1.03 0 0 0 1.0 0 0 0 0.96"` | Warm tint, but turns overcast sky and beach beige — only for genuinely golden-hour sets, never the batch default. |
| Light correction | `-level 0.2%,99.8% -sigmoidal-contrast 1.5,50% -modulate 100,104,100` | Safe, minimal, close to the camera file. |
| Cool/clean | `-level 0.2%,99.8% -sigmoidal-contrast 2.2,50% -modulate 100,106,100 -color-matrix "0.99 0 0 0 1.0 0 0 0 1.02"` | Modern, crisp; watch skin going grey. |
| Moody | `-level 0%,100% -sigmoidal-contrast 3.0,55% -modulate 100,92,100 -color-matrix "0.98 0 0 0 1.0 0 0 0 1.05"` | Deep shadows, desaturated. Not for bright airy briefs. |

## Skin safety

- Check faces at 100%: should be neither orange, magenta, grey, nor chalky.
- If skin is too saturated, reduce `-modulate` saturation before touching tint.
- If skin is too warm, pull the red gain back toward 1.0.
- Red/orange clothing amplifies any saturation push — check a frame with red.

## Backlit and high-contrast scenes

The batch grade is global: raising the midpoint lifts a dark face but also the
background, and lowering the white point to rescue a face blows the sky. Lift
midtones with `-gamma 1.05` on the symmetric 50% curve first. If one frame
still needs local work, add an explicit per-file rule with a comment and an
exception list in the script — never switch the batch to a per-image auto
operator, which is what causes inconsistent results across the set. On an
extreme backlit frame a global grade cannot do both; leave it naturally dark
and say in the report that the frame is backlit.

## Finishing (only if asked)

- Vignette: `-vignette 0x2` or a radial mask; subtle (10–20% strength), never
  dark corners on skin.
- Grain: `+noise Gaussian -attenuate 0.15`; keep below visible.
- Do not add effects the brief did not ask for. A professional edit that is
  invisible in a side-by-side is usually the right amount.
