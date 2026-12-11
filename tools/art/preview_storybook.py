"""Compose 1× and 3× storybook review previews in a selected directory."""

import argparse
from pathlib import Path

from PIL import Image

from build_storybook_assets import OUTPUT


def previews(scale, output):
    directory = OUTPUT if scale == 1 else OUTPUT / "3.0x"

    def sprite(name):
        with Image.open(directory / f"{name}.webp") as image:
            return image.convert("RGBA")

    def tile(canvas, name, box):
        x, y, width, height = (value * scale for value in box)
        image = sprite(name)
        for top in range(0, height, image.height):
            for left in range(0, width, image.width):
                canvas.alpha_composite(
                    image.crop((0, 0, min(image.width, width - left),
                                min(image.height, height - top))),
                    (x + left, y + top),
                )

    def background(width, height):
        canvas = Image.new("RGBA", (width * scale, height * scale))
        tile(canvas, "desk-walnut", (0, 0, width, height))
        return canvas

    for name, width, height in (("spread", 1280, 720), ("portrait", 412, 915)):
        canvas = background(width, height)
        x, y, right, bottom = 18, 18, width - 18, height - 18
        portrait = name == "portrait"
        # Portrait draws the single-page frame (#363): its own pieces, the
        # spine as the book's left edge and no west edge or corners.
        piece = "single" if portrait else "frame"
        inner = x + (13 if portrait else 40)
        tile(canvas, "page-fill", (x + 8, y + 8, right - x - 16, bottom - y - 16))
        for suffix, top in (("north", y), ("south", bottom - 34)):
            tile(canvas, f"{piece}-{suffix}", (inner, top, right - 40 - inner, 34))
        for suffix, left in (("west", x), ("east", right - 40)):
            if portrait and suffix == "west":
                continue
            tile(canvas, f"{piece}-{suffix}", (left, y + 34, 40, bottom - y - 68))
            for vertical, top in (("n", y), ("s", bottom - 34)):
                tile(canvas, f"{piece}-{vertical}{suffix[0]}", (left, top, 40, 34))
        gutter = x if portrait else width // 2 - 13
        spine = "single-spine" if portrait else "spine"
        tile(canvas, spine, (gutter, y + 34, 26, bottom - y - 68))
        tile(canvas, f"{spine}-top", (gutter, y, 26, 34))
        tile(canvas, f"{spine}-bottom", (gutter, bottom - 34, 26, 34))
        canvas.convert("RGB").save(output / f"{name}-{scale}x.jpg", quality=94)

    canvas = background(1280, 720)
    for index, name in enumerate(("cover-oxblood-closed", "campaign-green",
                                  "campaign-brown")):
        book = sprite(name)
        book.thumbnail((360 * scale, 540 * scale), Image.Resampling.LANCZOS)
        canvas.alpha_composite(book, ((70 + 395 * index) * scale, 84 * scale))
    canvas.convert("RGB").save(output / f"menu-{scale}x.jpg", quality=94)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)
    for density in (1, 3):
        previews(density, args.output)
