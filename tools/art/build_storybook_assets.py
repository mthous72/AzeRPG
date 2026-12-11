"""Build the M7 runtime WebPs from the generated PNG sources (requires Pillow)."""

import json
from pathlib import Path

from PIL import Image, ImageChops, ImageStat

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "docs/art/source"
OUTPUT = ROOT / "client/assets/images/book"
SOURCE_DIMENSIONS = {
    "desk-walnut": (2048, 2048),
    "paper-grain": (1024, 1024),
    "open-book": (3840, 2160),
}
SIZES = {
    **dict.fromkeys(("frame-nw", "frame-ne", "frame-sw", "frame-se"), (40, 34)),
    **dict.fromkeys(("frame-north", "frame-south"), (64, 34)),
    **dict.fromkeys(("frame-west", "frame-east"), (40, 64)),
    **dict.fromkeys(("spine-top", "spine-bottom"), (26, 34)),
    "spine": (26, 35),
}
# The portrait frame, cut from the single-page source (#363). Its master is
# already at 3x, so these slices are 3x pixels.
SINGLE_SIZES = {
    **dict.fromkeys(("single-ne", "single-se"), (40, 34)),
    **dict.fromkeys(("single-north", "single-south"), (64, 34)),
    "single-east": (40, 64),
    **dict.fromkeys(("single-spine-top", "single-spine-bottom"), (26, 34)),
    "single-spine": (26, 16),
}


def read(name):
    from prepare_storybook_masters import prepare_master

    with prepare_master(name) as image:
        expected = SOURCE_DIMENSIONS.get(name)
        if expected is not None and image.size != expected:
            raise ValueError(f"{name} source must be {expected}, got {image.size}")
        if name == "closed-oxblood" and image.width != 2160:
            raise ValueError("Closed oxblood source must be 2160 pixels wide")
        return image.convert("RGBA")


def verify_repeat(image):
    width, height = image.size

    def delta(first, second):
        difference = ImageChops.difference(image.crop(first), image.crop(second))
        return sum(ImageStat.Stat(difference).mean) / len(image.getbands())

    comparisons = (
        ((0, 0, 1, height), (width - 1, 0, width, height),
         (0, 0, width - 1, height), (1, 0, width, height)),
        ((0, 0, width, 1), (0, height - 1, width, height),
         (0, 0, width, height - 1), (0, 1, width, height)),
    )
    for first, last, before, after in comparisons:
        seam, interior = delta(first, last), delta(before, after)
        if seam > interior:
            raise ValueError(f"Desk seam delta {seam:.2f} exceeds interior {interior:.2f}")


def shrink(image, size):
    if any(actual < target for actual, target in zip(image.size, size)):
        raise ValueError(f"Cannot downscale {image.size} to {size}")
    return image.resize(size, Image.Resampling.LANCZOS)


def cut(image, box):
    left, top, right, bottom = box
    if not (0 <= left < right <= image.width and 0 <= top < bottom <= image.height):
        raise ValueError(f"Crop {box} is outside {image.size}")
    return image.crop(box)


def match_end(image, profile, side, length=18):
    """Transition to the adjoining piece's cross-section without fading alpha."""
    if side in ("top", "bottom"):
        return match_end(image.transpose(Image.Transpose.TRANSPOSE),
                         profile.transpose(Image.Transpose.TRANSPOSE),
                         "left" if side == "top" else "right", length).transpose(
                             Image.Transpose.TRANSPOSE)
    result = image.copy()
    for offset in range(length):
        x = offset if side == "left" else image.width - 1 - offset
        box = (x, 0, x + 1, image.height)
        result.paste(Image.blend(image.crop(box), profile,
                                 (1 - offset / length) ** 2), box)
    return result


def page_fade(image, sides):
    """Blend the inner parchment band into the independently tiled page."""
    width, height = image.size
    weights = {
        "left": lambda x, y: x,
        "right": lambda x, y: width - 1 - x,
        "top": lambda x, y: y,
        "bottom": lambda x, y: height - 1 - y,
    }
    alpha = image.getchannel("A")
    mask = Image.new("L", image.size)
    mask.putdata([
        round(255 * min(1, max(weights[side](x, y) for side in sides) / 24))
        for y in range(height) for x in range(width)
    ])
    image.putalpha(ImageChops.multiply(alpha, mask))
    return image


