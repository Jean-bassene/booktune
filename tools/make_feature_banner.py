"""Genere la banniere Google Play 1024x500 de BookTune.

Composition 100% programmatique (Pillow) : degrade bleu nuit, halo, icone de
l'app, titre et accroche. Aucune dependance externe hors Pillow.
"""

from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

W, H = 1024, 500
ROOT = Path(__file__).resolve().parent.parent
ICON = ROOT / "assets" / "images" / "app_icon.png"
OUT = ROOT / "docs" / "store" / "feature-graphic-1024x500.png"

FONT_DIR = Path("C:/Windows/Fonts")
F_TITLE = FONT_DIR / "segoeuib.ttf"
F_BODY = FONT_DIR / "segoeui.ttf"
F_LIGHT = FONT_DIR / "segoeuisl.ttf"

NAVY = (6, 11, 24)
BLUE_DEEP = (15, 40, 82)
ACCENT = (74, 144, 255)
WHITE = (245, 248, 255)
MUTED = (150, 170, 199)
TAG = (203, 217, 242)


def diagonal_background() -> Image.Image:
    small = Image.new("RGB", (2, 2))
    small.putpixel((0, 0), (5, 9, 20))
    small.putpixel((1, 0), (9, 19, 40))
    small.putpixel((0, 1), (10, 22, 46))
    small.putpixel((1, 1), (18, 46, 92))
    return small.resize((W, H), Image.Resampling.BICUBIC)


def add_glow(bg: Image.Image, cx: int, cy: int, radius: int, color: tuple[int, int, int], strength: float) -> Image.Image:
    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).ellipse(
        (cx - radius, cy - radius, cx + radius, cy + radius), fill=255
    )
    mask = mask.filter(ImageFilter.GaussianBlur(radius * 0.55))
    mask = mask.point(lambda v: int(v * strength))
    layer = Image.new("RGB", (W, H), color)
    return Image.composite(layer, bg, mask)


def add_vignette(img: Image.Image) -> Image.Image:
    mask = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(mask)
    d.ellipse((-W * 0.35, -H * 0.55, W * 1.35, H * 1.55), fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(160))
    dark = Image.new("RGB", (W, H), (2, 5, 12))
    return Image.composite(img, dark, mask)


def rounded_mask(size: int, radius: int) -> Image.Image:
    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, size - 1, size - 1), radius=radius, fill=255)
    return mask


def sparkle(draw: ImageDraw.ImageDraw, cx: float, cy: float, r: float, fill) -> None:
    k = r * 0.16
    draw.polygon(
        [
            (cx, cy - r),
            (cx + k, cy - k),
            (cx + r, cy),
            (cx + k, cy + k),
            (cx, cy + r),
            (cx - k, cy + k),
            (cx - r, cy),
            (cx - k, cy - k),
        ],
        fill=fill,
    )


def tracked_text(draw: ImageDraw.ImageDraw, xy, text: str, font, fill, tracking: float) -> None:
    x, y = xy
    for ch in text:
        draw.text((x, y), ch, font=font, fill=fill)
        x += draw.textlength(ch, font=font) + tracking


def main() -> None:
    bg = diagonal_background()
    bg = add_glow(bg, 800, 240, 300, (28, 92, 210), 0.75)
    bg = add_glow(bg, 120, 420, 260, (20, 60, 150), 0.45)
    bg = add_vignette(bg)

    # Petites etoiles discretes
    stars = Image.new("RGB", (W, H), (0, 0, 0))
    sd = ImageDraw.Draw(stars)
    for cx, cy, r in [(640, 70, 5), (700, 400, 4), (930, 80, 6), (600, 300, 3), (960, 350, 4)]:
        sparkle(sd, cx, cy, r, (140, 190, 255))
    stars = stars.filter(ImageFilter.GaussianBlur(0.6))
    bg = ImageChops.add(bg, stars)

    # Icone de l'app avec ombre et liseré
    size, radius = 300, 66
    x, y = 672, 100
    icon = Image.open(ICON).convert("RGB").resize((size, size), Image.Resampling.LANCZOS)

    shadow = Image.new("L", (W, H), 0)
    ImageDraw.Draw(shadow).rounded_rectangle(
        (x + 6, y + 18, x + size + 6, y + size + 18), radius=radius, fill=170
    )
    shadow = shadow.filter(ImageFilter.GaussianBlur(30))
    bg.paste((0, 0, 0), (0, 0), shadow)

    # Halo bleu derriere l'icone
    halo = Image.new("L", (W, H), 0)
    ImageDraw.Draw(halo).rounded_rectangle(
        (x - 10, y - 10, x + size + 10, y + size + 10), radius=radius + 10, fill=255
    )
    halo = halo.filter(ImageFilter.GaussianBlur(26)).point(lambda v: int(v * 0.5))
    bg.paste((46, 118, 255), (0, 0), halo)

    bg.paste(icon, (x, y), rounded_mask(size, radius))
    ImageDraw.Draw(bg).rounded_rectangle(
        (x, y, x + size - 1, y + size - 1), radius=radius, outline=(120, 182, 255), width=2
    )

    draw = ImageDraw.Draw(bg)

    # Bloc texte
    left = 64
    ImageDraw.Draw(bg).rectangle((left, 140, left + 46, 144), fill=ACCENT)

    f_label = ImageFont.truetype(str(F_LIGHT), 18)
    tracked_text(draw, (left, 160), "LECTEUR DE LIVRES AUDIO", f_label, (120, 168, 255), 3.2)

    f_title = ImageFont.truetype(str(F_TITLE), 92)
    book_w = draw.textlength("Book", font=f_title)
    draw.text((left, 190), "Book", font=f_title, fill=WHITE)
    draw.text((left + book_w, 190), "Tune", font=f_title, fill=(90, 162, 255))

    f_tag = ImageFont.truetype(str(F_BODY), 31)
    draw.text((left, 312), "Vos livres audio, autrement.", font=f_tag, fill=TAG)

    f_feat = ImageFont.truetype(str(F_BODY), 19)
    draw.text(
        (left, 372),
        "Import local  ·  15 000 classiques LibriVox  ·  Ambiances",
        font=f_feat,
        fill=MUTED,
    )

    bg.save(OUT, format="PNG", optimize=True)
    print(f"OK {OUT} {bg.size[0]}x{bg.size[1]}")


if __name__ == "__main__":
    main()
