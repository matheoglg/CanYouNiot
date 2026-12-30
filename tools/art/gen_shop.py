"""Arte de la tienda y del menú de opciones, a la resolución del juego.

assets/sprites/shop/:
  hud_bg.png            fondo de la tienda (640x360) con el marco exterior
  panel_shop.png        marco de la tienda; title_shain.png, su título
  panel_office.png      marco de la oficina; panel_money / panel_status / panel_desc
  card.png, card_hover.png, card_selected.png   9-patch de la tarjeta (márgenes 6)
  item_<id>.png         objeto para la tarjeta (máx. 56x52)
  bill.png, bill_small.png    billete grande y chico
  sold.png              sello COMPRADO
  next*.png             botón de la flecha para avanzar
assets/sprites/office/objects/<id>.png + objects.json
                        objetos comprados, recortados y ubicados en la oficina
assets/sprites/gameplay/options_*.png, slider_*.png   menú de opciones
"""
import json

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

import gen_office as office
from common import CLEAR, ROOT, save
from gen_gameplay_ui import (BODY, CREAM, CYAN, CYAN_DARK, CYAN_LIGHT, LILAC, LILAC_DARK,
                             OUTLINE, PANEL_LINE, PANEL_LINE_DARK, PLATE, PLATE_LIGHT, PURPLE, PURPLE_DARK,
                             hud_bg, img_outline)

OUT = ROOT / "assets/sprites/shop"
GAME = ROOT / "assets/sprites/gameplay"
REF = ROOT / "tools/art/ref/shop"
OBJ_REF = ROOT / "tools/art/ref/office/objetos"
OBJ_OUT = ROOT / "assets/sprites/office/objects"
FONT = str(ROOT / "assets/fonts/m5x7.ttf")

# corrimiento de cada objeto (px de la base 864x1152). El ventilador sube
# para que no lo corte el borde de abajo del panel.
SHIFT = {"ventilador": (0, -46)}
# (escala, x del centro, y de la base) en la base. La casita va encima del mueble
# de los cajones, que es angosto: a tamaño completo se salía hacia el vidrio.
FIT = {"casita": (0.74, 834, 743)}
OBJECTS = ("gorro", "pulsera", "ventilador", "tulipan", "casita", "arduino")

# rejilla en la que está dibujado cada icono y tamaño máximo en la tarjeta
ITEM_GRID = {"gorro": 64, "tulipan": 64, "pulsera": 128, "ventilador": 128,
             "casita": 256, "arduino": 256}
ITEM_MAX = (56, 52)


def chamfer(d, r, color, cut=3, fill=None):
    """Rectángulo con las esquinas en diagonal, como los marcos del HUD."""
    x0, y0, x1, y1 = r
    pts = [(x0 + cut, y0), (x1 - cut, y0), (x1, y0 + cut), (x1, y1 - cut),
           (x1 - cut, y1), (x0 + cut, y1), (x0, y1 - cut), (x0, y0 + cut)]
    d.polygon(pts, fill=fill, outline=color)


