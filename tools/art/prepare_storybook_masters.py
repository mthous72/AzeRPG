"""Prepare working masters while preserving the generated originals."""

from PIL import Image, ImageStat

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


def main():
    for name, size in {
        "desk-walnut": (2048, 2048),
        "paper-grain": (1024, 1024),
        "open-book": (3840, 2160),
        "closed-oxblood": (2160, 3160),
    }.items():
        with Image.open(SOURCE / f"{name}-source.png") as original:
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
        if name == "desk-walnut":
            image = overlap_repeat(image).resize(size, Image.Resampling.LANCZOS)
            image = periodic(image, width=4)
        elif name == "paper-grain":
            image = periodic(image.convert("RGB"))
        image.save(SOURCE / f"{name}-master.png")


if __name__ == "__main__":
    main()
