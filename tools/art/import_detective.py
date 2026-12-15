"""Importa el arte de la detective desde el sprite sheet original.

El sheet trae 5 cuadros con fondo transparente. Se recorta cada cuadro, se
reduce a la escala del juego y se separa en dos capas:

- detective_idle.png  → el personaje (saco, camisa y tablet opacos)
- detective_light.png → la luz cian de la pantalla, semitransparente

En el arte original la luz está pintada encima como color sólido y tapa el
hombro izquierdo. Aquí se dibuja el hombro debajo y la luz se deja como una
capa aparte para que se vea como luz y no como un bloque.

Uso: python import_detective.py [ruta_sheet.png] [alto_en_px]
"""
import sys

import numpy as np
from PIL import Image

from common import ROOT, save

SRC = ROOT / "tools/art/ref/detective_sheet.png"
COLORS = 40
# Opacidad de la luz según su intensidad (tenue, media, fuerte)
LIGHT_ALPHA = {"t": 90, "c": 125, "C": 155}
# Borde exterior del brazo izquierdo (x) por fila, relativo al borde de la tablet
ARM_EDGE = {-14: 23, -13: 22, -12: 21, -11: 20, -10: 19, -9: 18, -8: 18,
            -7: 17, -6: 17, -5: 16, -4: 16, -3: 15, -2: 15, -1: 14}
SHIRT_X = (27, 44)  # columnas de la camisa (para quitarle el tinte azul)


def frames_from_sheet(sheet):
    """Separa los cuadros por las columnas vacías entre personajes."""
    alpha = np.array(sheet.getchannel("A")) > 0
    cols = alpha.any(0)
    rows = np.where(alpha.any(1))[0]
    spans, start = [], None
    for x, v in enumerate(cols):
        if v and start is None:
            start = x
        elif not v and start is not None:
            spans.append((start, x))
            start = None
    if start is not None:
        spans.append((start, len(cols)))
    width = max(b - a for a, b in spans)
    return [sheet.crop((a, rows.min(), a + width, rows.max() + 1)) for a, _ in spans]


def downscale(frame, height):
    f = np.array(frame).astype(float)
    a = f[..., 3:] / 255
    w = round(frame.width * height / frame.height)
    # se promedia solo el color del personaje para no ensuciar los bordes
    pm = np.array(Image.fromarray((f[..., :3] * a).astype(np.uint8)).resize((w, height), Image.BOX))
    al = np.array(Image.fromarray(f[..., 3].astype(np.uint8)).resize((w, height), Image.BOX)).astype(float)
    col = np.clip(pm / np.maximum(al[..., None] / 255, 1e-3), 0, 255)
    return np.dstack([col, (al > 128) * 255]).astype(np.uint8)


def kind(p):
    """Clasifica un pixel: luz (t/c/C), oscuro (#), camisa (W), otro (o)."""
    r, g, b, a = (int(v) for v in p)
    if a == 0:
        return "."
    if r + g + b < 120:
        return "#"
    if b > r + 25 and g > r + 5:
        return "C" if g + b > 300 else ("c" if g + b > 200 else "t")
    if r + g + b > 600:
        return "W"
    return "o"


def most_common(pixels):
    vals, counts = np.unique(np.array(pixels).reshape(-1, 4), axis=0, return_counts=True)
    return vals[counts.argmax()]


def split_light(fr):
    """Devuelve (base, luz) para un cuadro ya reducido y cuantizado."""
    h, w, _ = fr.shape
    base = fr.copy()
    light = np.zeros_like(fr)
    k = np.array([[kind(fr[y, x]) for x in range(w)] for y in range(h)])

    # borde superior de la tablet: primera fila con una línea oscura larga a la izquierda
    dark = (fr[..., :3].astype(int).sum(2) < 150) & (fr[..., 3] > 0)
    top = next(y for y in range(30, 80) if dark[y, 2:16].sum() >= 10)
    # borde derecho de la tablet (contorno oscuro) unas filas más abajo
    panel_right = next(x for x in range(10, 26) if dark[top + 3, x])

    suit = most_common([fr[y, x] for y in range(top, top + 20) for x in range(48, w)
                        if k[y, x] == "#"])
    shirt = most_common([fr[y, x] for y in range(top - 16, top + 18)
                         for x in range(*SHIRT_X) if k[y, x] == "W"])
    outline = np.array([10, 8, 21, 255])

    def to_light(y, x):
        light[y, x] = fr[y, x][:3].tolist() + [LIGHT_ALPHA.get(k[y, x], LIGHT_ALPHA["t"])]

    for y in range(max(0, top - 18), min(h, top + 19)):
        for x in range(0, SHIRT_X[1]):
            c = k[y, x]
            # la punta de la luz a veces queda en tonos grises: a la izquierda
            # del pelo, todo lo que hay sobre la tablet es luz
            tip = y < top and x < 20 and c not in ".#"
            if c not in "tcC" and not tip:
                continue
            if y < top and x < SHIRT_X[0]:
                # sobre la tablet: hombro y brazo debajo de la luz, o aire
                edge = ARM_EDGE.get(y - top)
                to_light(y, x)
                if edge is None or x < edge:
                    base[y, x] = (0, 0, 0, 0)
                else:
                    base[y, x] = outline if x == edge else suit
            elif y > top and x <= panel_right:
                continue  # la tablet en sí se queda como está
            elif y > top and x < SHIRT_X[0]:
                to_light(y, x)  # luz sobre el saco, al lado de la tablet
                base[y, x] = suit
            elif x >= SHIRT_X[0] and c == "C" and "W" in k[y, max(0, x - 1):x + 2]:
                to_light(y, x)  # camisa teñida de azul: camisa blanca + luz
                base[y, x] = shirt
    return base, light


def main():
    path = sys.argv[1] if len(sys.argv) > 1 else SRC
    height = int(sys.argv[2]) if len(sys.argv) > 2 else 176
    frames = [downscale(f, height) for f in frames_from_sheet(Image.open(path).convert("RGBA"))]
    fw = frames[0].shape[1]

    # paleta compartida para que todos los cuadros usen los mismos colores
    strip = Image.fromarray(np.concatenate([f[..., :3] for f in frames], 1))
    pal = strip.quantize(colors=COLORS, method=Image.Quantize.MEDIANCUT)
    sheet = Image.new("RGBA", (fw * len(frames), height), (0, 0, 0, 0))
    light_sheet = Image.new("RGBA", sheet.size, (0, 0, 0, 0))
    for i, f in enumerate(frames):
        q = np.array(Image.fromarray(f[..., :3]).quantize(palette=pal, dither=Image.Dither.NONE)
                     .convert("RGB"))
        base, light = split_light(np.dstack([q, f[..., 3]]).astype(np.uint8))
        sheet.alpha_composite(Image.fromarray(base, "RGBA"), (i * fw, 0))
        light_sheet.alpha_composite(Image.fromarray(light, "RGBA"), (i * fw, 0))
    save(sheet, "detective_idle.png")
    save(light_sheet, "detective_light.png")
    print(f"{len(frames)} cuadros de {fw}x{height}")


if __name__ == "__main__":
    main()
