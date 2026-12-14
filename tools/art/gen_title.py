"""Título "CAN YOU NIoT?" pasado a pixel art desde la fuente original.

Se toma la imagen de referencia (letras negras sobre blanco), se reduce
por área a la escala del juego y se umbraliza. Así se respeta la forma
de cada letra sin redibujarla a mano.

Uso: python gen_title.py [ruta_referencia.png]
"""
import sys

import numpy as np
from PIL import Image

from common import C, CLEAR, ROOT, outline, save

REF = ROOT / "tools/art/ref/title_font_ref.png"

# Recortes en la imagen de referencia (x0, x1), letras entre y=21..93
SPANS = {"CAN YOU": (15, 514), "NIOT": (575, 792), "?": (798, 845)}
Y0, Y1 = 21, 94


def mask_from_ref(ref, span, height):
    x0, x1 = span
    crop = ref.crop((x0, Y0, x1, Y1))
    w = round(crop.width * height / crop.height)
    small = crop.resize((w, height), Image.BOX)
    return np.array(small) < 128


def mask_to_img(mask, color, pad=0):
    h, w = mask.shape
    img = Image.new("RGBA", (w + pad * 2, h + pad * 2), CLEAR)
    px = img.load()
    for y, x in zip(*np.nonzero(mask)):
        px[int(x) + pad, int(y) + pad] = color
    return img


def shadowed(mask, fill, edge, shadow, pad=3):
    """Letras con contorno de color y sombra dura hacia abajo."""
    body = mask_to_img(mask, fill, pad)
    outline(body, edge, diagonal=True)
    out = Image.new("RGBA", (body.width, body.height + 2), CLEAR)
    sil = Image.new("RGBA", body.size, shadow)
    sil.putalpha(body.getchannel("A"))
    out.alpha_composite(sil, (0, 2))
    out.alpha_composite(body, (0, 0))
    return out


def dilate(mask, r):
    out = mask.copy()
    for dy in range(-r, r + 1):
        for dx in range(-r, r + 1):
            if abs(dx) + abs(dy) <= r:
                out |= np.roll(np.roll(mask, dy, 0), dx, 1)
    return out


def erode(mask, r):
    return ~dilate(~mask, r)


def neon_sign(mask):
    """Letrero NIoT en 3 cuadros: encendido, apagado, con la O fallando."""
    pad_x, pad_y = 12, 7
    h, w = mask.shape
    pw, ph = w + pad_x * 2, h + pad_y * 2
    cable = 18  # cables que cuelgan desde arriba
    fw, fh = pw, ph + cable

    # columnas de la O (tercera letra con tinta) para el cuadro que falla
    cols = mask.any(0)
    letters, inside = [], False
    for x, v in enumerate(cols):
        if v and not inside:
            start, inside = x, True
        elif not v and inside:
            letters.append((start, x))
            inside = False
    if inside:
        letters.append((start, len(cols)))
    o_span = letters[3] if len(letters) >= 5 else letters[-2]  # N = 2 trazos

    big = np.zeros((ph, pw), bool)
    big[pad_y:pad_y + h, pad_x:pad_x + w] = mask
    glow = dilate(big, 2) & ~big
    core = erode(big, 2)

    def frame(state):
        img = Image.new("RGBA", (fw, fh), CLEAR)
        px = img.load()
        # cables
        for cx in (10, pw - 11):
            for y in range(cable):
                px[cx, y] = C["metal"]
        # placa
        for y in range(ph):
            for x in range(pw):
                edge = x in (0, pw - 1) or y in (0, ph - 1)
                inner = x in (1, pw - 2) or y in (1, ph - 2)
                px[x, y + cable] = C["metal"] if edge else (C["black"] if inner else C["noir"])
        for cx in (10, pw - 11):  # tornillos
            px[cx, cable + 3] = C["metal"]
        for y in range(ph):
            for x in range(pw):
                if not big[y, x] and not glow[y, x]:
                    continue
                lx = x - pad_x
                is_o = o_span[0] - 2 <= lx < o_span[1] + 2
                on = state == "on" or (state == "flicker" and not is_o)
                if big[y, x]:
                    if on:
                        px[x, y + cable] = C["ui_sel"] if core[y, x] else C["neon"]
                    else:
                        px[x, y + cable] = C["purple_shadow"] if core[y, x] else C["niot"]
                elif on and (x + y) % 2 == 0:
                    px[x, y + cable] = C["niot"]
        return img

    sheet = Image.new("RGBA", (fw * 3, fh), CLEAR)
    for i, st in enumerate(["on", "off", "flicker"]):
        sheet.alpha_composite(frame(st), (i * fw, 0))
    return sheet


def main():
    ref_path = sys.argv[1] if len(sys.argv) > 1 else REF
    ref = Image.open(ref_path).convert("L")
    save(shadowed(mask_from_ref(ref, SPANS["CAN YOU"], 44),
                  C["title"], C["niot"], C["black"]), "title_can_you.png")
    save(shadowed(mask_from_ref(ref, SPANS["?"], 112),
                  C["title"], C["niot"], C["black"]), "title_question.png")
    save(neon_sign(mask_from_ref(ref, SPANS["NIOT"], 40)), "title_neon_sign.png")


if __name__ == "__main__":
    main()
