"""Prepare working masters in memory from the unchanged generated originals."""

import argparse
from pathlib import Path

from PIL import Image, ImageChops, ImageStat

from build_storybook_assets import SOURCE


def periodic(image, width=48, plateau=0):
    """Blend opposite boundaries to a shared edge profile in both axes."""
    for _ in range(2):
        w, h = image.size
        edge = Image.blend(image.crop((0, 0, 1, h)),
                           image.crop((w - 1, 0, w, h)), 0.5)
        for offset in range(width):
            weight = (1 - max(0, offset - plateau) / (width - plateau)) ** 2
            for x in (offset, w - 1 - offset):
                box = (x, 0, x + 1, h)
                image.paste(Image.blend(image.crop(box), edge, weight), box)
        image = image.transpose(Image.Transpose.TRANSPOSE)
    return image


def overlap_repeat(image, overlap=144):
    """Use overlapping source grain to maintain detail across each wrap."""
    for _ in range(2):
        width, height = image.size
        result = image.crop((overlap, 0, width, height))
        for offset in range(overlap):
            left = image.crop((offset, 0, offset + 1, height))
            right = image.crop((width - overlap + offset, 0,
                                width - overlap + offset + 1, height))
            ratio = offset / (overlap - 1)
            weight = ratio * ratio * (3 - 2 * ratio)
            result.paste(Image.blend(right, left, weight),
                         (width - 2 * overlap + offset, 0))
        image = result.transpose(Image.Transpose.TRANSPOSE)
    return image


MASTER_SIZES = {
    "desk-walnut": (2048, 2048),
    "paper-grain": (1024, 1024),
    "open-book": (3840, 2160),
    "closed-oxblood": (2160, 3160),
    "single-page": (702, 1017),
}

# The single-page source is padded with this much black on every side, so
# the crops at its outer edges stay inside the image, then scaled straight to
# 3x: one stitch period (78.2 source pixels) becomes 48 pixels, 16 logical.
SINGLE_PAGE_PAD = 60


def black_to_alpha(image, low=8, high=28):
    """Make the plain black background transparent, keeping soft edges."""
    image = image.convert("RGBA")
    channels = image.convert("RGB").split()
    brightest = ImageChops.lighter(ImageChops.lighter(channels[0], channels[1]),
                                   channels[2])
    span = high - low
    image.putalpha(brightest.point(
        lambda value: max(0, min(255, round(255 * (value - low) / span)))))
    return image


def prepare_master(name):
    """Return the working master for one generated source, without saving it."""
    size = MASTER_SIZES[name]
    with Image.open(SOURCE / f"{name}-source.png") as original:
        if name == "single-page":
            padded = Image.new("RGB", (original.width + 2 * SINGLE_PAGE_PAD,
                                       original.height + 2 * SINGLE_PAGE_PAD))
            padded.paste(original.convert("RGB"),
                         (SINGLE_PAGE_PAD, SINGLE_PAGE_PAD))
            image = black_to_alpha(padded.resize(size, Image.Resampling.LANCZOS))
        else:
            image = original.resize(size, Image.Resampling.LANCZOS)
    if name == "desk-walnut":
        # Remove broad horizontal lighting bands while retaining wood grain.
        gray = image.convert("L")
        target = ImageStat.Stat(gray).mean[0]
        for y in range(image.height):
            box = (0, y, image.width, y + 1)
            offset = (target - ImageStat.Stat(gray.crop(box)).mean[0]) * 0.82
            lookup = [max(0, min(255, round(value + offset))) for value in range(256)]
            image.paste(image.crop(box).point(lookup * 3), box)
        image = overlap_repeat(image).resize(size, Image.Resampling.LANCZOS)
        image = periodic(image, width=4)
    elif name == "paper-grain":
        # Blend overlapping real grain across each wrap, as for the desk: the
        # edge-profile blend smooths a band at the edges, which shows as a
        # cross once build_storybook_assets strengthens the grain.
        image = overlap_repeat(image.convert("RGB")).resize(
            size, Image.Resampling.LANCZOS)
        image = periodic(image, width=4)
    return image


def main():
    """Save the working masters to a directory for inspection; the build doesn't need them."""
    parser = argparse.ArgumentParser(description=main.__doc__)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)
    for name in MASTER_SIZES:
        prepare_master(name).save(args.output / f"{name}-master.png")


if __name__ == "__main__":
    main()
