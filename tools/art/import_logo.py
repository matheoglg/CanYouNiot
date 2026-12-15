"""Importa el logo de NIoT para la intro.

El PNG de referencia es pixel art escalado x12: se toma un pixel por bloque
para recuperar el tamaño original. También genera un resplandor morado
(dithering) para separar el logo del fondo negro.

Uso: python import_logo.py [ruta.png] [escala]
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

from common import C, ROOT, save

SRC = ROOT / "tools/art/ref/niot_logo_x12.png"
OUT = ROOT / "assets/sprites/intro"


def main():
    path = sys.argv[1] if len(sys.argv) > 1 else SRC
    k = int(sys.argv[2]) if len(sys.argv) > 2 else 12
    big = np.array(Image.open(path).convert("RGBA"))
    small = big[k // 2::k, k // 2::k]
    logo = Image.fromarray(small, "RGBA")
    logo = logo.crop(logo.getbbox())
    save(logo, "niot_logo.png", OUT)
    print("logo", logo.size)

    # resplandor: elipse con dithering más denso al centro
    w, h = 300, 270
    glow = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = glow.load()
    bayer = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]
    for y in range(h):
        for x in range(w):
            d = ((x - w / 2) / (w / 2)) ** 2 + ((y - h / 2) / (h / 2)) ** 2
            level = max(0.0, 1.0 - d) ** 1.5  # 1 al centro, 0 en el borde
            if level * 16 > bayer[y % 4][x % 4] + 0.5:
                px[x, y] = C["purple_shadow"] if level < 0.55 else C["horizon"]
    save(glow, "logo_glow.png", OUT)


if __name__ == "__main__":
    main()
