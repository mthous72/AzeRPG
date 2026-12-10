"""Render a 3×3 repeat and report RGB deltas on each wrap boundary."""

import argparse
from pathlib import Path

from PIL import Image, ImageChops, ImageStat


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("preview", type=Path)
    args = parser.parse_args()
    with Image.open(args.source) as source:
        tile = source.convert("RGB")
    width, height = tile.size
    preview = Image.new("RGB", (3 * width, 3 * height))
    for row in range(3):
        for column in range(3):
            preview.paste(tile, (column * width, row * height))
    preview.save(args.preview)

    def mean_delta(first, second):
        diff = ImageChops.difference(tile.crop(first), tile.crop(second))
        return sum(ImageStat.Stat(diff).mean) / 3

    horizontal = (
        mean_delta((0, 0, 1, height), (width - 1, 0, width, height)),
        mean_delta((0, 0, width - 1, height), (1, 0, width, height)),
    )
    vertical = (
        mean_delta((0, 0, width, 1), (0, height - 1, width, height)),
        mean_delta((0, 0, width, height - 1), (0, 1, width, height)),
    )
    print(f"{args.source.name}: {width}×{height}")
    for axis, (join, interior) in (("horizontal", horizontal), ("vertical", vertical)):
        print(f"{axis} mean RGB delta: join {join:.2f}, interior {interior:.2f}")
    return int(any(join > interior for join, interior in (horizontal, vertical)))


if __name__ == "__main__":
    raise SystemExit(main())
