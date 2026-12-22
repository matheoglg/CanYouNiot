"""Importa las ilustraciones animadas de las escenas de historia.

La referencia es una tira horizontal de cuadros:
  - de 672x378: se recortan al centro a 640x360 (la resolución del juego)
    sin reescalar, para que los pixeles queden nítidos.
  - de otro tamaño 16:9 (p. ej. 512x288): se agrandan x4 con Scale2x, que
    mantiene limpias las diagonales, y se reducen por área a 640x360.

Entrada: tools/art/ref/scenes/Escena_<Nombre>.png
Salida:  assets/sprites/scenes/<nombre>.png  (cuadros de 640x360 en fila)
"""
import cv2
import numpy as np
from PIL import Image

from common import H, ROOT, W, save

SRC = ROOT / "tools/art/ref/scenes"
OUT = ROOT / "assets/sprites/scenes"
FRAME_W, FRAME_H = 672, 378


def scale2x(a):
    """Duplica el tamaño suavizando solo los escalones de las diagonales."""
    p = np.pad(a, ((1, 1), (1, 1), (0, 0)), "edge").astype(int)
    up, left, right, down = p[:-2, 1:-1], p[1:-1, :-2], p[1:-1, 2:], p[2:, 1:-1]

    def same(x, y):
        return (np.abs(x - y).sum(2) < 36)[..., None]

    edge = ~same(up, down) & ~same(left, right)
    out = np.repeat(np.repeat(a.astype(int), 2, 0), 2, 1)
    for y, x, v, h in ((0, 0, up, left), (0, 1, up, right), (1, 0, down, left), (1, 1, down, right)):
        out[y::2, x::2] = np.where(edge & same(h, v), h, a)
    return out.astype(np.uint8)


def fit(frame):
    big = scale2x(scale2x(np.array(frame)))
    out = cv2.resize(big, (W, H), interpolation=cv2.INTER_AREA)
    return Image.fromarray(cv2.addWeighted(out, 1.35, cv2.GaussianBlur(out, (0, 0), 0.8), -0.35, 0))


def main():
    for path in sorted(SRC.glob("Escena_*.png")):
        strip = Image.open(path).convert("RGB")
        native = strip.height == FRAME_H
        fw = FRAME_W if native else round(strip.height * 16 / 9)
        frames = strip.width // fw
        dx, dy = (FRAME_W - W) // 2, (FRAME_H - H) // 2
        sheet = Image.new("RGB", (W * frames, H))
        for i in range(frames):
            if not native:
                sheet.paste(fit(strip.crop((i * fw, 0, (i + 1) * fw, strip.height))), (i * W, 0))
                continue
            box = (i * FRAME_W + dx, dy, i * FRAME_W + dx + W, dy + H)
            sheet.paste(strip.crop(box), (i * W, 0))
        save(sheet, path.stem.removeprefix("Escena_").lower() + ".png", OUT)
        print(f"  {frames} cuadros")


if __name__ == "__main__":
    main()
