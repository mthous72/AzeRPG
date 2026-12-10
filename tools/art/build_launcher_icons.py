"""Build the Android launcher icons and the Play store icon (requires Pillow).

The artwork is the alpha bounding box of an RGBA source image. The default source is the
closed oxblood book, a placeholder until real icon art arrives with M7 art polish (#251, #363).
Writes, under client/android/app/src/main/res/:

- mipmap-*/ic_launcher.png: the legacy icon (Android 7), a parchment rounded square with the
  artwork centred at 80% of its height.
- mipmap-*/ic_launcher_foreground.png: the adaptive foreground (Android 8 and later),
  transparent, with the artwork at 50% of its height so it stays inside the 66 dp safe zone.
  The background is the colour ic_launcher_background in res/values/colors.xml.

and docs/art/icon/play-store-icon-512.png, opaque parchment with the artwork at 80% height.

Run from anywhere: python tools/art/build_launcher_icons.py [--source PNG] [--background HEX]
"""

import argparse
from pathlib import Path

from PIL import Image, ImageColor, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
RES = ROOT / "client/android/app/src/main/res"
STORE_ICON = ROOT / "docs/art/icon/play-store-icon-512.png"
DEFAULT_SOURCE = ROOT / "docs/art/source/closed-oxblood-source.png"
# The theme's secondaryContainer parchment (client/lib/theme/storybook_theme.dart).
DEFAULT_BACKGROUND = "#E6CFA4"
DENSITIES = ("mdpi", "hdpi", "xhdpi", "xxhdpi", "xxxhdpi")
LEGACY_SIZES = dict(zip(DENSITIES, (48, 72, 96, 144, 192)))
FOREGROUND_SIZES = dict(zip(DENSITIES, (108, 162, 216, 324, 432)))
STORE_SIZE = 512
# Artwork height as a fraction of the icon's side.
LEGACY_ART = 0.8
FOREGROUND_ART = 0.5
STORE_ART = 0.8
# Legacy icon corner radius as a fraction of the side.
CORNER = 0.125


def read_artwork(path):
    image = Image.open(path).convert("RGBA")
    box = image.getchannel("A").getbbox()
    if box is None:
        raise ValueError(f"{path} is fully transparent")
    return image.crop(box)


def place(artwork, side, fraction, background):
    """The artwork centred on a side x side canvas, its height `fraction` of the side."""
    height = round(side * fraction)
    width = round(artwork.width * height / artwork.height)
    if width > side:
        width = side
        height = round(artwork.height * width / artwork.width)
    art = artwork.resize((width, height), Image.Resampling.LANCZOS)
    canvas = Image.new("RGBA", (side, side), background)
    canvas.alpha_composite(art, ((side - width) // 2, (side - height) // 2))
    return canvas


def rounded(image, radius):
    mask = Image.new("L", image.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        (0, 0, image.width - 1, image.height - 1), radius=radius, fill=255)
    result = image.copy()
    result.putalpha(Image.composite(image.getchannel("A"), mask, mask))
    return result


def save(image, path, size):
    path.parent.mkdir(parents=True, exist_ok=True)
    image.save(path, optimize=True)
    with Image.open(path) as written:
        if written.size != (size, size):
            raise ValueError(f"{path} is {written.size}, expected {(size, size)}")


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--source", type=Path, default=DEFAULT_SOURCE,
                        help="RGBA artwork; its alpha bounding box is used")
    parser.add_argument("--background", default=DEFAULT_BACKGROUND,
                        help="background colour; keep res/values/colors.xml in step")
    args = parser.parse_args()

    artwork = read_artwork(args.source)
    parchment = ImageColor.getcolor(args.background, "RGBA")
    transparent = (0, 0, 0, 0)

    for density in DENSITIES:
        folder = RES / f"mipmap-{density}"
        side = LEGACY_SIZES[density]
        legacy = rounded(place(artwork, side, LEGACY_ART, parchment), round(side * CORNER))
        save(legacy, folder / "ic_launcher.png", side)
        side = FOREGROUND_SIZES[density]
        save(place(artwork, side, FOREGROUND_ART, transparent),
             folder / "ic_launcher_foreground.png", side)

    store = place(artwork, STORE_SIZE, STORE_ART, parchment).convert("RGB")
    save(store, STORE_ICON, STORE_SIZE)
    print(f"Wrote {len(DENSITIES) * 2} launcher icons and {STORE_ICON.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
