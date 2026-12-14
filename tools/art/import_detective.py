"""Importa el arte de la detective desde el GIF original.

Quita el fondo morado, recorta, reduce a la escala del juego y arma un
sprite sheet horizontal con los cuadros únicos del GIF (en orden de aparición).

Uso: python import_detective.py [ruta.gif] [alto_en_px]
"""
import hashlib
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

from common import ROOT, save

SRC = ROOT / "tools/art/ref/detective_idle_suspiro.gif"
BG = np.array([44, 37, 68])  # morado del fondo del GIF
BG_TOLERANCE = 24
COLORS = 40


def unique_frames(path):
    gif = Image.open(path)
    seen, frames = set(), []
    for i in range(gif.n_frames):
        gif.seek(i)
        a = np.array(gif.convert("RGB")).astype(int)
        h = hashlib.md5(a.tobytes()).hexdigest()
        if h not in seen:
            seen.add(h)
            frames.append(a)
    return frames


def foreground(a):
    """Máscara del personaje: todo lo que no sea fondo conectado al borde.

    Solo se borra el fondo que toca el borde de la imagen: el traje tiene
    tonos parecidos al morado y borrar huecos internos lo agujerearía.
    """
    cand = np.abs(a - BG).sum(2) <= BG_TOLERANCE
    lab, _ = ndimage.label(cand)
    border = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    return ~np.isin(lab, list(border))


def main():
    path = sys.argv[1] if len(sys.argv) > 1 else SRC
    height = int(sys.argv[2]) if len(sys.argv) > 2 else 176
    frames = unique_frames(path)
    masks = [foreground(a) for a in frames]
    ys, xs = np.where(np.any(masks, 0))
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    width = round((x1 - x0) * height / (y1 - y0))

    small = []
    for a, m in zip(frames, masks):
        a, m = a[y0:y1, x0:x1], m[y0:y1, x0:x1]
        # se promedia solo el color del personaje para no ensuciar bordes con el fondo
        rgb = Image.fromarray((a * m[..., None]).astype(np.uint8))
        alpha = Image.fromarray((m * 255).astype(np.uint8))
        rgb_s = np.array(rgb.resize((width, height), Image.BOX)).astype(float)
        al_s = np.array(alpha.resize((width, height), Image.BOX)).astype(float)
        col = np.clip(rgb_s / np.maximum(al_s[..., None] / 255, 1e-3), 0, 255)
        small.append((col.astype(np.uint8), (al_s > 140) * 255))

    # paleta compartida para que todos los cuadros usen los mismos colores
    strip = Image.fromarray(np.concatenate([c for c, _ in small], 1))
    pal = strip.quantize(colors=COLORS, method=Image.Quantize.MEDIANCUT)
    sheet = Image.new("RGBA", (width * len(small), height), (0, 0, 0, 0))
    for i, (col, al) in enumerate(small):
        q = np.array(Image.fromarray(col).quantize(palette=pal, dither=Image.Dither.NONE).convert("RGB"))
        frame = np.dstack([q, al]).astype(np.uint8)
        sheet.alpha_composite(Image.fromarray(frame, "RGBA"), (i * width, 0))
    save(sheet, "detective_idle.png")
    print(f"{len(small)} cuadros de {width}x{height}")


if __name__ == "__main__":
    main()
