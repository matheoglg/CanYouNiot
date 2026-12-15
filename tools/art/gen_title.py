"""Título "CAN YOU NIoT?" pasado a pixel art desde la fuente original.

Se toma la imagen de referencia (letras negras sobre blanco), se reduce
por área a la escala del juego y se umbraliza. Así se respeta la forma
de cada letra sin redibujarla a mano.

Uso: python gen_title.py [ruta_referencia.png]
"""
import sys

import numpy as np
from PIL import Image, ImageDraw

from common import C, CLEAR, ROOT, outline, save

REF = ROOT / "tools/art/ref/title_font_ref.png"

# Recortes en la imagen de referencia (x0, x1), letras entre y=21..93
SPANS = {"CAN YOU": (15, 514), "NIOT": (575, 792), "?": (798, 845),
         "N": (575, 638), "I": (646, 662), "O": (670, 745), "T": (747, 792)}
STROKE = 15 / 73   # grosor del trazo respecto al alto de la letra en la fuente
GAP = 9 / 73       # separación entre letras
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


def lowercase_o(height):
    """'o' minúscula: anillo con el mismo grosor de trazo que las mayúsculas."""
    d = round(height * 0.66)
    t = round(height * STROKE)
    ss = 8  # se dibuja grande y se reduce para que el círculo quede parejo
    img = Image.new("L", (d * ss, d * ss), 0)
    dr = ImageDraw.Draw(img)
    dr.ellipse([0, 0, d * ss - 1, d * ss - 1], fill=255)
    dr.ellipse([t * ss, t * ss, (d - t) * ss - 1, (d - t) * ss - 1], fill=0)
    ring = np.array(img.resize((d, d), Image.BOX)) >= 128
    out = np.zeros((height, d), bool)
    out[height - d:, :] = ring  # apoyada en la línea base
    return out


def t_with_right_arm(mask):
    """La T de la fuente solo tiene brazo izquierdo: se le agrega uno derecho
    de la mitad de largo, a la misma altura."""
    h, w = mask.shape
    bar_rows = [y for y in range(h) if mask[y].sum() > w * 0.6]
    stem_cols = [x for x in range(w) if mask[:, x].sum() > h * 0.8]
    left_arm = min(stem_cols)
    extra = max(1, round(left_arm / 2))
    out = np.zeros((h, w + extra), bool)
    out[:, :w] = mask
    for y in bar_rows:
        out[y, w:] = True
    return out


def niot_mask(ref, height):
    """Arma "NIoT" letra por letra. Devuelve la máscara y el rango x de la o."""
    gap = round(height * GAP)
    parts = [mask_from_ref(ref, SPANS["N"], height), mask_from_ref(ref, SPANS["I"], height),
             lowercase_o(height), t_with_right_arm(mask_from_ref(ref, SPANS["T"], height))]
    width = sum(p.shape[1] for p in parts) + gap * (len(parts) - 1)
    mask = np.zeros((height, width), bool)
    x = 0
    for i, part in enumerate(parts):
        mask[:, x:x + part.shape[1]] = part
        if i == 2:
            o_span = (x, x + part.shape[1])
        x += part.shape[1] + gap
    return mask, o_span


def neon_sign(mask, o_span):
    """Letrero NIoT en 3 cuadros: encendido, apagado, con la o fallando."""
    pad_x, pad_y = 16, 9
    h, w = mask.shape
    pw, ph = w + pad_x * 2, h + pad_y * 2
    cable = 18  # cables que cuelgan desde arriba
    fw, fh = pw, ph + cable

    big = np.zeros((ph, pw), bool)
    big[pad_y:pad_y + h, pad_x:pad_x + w] = mask
    glow = dilate(big, 2) & ~big
    core = erode(big, 3)  # centro claro del tubo, bordes en neón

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
            px[cx, cable + 4] = C["metal"]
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
    save(neon_sign(*niot_mask(ref, 56)), "title_neon_sign.png")


if __name__ == "__main__":
    main()
