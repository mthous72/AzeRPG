# M7 storybook art

The four original layouts are in [concepts](concepts/). The reusable WebP pieces live in `client/assets/images/book/`. The base directory is 1x, with matching names in `2.0x` and `3.0x`.

| Asset | Placement |
| --- | --- |
| `desk-walnut` | Repeat the 512 × 512 logical-pixel tile in both directions behind the books. |
| `cover-oxblood-closed` | Static menu book with spine, page block and bookmark. |
| `cover-oxblood` | Transparent front cover for #338. Pivot on the left edge. Preserve the outer 50 logical pixels when resizing the cover for the portrait menu. |
| `campaign-green`, `campaign-brown` | Transparent campaign books for #337. Preserve aspect ratio, place independently, and render the campaign labels as live text. |
| `frame-nw/ne/sw/se` | Fixed corners, 40 × 34 logical pixels. |
| `frame-north/south`, `frame-west/east` | Repeat horizontal and vertical edges on their long axis. Clip the final repeat to fit. |
| `page-fill` | Repeat the 256 × 256 logical-pixel parchment tile behind the frame, inset 8 logical pixels from its outer edge. |
| `spine`, `spine-top`, `spine-bottom` | Repeat the 26 × 35 logical-pixel spine vertically. Align the fixed caps with the top and bottom borders. |

The open-book frame (#335) is drawn by `client/lib/theme/open_book.dart`. `BookGeometry` there holds the insets: 40 logical pixels at the outer sides and 34 at top and bottom, the full 26-pixel spine in a wide spread, then the 16-pixel content margin on every side of a page, the spine included. `client/test/book_geometry_test.dart` checks them on a tall portrait phone and a wide window, and `client/test/open_book_test.dart` checks them with large text. Only the 13 pieces the frame draws (`desk-walnut`, `page-fill`, the `frame-*` pieces and the three `spine` pieces) are declared in `client/pubspec.yaml`; the closed books the main menu draws (`cover-oxblood-closed`, `campaign-green`, `campaign-brown`) are declared with them by #337, in `ClosedBookArt` in `client/lib/theme/closed_books.dart`, and `cover-oxblood` will be declared by #338. `client/test/book_art_test.dart` checks the declarations, the densities and the 3,000,000-byte budget for this folder.

Candlelight mode is `candlelightTheme()` (#332, [storybook theme](../design/storybook-theme.md)) and uses the same WebPs. For #335, lay `StorybookArt.deskTint` over the desk and border and `StorybookArt.pageTint` over `page-fill`, which gives a dim parchment reading area. `client/test/storybook_theme_test.dart` checks text and control contrast on the theme colors and on the tinted page.

For portrait, place the spine and its caps at the left edge, omit the west edge and both west corners, and start the horizontal border strips under the midpoint of the caps. Keep the right edge and right corners. Reserve 26 logical pixels for the spine before adding the content margin.

## Rebuild and preview

The untouched generated PNGs are in [source](source/). The generator returned smaller images than requested, so the build first prepares a working master from each one in memory: it enlarges the book and desk inputs once and corrects the texture wrap boundaries. From there it only downsamples. The masters aren't committed, because the build recreates them exactly. The slice coordinates are in `source/slices.json`.

The frame pieces have a few pixels of transparent margin on their outer sides. Inset `page-fill` 8 logical pixels inside the frame's outer edge, as `preview_storybook.py` does, or a thin cream line shows around the book.

Install Pillow, then run these commands from the repository root.

```sh
python tools/art/build_storybook_assets.py
python tools/art/preview_storybook.py /tmp/m7-previews
python tools/art/preview_texture.py client/assets/images/book/3.0x/desk-walnut.webp /tmp/m7-desk-repeat.jpg
```

To look at the working masters, run `python tools/art/prepare_storybook_masters.py /tmp/m7-masters`.

## Launcher icon

The Android launcher icon and the 512 × 512 Play store icon (`docs/art/icon/play-store-icon-512.png`)
are a placeholder (#251): the closed oxblood book on parchment. Real icon art is part of M7 art
polish (#363). To replace it, save the new art as a PNG with a transparent background and run:

```sh
python tools/art/build_launcher_icons.py --source path/to/icon-art.png
```

It writes the legacy and adaptive icons into `client/android/app/src/main/res/` and the store
icon. If the background colour changes, pass `--background` and change
`ic_launcher_background` in `client/android/app/src/main/res/values/colors.xml` to match.

## Art credits

The app shows a summary of these credits on its license page, from `client/assets/credits/art.txt` (#371). Keep that file in step with this section.


All four concept PNGs and the source artwork for every WebP above and its density variants were generated for AzeRPG on December 10, 2026 with OpenAI Image Generation in Codex. The book and cover sprites came from a transparent sprite atlas. The desk, frame, page and spine came from the wide open-book concept. Pillow was used for cropping, mirrored tiling, resizing and WebP encoding.

The replacement desk, closed oxblood book, open book and paper grain sources were generated on December 10, 2026 with OpenAI Image Generation in Codex. Pillow was used to prepare working masters, crop the pieces and encode the WebPs. The placeholder launcher and store icons were made from the closed oxblood book source with Pillow on December 10, 2026 (#251).

The M8 map marker glyphs ship in `client/assets/images/map/` (#350) and are credited in [`m8/README.md`](m8/README.md).

Rights source: [OpenAI Terms of Use, Ownership of content](https://openai.com/policies/terms-of-use/#content). As between the user and OpenAI, the user owns the generated output to the extent permitted by law. This records the source of the project's rights and does not designate the artwork CC0.
