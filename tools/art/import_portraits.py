"""Importa los retratos de diálogo (pixel art escalado x2, 256x256).

Recupera el tamaño original (128x128, un pixel por bloque de 2x2) y
recorta el centro al tamaño del marco de la caja de diálogo, sin reescalar.

Entrada: tools/art/ref/portraits/<Personaje>_<Expresion>.png
Salida:  assets/sprites/portraits/<personaje>_<expresion>.png  (minúsculas)
"""
import unicodedata

import numpy as np
from PIL import Image

from common import ROOT, save

SRC = ROOT / "tools/art/ref/portraits"
OUT = ROOT / "assets/sprites/portraits"
SCALE = 2          # escala del arte de referencia
SIZE = 108         # interior del marco del retrato
TOP = 6            # filas que se recortan arriba (el resto sale de abajo)


def slug(text):
    text = unicodedata.normalize("NFKD", text).encode("ascii", "ignore").decode()
    return text.lower()


def main():
    for path in sorted(SRC.glob("*.png")):
        big = np.array(Image.open(path).convert("RGB"))
        native = big[SCALE // 2::SCALE, SCALE // 2::SCALE]
        h, w, _ = native.shape
        x0 = (w - SIZE) // 2
        crop = native[TOP:TOP + SIZE, x0:x0 + SIZE]
        save(Image.fromarray(crop), slug(path.stem) + ".png", OUT)


if __name__ == "__main__":
    main()
