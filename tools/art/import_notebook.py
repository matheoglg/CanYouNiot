"""Libreta grande: 8 cuadros (4 abriéndose + 4 abierta / pasando hoja).

La hoja original (1280x576, cuadros de 320x288) viene remuestreada. Se
recorta al rectángulo que comparten todos los cuadros y se escala x1.4 por
área (sin enfoque, para que no se vea borrosa ni con halos): la libreta
abierta mide unos 410x266 a 640x360 y sus renglones quedan cada ~13 px.

Salida: assets/sprites/gameplay/notebook_big.png (hframes = 8)
"""
import cv2
import numpy as np

from common import ROOT

SRC = ROOT / "tools/art/ref/gameplay/libreta.png"
OUT = ROOT / "assets/sprites/gameplay/notebook_big.png"
CROP = (11, 7, 308, 272)   # x0, y0, x1, y1 dentro de cada cuadro
SCALE = 1.4


def main():
    im = cv2.imread(str(SRC), cv2.IMREAD_UNCHANGED)
    out = []
    for r in range(2):
        for c in range(4):
            f = im[r * 288:(r + 1) * 288, c * 320:(c + 1) * 320]
            x0, y0, x1, y1 = CROP
            f = f[y0:y1, x0:x1]
            w, h = round((x1 - x0) * SCALE), round((y1 - y0) * SCALE)
            big = cv2.resize(f, (w, h), interpolation=cv2.INTER_AREA)
            big[:, :, 3] = np.where(big[:, :, 3] > 128, 255, 0)
            out.append(big)
    cv2.imwrite(str(OUT), np.hstack(out))
    print("ok", OUT, out[0].shape)


if __name__ == "__main__":
    main()