def normalize_frame(pieces):
    for name in ("frame-north", "frame-south", "frame-west", "frame-east", "spine"):
        image = pieces[name]
        vertical = name in ("frame-west", "frame-east", "spine")
        start, end = ("top", "bottom") if vertical else ("left", "right")
        w, h = image.size
        profile = image.crop((0, 0, w, 1) if vertical else (0, 0, 1, h))
        pieces[name] = match_end(image, profile, end)

    for corner, horizontal, vertical, x_side, y_side in (
        ("nw", "north", "west", "right", "bottom"),
        ("ne", "north", "east", "left", "bottom"),
        ("sw", "south", "west", "right", "top"),
        ("se", "south", "east", "left", "top"),
    ):
        image = pieces[f"frame-{corner}"]
        profile = pieces[f"frame-{horizontal}"].crop((0, 0, 1, image.height))
        image = match_end(image, profile, x_side)
        profile = pieces[f"frame-{vertical}"].crop((0, 0, image.width, 1))
        image = match_end(image, profile, y_side)
        pieces[f"frame-{corner}"] = page_fade(image, (x_side, y_side))
    for name, side in (("north", "bottom"), ("south", "top"),
                       ("west", "right"), ("east", "left")):
        pieces[f"frame-{name}"] = page_fade(pieces[f"frame-{name}"], (side,))
    spine = pieces["spine"]
    profile = spine.crop((0, 0, spine.width, 1))
    for name, side in (("spine-top", "bottom"), ("spine-bottom", "top")):
        pieces[name] = match_end(pieces[name], profile, side)
    for name in ("spine", "spine-top", "spine-bottom"):
        # The gutter is surrounded by parchment, so both side boundaries fade.
        pieces[name] = page_fade(page_fade(pieces[name], ("left",)), ("right",))


# How much page-fill's grain is strengthened. The generated paper's grain is
# fine and faint, so it all but vanishes when shrunk to the tile (#363).
PAPER_GRAIN_STRENGTH = 2.5


def strengthen_grain(image, strength):
    """Scale each pixel's difference from the mean colour by strength."""
    mean = tuple(round(value) for value in ImageStat.Stat(image).mean)
    return Image.blend(Image.new(image.mode, image.size, mean), image, strength)


def normalize_single(pieces):
    """Like normalize_frame, for the portrait frame: one spine at the left
    edge, whose outer side is the book's edge and so does not fade."""
    for name, vertical in (("single-north", False), ("single-south", False),
                           ("single-east", True), ("single-spine", True)):
        image = pieces[name]
        w, h = image.size
        profile = image.crop((0, 0, w, 1) if vertical else (0, 0, 1, h))
        pieces[name] = match_end(image, profile,
                                 "bottom" if vertical else "right")
    for corner, horizontal, y_side in (("ne", "north", "bottom"),
                                       ("se", "south", "top")):
        image = pieces[f"single-{corner}"]
        profile = pieces[f"single-{horizontal}"].crop((0, 0, 1, image.height))
        image = match_end(image, profile, "left")
        profile = pieces["single-east"].crop((0, 0, image.width, 1))
        image = match_end(image, profile, y_side)
        pieces[f"single-{corner}"] = page_fade(image, ("left", y_side))
    for name, side in (("north", "bottom"), ("south", "top"), ("east", "left")):
        pieces[f"single-{name}"] = page_fade(pieces[f"single-{name}"], (side,))
    spine = pieces["single-spine"]
    profile = spine.crop((0, 0, spine.width, 1))
    for name, side in (("single-spine-top", "bottom"),
                       ("single-spine-bottom", "top")):
        pieces[name] = match_end(pieces[name], profile, side)
    for name in ("single-spine", "single-spine-top", "single-spine-bottom"):
        pieces[name] = page_fade(pieces[name], ("right",))


def main():
    from prepare_storybook_masters import periodic

    desk = read("desk-walnut").convert("RGB")
    verify_repeat(desk)
    slices = json.loads((SOURCE / "slices.json").read_text(encoding="utf-8"))
    spread = read("open-book")
    closed = read("closed-oxblood")
    pieces = {
        name: (cut(spread, slices[name]), size) for name, size in SIZES.items()
    }
    pieces.update({
        "desk-walnut": (desk, (512, 512)),
        "page-fill": (read("paper-grain").convert("RGB"), (256, 256)),
        "cover-oxblood": (cut(closed, slices["cover-oxblood"]), (360, 495)),
        "cover-oxblood-closed": (closed, (360, round(360 * closed.height / closed.width))),
    })
    full_pieces = {
        name: shrink(source, (3 * width, 3 * height))
        for name, (source, (width, height)) in pieces.items()
    }
    normalize_frame(full_pieces)
    full_pieces["page-fill"] = strengthen_grain(full_pieces["page-fill"],
                                                PAPER_GRAIN_STRENGTH)
    single = read("single-page")
    single_pieces = {
        name: shrink(cut(single, slices[name]), (3 * width, 3 * height))
        for name, (width, height) in SINGLE_SIZES.items()
    }
    normalize_single(single_pieces)
    full_pieces.update(single_pieces)
    pieces.update({name: (None, size) for name, size in SINGLE_SIZES.items()})
    for name, full in full_pieces.items():
        width, height = pieces[name][1]
        for scale, directory in ((3, OUTPUT / "3.0x"), (2, OUTPUT / "2.0x"), (1, OUTPUT)):
            directory.mkdir(parents=True, exist_ok=True)
            image = full if scale == 3 else shrink(full, (width * scale, height * scale))
            destination = directory / f"{name}.webp"
            if name == "desk-walnut":
                image = periodic(image, width=4).quantize(
                    colors=12, dither=Image.Dither.NONE
                ).convert("RGB")
                image.save(destination, lossless=True, method=6)
                with Image.open(destination) as encoded:
                    verify_repeat(encoded.convert("RGB"))
            else:
                image.save(destination, quality=77, method=4)


if __name__ == "__main__":
    main()
