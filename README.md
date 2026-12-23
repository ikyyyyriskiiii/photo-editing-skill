# photo-editing — professional photo grading Skill for AI agents

An [Agent Skills](https://agentskills.io/specification) folder that teaches an
AI engineering agent to edit photographs like a professional photographer:
measure the shot, correct exposure and white balance, apply a natural editorial
grade, sharpen after resizing, export web-ready Full HD JPEGs, and prove the
result with checks.

## Use it

Drop `.agents/skills/photo-editing/` into your repository (it is read from
`.agents/skills/` and `.claude/skills/`), or import this repository into
AI Office's Skill library as `photo-editing`.

## What is inside

| File | Purpose |
|---|---|
| `.agents/skills/photo-editing/SKILL.md` | The workflow, quality bar, non-negotiables, delivery spec, troubleshooting. |
| `references/imagemagick-recipes.md` | Operator-by-operator ImageMagick 6 reference and measurements. |
| `references/color-grading.md` | Correction vs grade, looks, skin safety, backlit scenes. |
| `references/verification.md` | Contract, consistency, idempotency and untouched-original checks. |
| `scripts/edit-template.sh` | Repeatable batch script skeleton. |
| `scripts/edit-test-template.sh` | Self-contained test skeleton (no framework). |

## The default recipe

```bash
convert photo.jpg \
  -auto-orient -colorspace sRGB \
  -level 0.2%,99.8% \
  -sigmoidal-contrast 2.2,50% \
  -gamma 1.05 \
  -modulate 100,110,100 \
  -resize '2048x2048>' \
  -unsharp 0x0.8+0.7+0.008 \
  -type TrueColor -colorspace sRGB \
  -strip -interlace Plane -sampling-factor 4:2:0 -quality 92 \
  "jpg:out.jpg"
```

Fixed parameters stay consistent across a whole shoot; the contrast curve is
symmetric so dark frames lift and bright frames do not clip; whites stay
neutral (no warm tint by default); sharpening comes after resizing; the output
is Full HD, quality 92, sRGB, metadata stripped.