def framed(w, h, lines, fill=BODY, cut=3):
    img = Image.new("RGBA", (w, h), CLEAR)
    d = ImageDraw.Draw(img)
    for i, c in enumerate(lines):
        chamfer(d, (i, i, w - 1 - i, h - 1 - i), c, max(1, cut - i // 2),
                fill if i == 0 else None)
    return img


def glow_title(text, size=32):
    """Texto crema con borde lila y un resplandor suave (semitransparente)."""
    f = ImageFont.truetype(FONT, size)
    x0, y0, x1, y1 = f.getbbox(text)
    m = 8
    w, h = x1 - x0 + m * 2, y1 - y0 + m * 2
    mask = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(mask)
    d.fontmode = "1"
    d.text((m - x0, m - y0), text, font=f, fill=255)
    a = np.array(mask) > 127
    ring = (cv2.dilate(a.astype(np.uint8), np.ones((3, 3), np.uint8)) > 0) & ~a
    blur = np.array(Image.fromarray(((a | ring) * 255).astype(np.uint8))
                    .filter(ImageFilter.GaussianBlur(3))).astype(float) / 255
    out = np.zeros((h, w, 4), np.uint8)
    out[..., :3] = LILAC[:3]
    out[..., 3] = (np.round(np.clip(blur * 0.9, 0, 0.6) * 8) / 8 * 255).astype(np.uint8)
    out[ring] = LILAC
    out[a] = CREAM
    return Image.fromarray(out)


def shop_bg():
    img = hud_bg()
    d = ImageDraw.Draw(img)
    d.rectangle([5, 5, 634, 354], outline=PURPLE_DARK)
    d.rectangle([8, 8, 631, 351], outline=PANEL_LINE_DARK)
    for sx, x in ((1, 5), (-1, 634)):
        for sy, y in ((1, 5), (-1, 354)):
            d.rectangle([min(x, x + sx * 9), min(y, y + sy * 9),
                         max(x, x + sx * 9), max(y, y + sy * 9)], fill=(10, 8, 21, 255))
            for k, c in ((0, CYAN_DARK), (3, CYAN)):
                d.line([x + sx * k, y + sy * k, x + sx * 9, y + sy * k], fill=c)
                d.line([x + sx * k, y + sy * k, x + sx * k, y + sy * 9], fill=c)
    # placas con remaches de la rueda y el sonido, iguales a las del header
    d.rectangle([21, 24, 84, 55], fill=BODY, outline=OUTLINE)
    d.rectangle([22, 25, 83, 54], outline=PANEL_LINE)
    for x in (24, 54):
        d.rectangle([x, 27, x + 27, 52], fill=PLATE, outline=OUTLINE)
        d.line([x + 1, 28, x + 26, 28], fill=PLATE_LIGHT)
        for rx in (x + 2, x + 25):
            for ry in (30, 50):
                d.point((rx, ry), fill=PURPLE_DARK)
    return img


def shrink_rgba(rgba, w, h):
    """Reduce por área sin que el fondo transparente ensucie los bordes."""
    f = rgba.astype(np.float32)
    a = f[..., 3:] / 255
    pm = cv2.resize(f[..., :3] * a, (w, h), interpolation=cv2.INTER_AREA)
    sa = cv2.resize(a, (w, h), interpolation=cv2.INTER_AREA)
    out = np.zeros((h, w, 4), np.uint8)
    out[..., :3] = np.clip(pm / np.maximum(sa, 1e-3)[..., None], 0, 255)
    out[..., 3] = np.where(sa > 0.42, 255, 0)
    return out


def load_icon(name, grid):
    im = cv2.imread(str(REF / f"{name}.png"), cv2.IMREAD_UNCHANGED)
    idx = ((np.arange(grid) + 0.5) * 1024 / grid).astype(int)
    n = im[idx][:, idx]
    n[..., 3] = np.where(n[..., 3] > 128, 255, 0)
    ys, xs = np.nonzero(n[..., 3])
    return n[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


def item_icon(name):
    n = load_icon(name, ITEM_GRID[name])
    h, w = n.shape[:2]
    s = min(ITEM_MAX[0] / w, ITEM_MAX[1] / h, 1)
    if s < 1:
        n = shrink_rgba(n, round(w * s), round(h * s))
    return img_outline(pad(Image.fromarray(cv2.cvtColor(n, cv2.COLOR_BGRA2RGBA))),
                       (120, 112, 150, 255) if name == "gorro" else OUTLINE)


def pad(img, m=1):
    out = Image.new("RGBA", (img.width + m * 2, img.height + m * 2), CLEAR)
    out.paste(img, (m, m))
    return out


def sold_stamp():
    """COMPRADO en una banda inclinada: cada 7 columnas sube 1 px."""
    f = ImageFont.truetype(FONT, 16)
    w, h = 64, 15
    flat = Image.new("RGBA", (w, h), CLEAR)
    d = ImageDraw.Draw(flat)
    d.fontmode = "1"
    d.rectangle([0, 0, w - 1, h - 1], fill=OUTLINE)
    d.rectangle([1, 1, w - 2, h - 2], fill=(150, 40, 62, 255), outline=(236, 120, 128, 255))
    x0, y0, x1, y1 = f.getbbox("COMPRADO")
    d.text(((w - (x1 - x0)) // 2 - x0, (h - (y1 - y0)) // 2 - y0), "COMPRADO", font=f, fill=CREAM)
    src = np.array(flat)
    rise = (w - 1) // 7
    out = np.zeros((h + rise, w, 4), np.uint8)
    for x in range(w):
        o = rise - x // 7
        out[o:o + h, x] = src[:, x]
    return Image.fromarray(out)


def next_button(line, arrow, fill):
    img = framed(68, 24, [OUTLINE, line, OUTLINE, PANEL_LINE_DARK], fill)
    d = ImageDraw.Draw(img)
    d.rectangle([12, 11, 52, 12], fill=arrow)
    for i in range(6):
        d.rectangle([54 - i, 11 - i, 55 - i, 11 - i], fill=arrow)
        d.rectangle([54 - i, 12 + i, 55 - i, 12 + i], fill=arrow)
    return img


# --- objetos en la oficina ---------------------------------------------------

def clean_object(name, im):
    a = (im[..., 3] > 40).astype(np.uint8)
    if name == "gorro":
        # el recorte dejó huecos: se rellena lo que queda dentro del contorno
        solid = cv2.morphologyEx(a, cv2.MORPH_CLOSE, np.ones((9, 9), np.uint8))
        cs, _ = cv2.findContours(solid, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
        cv2.drawContours(solid, cs, -1, 1, -1)
        im[(solid > 0) & (a == 0)] = (44, 42, 50, 255)
        a = solid
    elif name == "casita":
        # restos del fondo: zonas oscuras y sin color pegadas al borde
        hsv = cv2.cvtColor(im[..., :3], cv2.COLOR_BGR2HSV)
        dark = ((a > 0) & (hsv[..., 2] < 80)).astype(np.uint8)
        dark = cv2.morphologyEx(dark, cv2.MORPH_OPEN, np.ones((2, 2), np.uint8))
        outside = (a == 0).astype(np.uint8)
        grow = cv2.dilate(outside, np.ones((3, 3), np.uint8)) & dark
        for _ in range(60):
            grow = cv2.dilate(grow, np.ones((3, 3), np.uint8)) & dark
        a[grow > 0] = 0
        a = cv2.morphologyEx(a, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
        # la esquina de abajo venía cortada: se completa la punta
        tip = np.zeros_like(a)
        cv2.fillPoly(tip, [np.array([(785, 766), (842, 766), (806, 780)])], 1)
        new = (tip > 0) & (a == 0)
        im[new] = (48, 88, 150, 255)
        a |= tip
    im[..., 3] = a * 255
    return im


def fit(im, scale, cx, bottom):
    """Reduce el objeto y lo apoya con el centro en cx y la base en bottom."""
    ys, xs = np.nonzero(im[..., 3])
    obj = im[ys.min():ys.max() + 1, xs.min():xs.max() + 1].astype(np.float32)
    a = obj[..., 3:] / 255
    size = (round(obj.shape[1] * scale), round(obj.shape[0] * scale))
    col = cv2.resize(obj[..., :3] * a, size, interpolation=cv2.INTER_AREA)
    al = cv2.resize(a, size, interpolation=cv2.INTER_AREA)[..., None]
    out = np.zeros_like(im)
    x0, y0 = cx - size[0] // 2, bottom - size[1]
    w = min(size[0], im.shape[1] - x0)
    part = np.dstack([col / np.maximum(al, 1e-3), (al > 0.5) * 255.0])
    out[y0:y0 + size[1], x0:x0 + w] = np.clip(part, 0, 255)[:, :w]
    return out


def office_objects():
    base = cv2.imread(str(office.REF / "fondo_base.png"), cv2.IMREAD_COLOR)
    layout = {}
    for name in OBJECTS:
        im = clean_object(name, cv2.imread(str(OBJ_REF / f"{name}.png"), cv2.IMREAD_UNCHANGED))
        dx, dy = SHIFT.get(name, (0, 0))
        im = np.roll(im, (dy, dx), (0, 1))
        if name in FIT:
            im = fit(im, *FIT[name])
        a = im[..., 3:].astype(np.float32) / 255
        comp = (im[..., :3] * a + base * (1 - a)).astype(np.uint8)
        small = office.shrink(comp)
        sa = office.shrink(np.repeat((a * 255).astype(np.uint8), 3, 2))[..., 0]
        out = np.dstack([small, np.where(sa > 110, 255, 0).astype(np.uint8)])
        ys, xs = np.nonzero(out[..., 3])
        x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
        OBJ_OUT.mkdir(parents=True, exist_ok=True)
        cv2.imwrite(str(OBJ_OUT / f"{name}.png"), out[y0:y1, x0:x1])
        layout[name] = [int(x0), int(y0)]
    (OBJ_OUT / "objects.json").write_text(json.dumps(layout, indent=1) + "\n")
    print(layout)


# --- opciones ----------------------------------------------------------------

def slider_knob(light, mid, dark):
    img = Image.new("RGBA", (13, 13), CLEAR)
    d = ImageDraw.Draw(img)
    d.ellipse([0, 0, 12, 12], fill=OUTLINE)
    d.ellipse([1, 1, 11, 11], fill=light)
    d.ellipse([2, 2, 10, 10], fill=OUTLINE)
    d.ellipse([3, 3, 9, 9], fill=mid)
    d.line([4, 8, 8, 8], fill=dark)
    d.rectangle([4, 4, 5, 5], fill=light)
    return img


def main():
    save(shop_bg(), "hud_bg.png", OUT)
    save(framed(302, 268, [OUTLINE, LILAC, LILAC_DARK, OUTLINE, PANEL_LINE_DARK], cut=6),
         "panel_shop.png", OUT)
    save(framed(191, 226, [OUTLINE, LILAC, LILAC_DARK, CYAN_DARK, OUTLINE], cut=5),
         "panel_office.png", OUT)
    save(framed(94, 28, [OUTLINE, CYAN_DARK, OUTLINE, PURPLE, OUTLINE]), "panel_money.png", OUT)
    save(framed(166, 20, [OUTLINE, PANEL_LINE, OUTLINE], cut=2), "panel_status.png", OUT)
    save(framed(270, 52, [OUTLINE, LILAC_DARK, OUTLINE, PANEL_LINE_DARK]), "panel_desc.png", OUT)
    save(glow_title("SHAIN"), "title_shain.png", OUT)
    card = (12, 11, 26, 255)
    save(framed(20, 20, [OUTLINE, CYAN_DARK, OUTLINE, PURPLE_DARK], card), "card.png", OUT)
    save(framed(20, 20, [OUTLINE, CYAN, OUTLINE, PURPLE], (20, 18, 40, 255)), "card_hover.png", OUT)
    save(framed(20, 20, [CYAN_LIGHT, CYAN_LIGHT, OUTLINE, LILAC], (34, 26, 62, 255)),
         "card_selected.png", OUT)
    for n in OBJECTS:
        save(item_icon(n), f"item_{n}.png", OUT)
    bill = load_icon("billete", 48)
    save(Image.fromarray(cv2.cvtColor(bill, cv2.COLOR_BGRA2RGBA)), "bill.png", OUT)
    small = Image.new("RGBA", (13, 9), CLEAR)
    d = ImageDraw.Draw(small)
    d.rectangle([0, 0, 12, 8], fill=(66, 152, 100, 255), outline=OUTLINE)
    d.rectangle([2, 2, 10, 6], outline=(102, 198, 130, 255))
    d.rectangle([5, 3, 7, 5], fill=(242, 236, 204, 255))
    save(small, "bill_small.png", OUT)
    save(sold_stamp(), "sold.png", OUT)
    save(next_button(LILAC_DARK, (168, 176, 204, 255), BODY), "next.png", OUT)
    save(next_button(LILAC, CREAM, (34, 26, 62, 255)), "next_hover.png", OUT)
    save(next_button(CYAN, CYAN_LIGHT, PURPLE_DARK), "next_pressed.png", OUT)
    office_objects()

    save(framed(24, 24, [OUTLINE, LILAC, LILAC_DARK, OUTLINE, PANEL_LINE_DARK], cut=5),
         "options_panel.png", GAME)
    save(glow_title("OPCIONES"), "options_title.png", GAME)
    track = Image.new("RGBA", (12, 7), CLEAR)
    d = ImageDraw.Draw(track)
    d.rectangle([1, 0, 10, 6], fill=OUTLINE)
    d.rectangle([0, 1, 11, 5], fill=OUTLINE)
    d.rectangle([1, 1, 10, 5], fill=(24, 20, 44, 255), outline=LILAC_DARK)
    save(track, "slider_track.png", GAME)
    fill = Image.new("RGBA", (4, 3), CYAN)
    ImageDraw.Draw(fill).line([0, 0, 3, 0], fill=CYAN_LIGHT)
    save(fill, "slider_fill.png", GAME)
    save(slider_knob(CYAN_LIGHT, CYAN, CYAN_DARK), "slider_knob.png", GAME)
    save(slider_knob(CREAM, LILAC, PURPLE), "slider_knob_hover.png", GAME)


if __name__ == "__main__":
    main()
