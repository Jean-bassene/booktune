"""Normalise des captures Android pour Google Play.

Contraintes Play verifiees ici :
  - PNG 24 bits sans transparence (ou JPEG 32 bits sans alpha) ;
  - cote le plus court >= 320 px, le plus long <= 3840 px ;
  - rapport d'aspect maximum 2:1 (portrait comme paysage).

Les captures d'un telephone 20:9 (ex. 1080x2418, ratio 2,24:1) depassent la
limite. On complete donc les cotes par replication du bord : sur un degrade
vertical, la bande ajoutee est invisible (aucune couture, contrairement a un
remplissage par une couleur moyenne).

La barre d'etat Android (heure, batterie, reseau) est rognee par defaut :
elle n'apporte rien a la fiche Play et varie d'une capture a l'autre.

Usage :
    python tools/prepare_screenshots.py [dossier_entree] [dossier_sortie]
    python tools/prepare_screenshots.py --no-crop   # garde la barre d'etat
"""

from __future__ import annotations

import math
import sys
from pathlib import Path

from PIL import Image

MIN_SIDE = 320
MAX_SIDE = 3840
MAX_RATIO = 2.0
CROP_TOP = 100  # hauteur de la barre d'etat Honor en 1080 px de large
EXTS = {".png", ".jpg", ".jpeg", ".webp"}


def pad_to_ratio(img: Image.Image) -> Image.Image:
    """Complete le cote manquant en etirant la colonne de bord (sans couture)."""
    w, h = img.size
    if h / w <= MAX_RATIO:
        return img

    target_w = math.ceil(h / MAX_RATIO)
    left = (target_w - w) // 2
    right = target_w - w - left
    if left <= 0 and right <= 0:
        return img

    canvas = Image.new("RGB", (target_w, h))
    if left > 0:
        canvas.paste(img.crop((0, 0, 1, h)).resize((left, h), Image.Resampling.NEAREST), (0, 0))
    canvas.paste(img, (left, 0))
    if right > 0:
        canvas.paste(
            img.crop((w - 1, 0, w, h)).resize((right, h), Image.Resampling.NEAREST),
            (left + w, 0),
        )
    return canvas


def normalize(src: Path, dst: Path, crop_top: int) -> tuple[int, int, int, int]:
    img = Image.open(src).convert("RGB")
    orig_w, orig_h = img.size

    if crop_top and orig_h > crop_top * 3:
        img = img.crop((0, crop_top, orig_w, orig_h))

    img = pad_to_ratio(img)

    # Bornes de taille imposees par Play.
    w, h = img.size
    longest = max(w, h)
    if longest > MAX_SIDE:
        scale = MAX_SIDE / longest
        img = img.resize((round(w * scale), round(h * scale)), Image.Resampling.LANCZOS)
    w, h = img.size
    shortest = min(w, h)
    if shortest < MIN_SIDE:
        scale = MIN_SIDE / shortest
        img = img.resize((round(w * scale), round(h * scale)), Image.Resampling.LANCZOS)

    dst.parent.mkdir(parents=True, exist_ok=True)
    img.save(dst, format="PNG", optimize=True)
    return img.size[0], img.size[1], orig_w, orig_h


def main() -> None:
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    crop_top = 0 if "--no-crop" in sys.argv else CROP_TOP

    root = Path(__file__).resolve().parent.parent
    src_dir = Path(args[0]) if args else root / "docs" / "store" / "screenshots" / "raw"
    dst_dir = Path(args[1]) if len(args) > 1 else root / "docs" / "store" / "screenshots"

    files = sorted(p for p in src_dir.iterdir() if p.suffix.lower() in EXTS)
    if not files:
        print(f"Aucune image dans {src_dir}")
        return

    for index, src in enumerate(files, start=1):
        stem = src.stem
        parts = stem.split("_", 1)
        name = parts[1] if len(parts) == 2 and parts[0].isdigit() else stem
        dst = dst_dir / f"{index:02d}-{name}.png"
        out_w, out_h, in_w, in_h = normalize(src, dst, crop_top)
        ratio = out_h / out_w
        print(f"{src.name}: {in_w}x{in_h} -> {out_w}x{out_h} (ratio {ratio:.2f})  {dst.name}")

    print(f"\n{len(files)} capture(s) traitee(s) dans {dst_dir}")


if __name__ == "__main__":
    main()
