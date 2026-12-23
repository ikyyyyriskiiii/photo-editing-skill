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

Midpoint: 50% keeps overall exposure, 45% lifts midtones slightly (typical for
a bright, airy grade), 40% lifts more (use when the scene or faces are dark),
55% deepens (use for moody looks).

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
| Natural editorial | `-level 1%,99% -sigmoidal-contrast 2.5,45% -modulate 100,110,100 -color-matrix "1.03 0 0 0 1.0 0 0 0 0.96"` | Warm, punchy, natural skin. Good general default for a mixed shoot. |
| Light correction | `-level 1%,99% -sigmoidal-contrast 1.5,50% -modulate 100,104,100` | Safe, minimal, close to the camera file. |
| Cool/clean | `-level 1%,99% -sigmoidal-contrast 2.5,50% -modulate 100,106,100 -color-matrix "0.98 0 0 0 1.0 0 0 0 1.03"` | Modern, crisp; watch skin going grey. |
| Warm golden | `-level 1%,99% -sigmoidal-contrast 2.5,42% -modulate 100,112,100 -color-matrix "1.06 0 0 0 1.01 0 0 0 0.93"` | Strong warm; use for golden-hour sets, not mixed light. |
| Moody | `-level 0%,100% -sigmoidal-contrast 3.0,55% -modulate 100,92,100 -color-matrix "0.98 0 0 0 1.0 0 0 0 1.05"` | Deep shadows, desaturated. Not for bright airy briefs. |

## Skin safety

- Check faces at 100%: should be neither orange, magenta, grey, nor chalky.
- If skin is too saturated, reduce `-modulate` saturation before touching tint.
- If skin is too warm, pull the red gain back toward 1.0.
- Red/orange clothing amplifies any saturation push — check a frame with red.

## Backlit and high-contrast scenes

The batch grade is global: raising the midpoint lifts a dark face but also the
background. Try a midpoint change on the sample first (`45%` → `40%`). If one
frame still needs local work, add an explicit per-file rule with a comment and
an exception list in the script — never switch the batch to a per-image auto
operator, which is what causes inconsistent results across the set.

## Finishing (only if asked)

- Vignette: `-vignette 0x2` or a radial mask; subtle (10–20% strength), never
  dark corners on skin.
- Grain: `+noise Gaussian -attenuate 0.15`; keep below visible.
- Do not add effects the brief did not ask for. A professional edit that is
  invisible in a side-by-side is usually the right amount.
