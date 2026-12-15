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


def _is_glow(p):
    r, g, b, a = (int(v) for v in p)
    return a > 0 and r + g + b >= 120 and b > r + 25 and g > r + 5


def _dark(p):
    return p[3] > 0 and int(p[0]) + int(p[1]) + int(p[2]) < 120


def _most_common(pixels):
    vals, counts = np.unique(np.array(pixels).reshape(-1, 4), axis=0, return_counts=True)
    return vals[counts.argmax()]


# Borde izquierdo del hombro/brazo (x) por fila, relativo al borde de la tablet
SHOULDER_EDGE = {-12: 26, -11: 23, -10: 21, -9: 19, -8: 18,
                 -7: 17, -6: 17, -5: 17, -4: 17, -3: 17, -2: 17, -1: 17}


def fix_tablet(fr):
    """Corrige la tablet del arte original en un cuadro (82 px de ancho).

    El resplandor de la pantalla se veía como la cara de arriba de un cubo
    y tapaba el hombro izquierdo. Se borra ese resplandor, se dibuja el
    hombro y el brazo con el saco, y la tablet queda como un panel plano.
    """
    top = next(y for y in range(40, 64)
               if sum(_dark(fr[y, x]) for x in range(9, 22)) >= 9)  # borde superior
    outline = np.array([10, 8, 21, 255])
    suit = _most_common([fr[y, x] for y in range(top - 6, top + 8) for x in range(48, 60)
                         if _dark(fr[y, x])])
    lit = _most_common([fr[y, x] for y in range(top - 6, top + 8) for x in range(48, 60)
                        if fr[y, x][3] > 0 and not _dark(fr[y, x]) and not _is_glow(fr[y, x])])
    back = _most_common([fr[y, x] for y in range(top + 4, top + 16) for x in range(10, 22)
                         if _is_glow(fr[y, x])])
    # 1) resplandor sobre el hombro -> hombro y brazo con el saco
    for y in range(top - 16, top):
        edge = SHOULDER_EDGE.get(y - top)
        for x in range(0, 36):
            if not _is_glow(fr[y, x]):
                continue
            if edge is None or x < edge:
                fr[y, x] = (0, 0, 0, 0)
            elif x == edge:
                fr[y, x] = outline
            else:
                prev = y - 1 - top
                first_row = SHOULDER_EDGE.get(prev) is None or x < SHOULDER_EDGE[prev] + 1
                fr[y, x] = lit if first_row else suit
    # 2) dorso de la tablet de un solo tono (sin cara lateral clara)
    for y in range(top + 3, top + 20):
        for x in range(8, 32):
            if _is_glow(fr[y, x]):
                fr[y, x] = back
    return fr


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
        frame = fix_tablet(np.dstack([q, al]).astype(np.uint8))
        sheet.alpha_composite(Image.fromarray(frame, "RGBA"), (i * width, 0))
    save(sheet, "detective_idle.png")
    print(f"{len(small)} cuadros de {width}x{height}")


if __name__ == "__main__":
    main()
