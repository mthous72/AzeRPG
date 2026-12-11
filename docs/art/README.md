# M7 storybook art

The four original layouts are in [concepts](concepts/). The reusable WebP pieces live in `client/assets/images/book/`. The base directory is 1x, with matching names in `2.0x` and `3.0x`.

| Asset | Placement |
| --- | --- |
| `desk-walnut` | Repeat the 512 × 512 logical-pixel tile in both directions behind the books. |
| `cover-oxblood-closed` | Static menu book with spine, page block and bookmark. |
| `cover-oxblood` | Front cover that swings open over the book (#338, `client/lib/theme/book_transitions.dart`). Pivot on the left edge. Drawn as a nine-patch that keeps the outer 50 logical pixels. |
| `campaign-green`, `campaign-brown` | Transparent campaign books for #337. Preserve aspect ratio, place independently, and render the campaign labels as live text. |
| `frame-nw/ne/sw/se` | Fixed corners, 40 × 34 logical pixels. |
| `frame-north/south`, `frame-west/east` | Repeat horizontal and vertical edges on their long axis. Clip the final repeat to fit. |
| `page-fill` | Repeat the 256 × 256 logical-pixel parchment tile behind the frame, inset 8 logical pixels from its outer edge. The build wraps the paper grain with overlapping real grain, as for the desk, and strengthens it 2.5× (`PAPER_GRAIN_STRENGTH`), because the generated grain is too faint to survive the shrink to the tile (#363). When it changes, re-measure the darkest 2% of the tile for the page-fill contrast test in `client/test/storybook_theme_test.dart`. |
| `spine`, `spine-top`, `spine-bottom` | Repeat the 26 × 35 logical-pixel spine vertically. Align the fixed caps with the top and bottom borders. |
| `single-*` | The one-page (portrait) frame (#363), cut from `single-page-source.png`: `single-ne/se` corners (40 × 34, with the larger brass corners), `single-north/south` (64 × 34) and `single-east` (40 × 64) edges, and `single-spine` (26 × 16, one stitch) with its `single-spine-top/bottom` caps (26 × 34). The spine is the book's left edge, so its outer side does not fade and there is no west edge or west corner. |

The open-book frame (#335) is drawn by `client/lib/theme/open_book.dart`. `BookGeometry` there holds the insets: 40 logical pixels at the outer sides and 34 at top and bottom, the full 26-pixel spine in a wide spread, then the 16-pixel content margin on every side of a page, the spine included. `client/test/book_geometry_test.dart` checks them on a tall portrait phone and a wide window, and `client/test/open_book_test.dart` checks them with large text. The 21 pieces the frame draws (`desk-walnut`, `page-fill`, the `frame-*`, `spine` and `single-*` pieces) and `cover-oxblood`, which the opening transition draws, are declared in `client/pubspec.yaml` and listed in `BookArt.all`; the closed books the main menu draws (`cover-oxblood-closed`, `campaign-green`, `campaign-brown`) are declared with them by #337, in `ClosedBookArt` in `client/lib/theme/closed_books.dart`. `client/test/book_art_test.dart` checks the declarations, the densities and the 3,000,000-byte budget for this folder.

Candlelight mode is `candlelightTheme()` (#332, [storybook theme](../design/storybook-theme.md)) and uses the same WebPs. For #335, lay `StorybookArt.deskTint` over the desk and border and `StorybookArt.pageTint` over `page-fill`, which gives a dim parchment reading area. `client/test/storybook_theme_test.dart` checks text and control contrast on the theme colors and on the tinted page.

For portrait, draw the `single-*` pieces in place of the spread's: the spine and its caps at the left edge, no west edge or west corners, and the horizontal border strips starting under the midpoint of the caps. Reserve 26 logical pixels for the spine before adding the content margin.

## Rebuild and preview

The untouched generated PNGs are in [source](source/). The generator returned smaller images than requested, so the build first prepares a working master from each one in memory: it enlarges the book and desk inputs once and corrects the texture wrap boundaries. From there it only downsamples. The single-page source is padded with 60 pixels of black, scaled straight to 3x (one 78-pixel stitch becomes 48 pixels) and its black background made transparent; its slices in `slices.json` are in those 3x pixels. The masters aren't committed, because the build recreates them exactly. The slice coordinates are in `source/slices.json`.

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

The paper grain source was replaced on December 11, 2026 with one generated with ChatGPT image generation, using the open-book source as its colour reference (#465).

The single-page (portrait) book source, `source/single-page-source.png`, was generated on December 11, 2026 with ChatGPT image generation, as an edit of the open-book source. Pillow was used to prepare its master, crop the `single-*` pieces and encode the WebPs (#363).

The M8 map marker glyphs ship in `client/assets/images/map/` (#350) and are credited in [`m8/README.md`](m8/README.md).

Rights source: [OpenAI Terms of Use, Ownership of content](https://openai.com/policies/terms-of-use/#content). As between the user and OpenAI, the user owns the generated output to the extent permitted by law. This records the source of the project's rights and does not designate the artwork CC0.
