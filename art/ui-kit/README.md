# UI art kit ("Ink and Seal")

49 original images for UI v2 (`docs/design/ui-v2-gap-report.md`). Uploaded 2026-12-13; the ids are in `src/shared/UiAssets.luau`.

![contact sheet](contact-sheet.png)

## Files

| Path | What |
|---|---|
| `paint.py` | The source. Every image is drawn here |
| `render.py` | Renders `svg/` to `png/` and builds `contact-sheet.png` |
| `svg/`, `png/` | Output. Do not edit by hand |

```
pip install resvg_py pillow
python art/ui-kit/paint.py
python art/ui-kit/render.py
```

## Upload (owner, about 5 minutes)

1. Open the place in Studio. Open the Asset Manager.
2. Click Bulk Import. Pick every file in `art/ui-kit/png/`. Keep the file names.
3. When moderation is done, copy each image id and send the list with the file names.

The ids go into `src/shared/UiAssets.luau` (slice UI5). An id of 0 keeps the code drawn fallback.

## Slice numbers

| Images | Size | `ScaleType` | `SliceCenter` |
|---|---|---|---|
| `panel_*` | 512 x 512 | Slice | `Rect.new(96, 96, 416, 416)` |
| `header_*` | 512 x 160 | Slice | `Rect.new(64, 56, 448, 104)` |
| `tile_*` | 512 x 512 | Slice | `Rect.new(128, 128, 384, 384)` |
| `gloss_band` | 256 x 128 | Slice | `Rect.new(40, 40, 216, 88)` |
| `pattern_seigaiha` | 256 x 256 | Tile | tint and fade with `ImageColor3` and `ImageTransparency` |
| `pattern_asanoha` | 256 x 222 | Tile | same |
| everything else | 256 x 256 | Fit | none |

Set `SliceScale` to the drawn corner you want divided by the source corner. A 512 px frame on a 14 du corner uses about 0.3. Leave `ResampleMode` on Default.
