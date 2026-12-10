# M7 storybook art

The four original layouts are in [concepts](concepts/). The reusable WebP pieces live in `client/assets/images/book/`. The base directory is 1x, with matching names in `2.0x` and `3.0x`.

| Asset | Placement |
| --- | --- |
| `desk-walnut` | Repeat in both directions behind the books. |
| `cover-oxblood` | Transparent front cover for #338. Pivot on the left edge. Preserve the outer 50 logical pixels when resizing the cover for the portrait menu. |
| `cover-oxblood-closed` | Closed oxblood menu book, composed from the cover, spine, and page block. Use this for the static menu state; keep `cover-oxblood` for the opening animation. |
| `campaign-green`, `campaign-brown` | Transparent campaign books for #337. Preserve aspect ratio, place independently, and render the campaign labels as live text. |
| `frame-nw/ne/sw/se` | Fixed corners, 40 × 34 logical pixels. |
| `frame-north/south`, `frame-west/east` | Repeat horizontal and vertical edges on their long axis. Clip the final repeat to fit. |
| `page-fill` | Repeat in both directions behind the entire frame so the feathered inner edges blend into it. Use the full frame with this fill for portrait and insert the spine for a wide spread. |
| `spine`, `spine-top`, `spine-bottom` | Repeat the 26 × 35 logical-pixel spine vertically. Align the fixed caps with the top and bottom borders. |

For #335, reserve 40 logical pixels at the outer sides and 34 at top and bottom, then add the screen's usual content margin. In a wide spread, reserve the full 26-pixel spine and add margin on both sides of it. Verify these insets with text scaling on a tall portrait phone and a wide window.

For #332, use the same WebPs in candlelight mode. Apply the theme's dark brown tint to the desk and border, use a dim parchment surface for the reading area, and check text and control contrast with the chosen theme colors.

The wide source was upscaled 2× before extracting pieces. The largest sprite variants are 1080 pixels wide and were resampled from the generated atlas. Check sharpness and transitions between pieces in the Flutter compositor before release.

## Rebuilding corrected pieces

Run `python scripts/art/build_storybook_assets.py` from the repository root after changing
the source sprites. The builder creates a 544 × 192 mirrored desk tile, feathers only the
page-facing frame/cap joins, composes the closed oxblood menu book, and regenerates matching
2×/3× variants.

## Art credits

All four concept PNGs and the source artwork for every WebP above and its density variants were generated for AzeRPG on December 10, 2026 with OpenAI Image Generation in Codex. The book and cover sprites came from a transparent sprite atlas. The desk, frame, page and spine came from the wide open-book concept. Pillow was used for cropping, mirrored tiling, resizing and WebP encoding.

Rights source: [OpenAI Terms of Use, Ownership of content](https://openai.com/policies/terms-of-use/#content). As between the user and OpenAI, the user owns the generated output to the extent permitted by law. This records the source of the project's rights and does not designate the artwork CC0.
