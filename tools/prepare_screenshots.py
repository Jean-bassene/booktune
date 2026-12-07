"""Normalise des captures Android pour Google Play.

Contraintes Play verifiees ici :
  - PNG 24 bits sans transparence (ou JPEG) ;
  - cote le plus court >= 320 px, le plus long <= 3840 px ;
  - rapport d'aspect maximum 2:1 (portrait comme paysage).

Les captures de telephone recentes (ex. 1080x2400, ratio 2,22:1) depassent la
limite : on ajoute des bandes laterales de la couleur de fond de l'app, ce qui
conserve toute l'interface.

Usage :
    python tools/prepare_screenshots.py [dossier_entree] [dossier_sortie]
"""

from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image

MIN_SIDE = 320
MAX_SIDE = 3840
MAX_RATIO = 2.0
EXTS = {".png", ".jpg", ".jpeg", ".webp"}


def edge_color(img: Image.Image) -> tuple[int, int, int]:
    """Couleur de fond estimee a partir des coins (evite les bandes grises)."""
    w, h = img.size
    pts = [(2, 2), (w - 3, 2), (2, h - 3), (w - 3, h - 3)]
    samples = [img.getpixel(p) for p in pts]
    return tuple(sum(c[i] for c in samples) // len(samples) for i in range(3))


def normalize(src: Path, dst: Path) -> tuple[int, int, int, int]:
    img = Image.open(src).convert("RGB")
    orig_w, orig_h = img.size
    w, h = img.size

    # 1. Rapport d'aspect : on complete le cote manquant, sans rogner l'UI.
    if h / w > MAX_RATIO:
        new_w = round(h / MAX_RATIO)
        canvas = Image.new("RGB", (new_w, h), edge_color(img))
        canvas.paste(img, ((new_w - w) // 2, 0))
        img = canvas
    elif w / h > MAX_RATIO:
        new_h = round(w / MAX_RATIO)
        canvas = Image.new("RGB", (w, new_h), edge_color(img))
        canvas.paste(img, (0, (new_h - h) // 2))
        img = canvas

    # 2. Bornes de taille.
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
    root = Path(__file__).resolve().parent.parent
    src_dir = Path(sys.argv[1]) if len(sys.argv) > 1 else root / "docs" / "store" / "screenshots" / "raw"
    dst_dir = Path(sys.argv[2]) if len(sys.argv) > 2 else root / "docs" / "store" / "screenshots"

    files = sorted(p for p in src_dir.iterdir() if p.suffix.lower() in EXTS)
    if not files:
        print(f"Aucune image dans {src_dir}")
        return

    for index, src in enumerate(files, start=1):
        stem = src.stem
        parts = stem.split("_", 1)
        if len(parts) == 2 and parts[0].isdigit():
            name = parts[1]
        else:
            name = stem
        dst = dst_dir / f"{index:02d}-{name}.png"
        out_w, out_h, in_w, in_h = normalize(src, dst)
        print(f"{src.name}: {in_w}x{in_h} -> {out_w}x{out_h}  {dst.name}")

    print(f"\n{len(files)} capture(s) traitee(s) dans {dst_dir}")


if __name__ == "__main__":
    main()
