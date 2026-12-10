"""Build the corrected M7 storybook sprites from the checked-in source pieces."""

from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageOps


ROOT = Path(__file__).resolve().parents[2]
BOOK = ROOT / "client/assets/images/book"


def feather_page_join(image: Image.Image, sides: tuple[str, ...], width: int = 5) -> Image.Image:
    """Fade only page-facing edges, leaving the desk-facing frame edge intact."""
    image = image.convert("RGBA")
    alpha = image.getchannel("A")
    mask = Image.new("L", image.size, 255)
    draw = ImageDraw.Draw(mask)
    w, h = image.size
    for side in sides:
        if side == "left":
            draw.rectangle((0, 0, width - 1, h), fill=0)
            for x in range(width):
                draw.line((x, 0, x, h), fill=int(255 * x / width))
        elif side == "right":
            draw.rectangle((w - width, 0, w - 1, h), fill=0)
            for x in range(width):
                draw.line((w - width + x, 0, w - width + x, h), fill=int(255 * (width - x) / width))
        elif side == "top":
            draw.rectangle((0, 0, w, width - 1), fill=0)
            for y in range(width):
                draw.line((0, y, w, y), fill=int(255 * y / width))
        elif side == "bottom":
            draw.rectangle((0, h - width, w, h - 1), fill=0)
            for y in range(width):
                draw.line((0, h - width + y, w, h - width + y), fill=int(255 * (width - y) / width))
    image.putalpha(ImageChops.multiply(alpha, mask))
    return image


def mirrored_tile(image: Image.Image, size: tuple[int, int]) -> Image.Image:
    """Repeat a texture with mirrored joins, avoiding hard tile seams."""
    tile = ImageOps.fit(image.convert("RGB"), (max(64, image.width), max(32, image.height)), centering=(0.5, 0.5))
    tile = tile.crop((0, max(1, tile.height // 8), tile.width, tile.height - max(1, tile.height // 8)))
    tile = tile.resize((tile.width, max(2, tile.height)), Image.Resampling.LANCZOS)
    result = Image.new("RGB", size)
    for row, y in enumerate(range(0, size[1], tile.height)):
        row_tile = tile if row % 2 == 0 else ImageOps.flip(tile)
        for col, x in enumerate(range(0, size[0], tile.width)):
            piece = row_tile if col % 2 == 0 else ImageOps.mirror(row_tile)
            result.paste(piece, (x, y))
    return result.crop((0, 0, *size)).convert("RGBA")


def closed_oxblood(cover: Image.Image, spine: Image.Image, page: Image.Image) -> Image.Image:
    """Compose a closed menu book: spine, page block, then the front cover."""
    cover = cover.convert("RGBA")
    canvas = Image.new("RGBA", (cover.width, cover.height), (0, 0, 0, 0))
    # A visible spine and page block sit behind the front cover.
    spine_block = ImageOps.fit(spine.convert("RGBA"), (38, cover.height), centering=(0.5, 0.5))
    page_block = ImageOps.fit(page.convert("RGBA"), (48, cover.height - 16), centering=(0.5, 0.5))
    canvas.alpha_composite(spine_block, (0, 0))
    canvas.alpha_composite(page_block, (28, 8))
    front = cover.resize((cover.width - 58, cover.height), Image.Resampling.LANCZOS)
    canvas.alpha_composite(front, (52, 0))
    return canvas


def main() -> None:
    source = BOOK
    # Base source dimensions are logical 1x; generate density variants from the output.
    desk = mirrored_tile(Image.open(source / "desk-walnut.webp"), (544, 192))
    closed = closed_oxblood(
        Image.open(source / "cover-oxblood.webp"),
        Image.open(source / "spine.webp"),
        Image.open(source / "page-fill.webp"),
    )
    corners = {
        "frame-nw": ("right", "bottom"),
        "frame-ne": ("left", "bottom"),
        "frame-sw": ("right", "top"),
        "frame-se": ("left", "top"),
    }
    corrected = {name: feather_page_join(Image.open(source / f"{name}.webp"), sides) for name, sides in corners.items()}
    corrected.update({"desk-walnut": desk, "cover-oxblood-closed": closed})
    for name, image in corrected.items():
        image.save(source / f"{name}.webp", "WEBP", quality=94, method=6)
    # Caps meet the page on their exposed side; fade the page-facing lower/upper edge.
    for name, side in (("spine-top", "bottom"), ("spine-bottom", "top")):
        feather_page_join(Image.open(source / f"{name}.webp"), (side,)).save(
            source / f"{name}.webp", "WEBP", quality=94, method=6
        )
    for scale, directory in ((2, source / "2.0x"), (3, source / "3.0x")):
        directory.mkdir(exist_ok=True)
        for name in ("desk-walnut", "cover-oxblood-closed", *corners, "spine-top", "spine-bottom"):
            image = Image.open(source / f"{name}.webp")
            image.resize((image.width * scale, image.height * scale), Image.Resampling.LANCZOS).save(
                directory / f"{name}.webp", "WEBP", quality=94, method=6
            )


if __name__ == "__main__":
    main()
