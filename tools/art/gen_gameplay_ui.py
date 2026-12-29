"""Interfaz de la pantalla de investigación, a la resolución del juego.

Genera en assets/sprites/gameplay/:
  hud_bg.png           fondo de la pantalla (640x360)
  panel_<zona>.png     marco de cada zona (header, viewer, timeline, map,
                       office) del tamaño exacto del panel; la escena los
                       anima por separado al entrar al nivel
  menu_panel.png       9-patch de menús y avisos (márgenes 4)
  cursor_*.png         cursores (flecha, mano, mano haciendo clic)
  device.png           9-patch del dispositivo del visor (márgenes 6)
  button.png           9-patch del botón "Marcar como pista" (márgenes 6)
  button_hover.png / button_pressed.png / button_disabled.png
  arrow_*.png          flechas izquierda/derecha (normal, hover, pulsada)
  gear.png, sound_on.png, sound_off.png   botones del header (2 estados)
  notebook_icon.png    libreta pequeña del visor
  badge.png            círculo del contador de pistas
  battery.png          batería del dispositivo
  orbs.png             estados del sensor: gris, cian, morado (7x7 c/u)
  icon_<sensor>.png    iconos de sensor 16x16 (desde ref/gameplay)
  clue_card.png        tarjeta de pista del timeline (9-patch, márgenes 4)
  close.png            X para cerrar la libreta (normal/hover)
  conclude.png         botón "Concluir caso" 9-patch (activo/inactivo)
"""
import cv2
import numpy as np
from PIL import Image, ImageDraw

from common import CLEAR, ROOT, save

OUT = ROOT / "assets/sprites/gameplay"
REF = ROOT / "tools/art/ref/gameplay"

BG = (10, 8, 21, 255)
OUTLINE = (9, 14, 35, 255)
BODY = (12, 14, 26, 255)
PANEL_LINE = (58, 66, 104, 255)
PANEL_LINE_DARK = (34, 38, 66, 255)
LILAC = (205, 149, 222, 255)
LILAC_DARK = (139, 92, 160, 255)
PURPLE = (107, 64, 128, 255)
PURPLE_DARK = (61, 39, 83, 255)
PLATE = (52, 42, 86, 255)
PLATE_LIGHT = (74, 62, 114, 255)
CYAN = (86, 169, 196, 255)
CYAN_DARK = (56, 125, 150, 255)
CYAN_LIGHT = (150, 215, 232, 255)
CREAM = (252, 240, 217, 255)
GRAY = (92, 96, 112, 255)
GRAY_DARK = (52, 54, 66, 255)
RED = (214, 72, 82, 255)

# rectángulos exteriores (x0, y0, x1, y1 inclusive) — los usa la escena
HEADER = (4, 4, 444, 35)
VIEWER = (4, 39, 444, 289)
TIMELINE = (4, 293, 444, 354)
MAP = (449, 4, 635, 129)
OFFICE = (449, 133, 635, 354)   # interior 181x216


def panel(d, r, line=PANEL_LINE, inner=PANEL_LINE_DARK):
    x0, y0, x1, y1 = r
    d.rectangle(r, fill=BODY, outline=OUTLINE)
    d.rectangle([x0 + 1, y0 + 1, x1 - 1, y1 - 1], outline=line)
    d.rectangle([x0 + 2, y0 + 2, x1 - 2, y1 - 2], outline=OUTLINE)
    # esquinas biseladas
    for x, y in [(x0 + 1, y0 + 1), (x1 - 1, y0 + 1), (x0 + 1, y1 - 1), (x1 - 1, y1 - 1)]:
        d.point((x, y), fill=OUTLINE)
    if inner:
        d.line([x0 + 4, y1 - 3, x1 - 4, y1 - 3], fill=inner)


def hud_bg():
    img = Image.new("RGBA", (640, 360), BG)
    # fondo con un damero tenue para que no se vea plano
    px = img.load()
    for y in range(360):
        for x in range(640):
            if (x // 2 + y // 2) % 9 == 0 and (x + y) % 2 == 0:
                px[x, y] = (16, 13, 32, 255)
    return img


PANELS = {"header": HEADER, "viewer": VIEWER, "timeline": TIMELINE, "map": MAP, "office": OFFICE}


def hud_frame():
    img = Image.new("RGBA", (640, 360), CLEAR)
    d = ImageDraw.Draw(img)

    # header: dos placas con remaches para los botones + barra del título
    x0, y0, x1, y1 = HEADER
    panel(d, HEADER, inner=None)
    for px0 in (x0 + 3, x0 + 33):
        d.rectangle([px0, y0 + 3, px0 + 27, y1 - 3], fill=PLATE, outline=OUTLINE)
        d.line([px0 + 1, y0 + 4, px0 + 26, y0 + 4], fill=PLATE_LIGHT)
        for rx, ry in [(px0 + 2, y0 + 6), (px0 + 25, y0 + 6), (px0 + 2, y1 - 5), (px0 + 25, y1 - 5)]:
            d.point((rx, ry), fill=PURPLE_DARK)
    bar = [x0 + 64, y0 + 4, x1 - 4, y1 - 4]
    d.rectangle(bar, fill=(13, 15, 30, 255), outline=PANEL_LINE_DARK)
    # rayitas decorativas a la derecha de la barra
    for k in range(3):
        d.line([x1 - 30 + k * 4, y0 + 3, x1 - 27 + k * 4, y0 + 3], fill=PANEL_LINE)
        d.line([x1 - 30 + k * 4, y1 - 3, x1 - 27 + k * 4, y1 - 3], fill=PANEL_LINE)

    # visor con el borde lila (es el foco de la pantalla)
    x0, y0, x1, y1 = VIEWER
    d.rectangle(VIEWER, fill=BODY, outline=OUTLINE)
    d.rectangle([x0 + 1, y0 + 1, x1 - 1, y1 - 1], outline=LILAC)
    d.rectangle([x0 + 2, y0 + 2, x1 - 2, y1 - 2], outline=LILAC_DARK)
    d.rectangle([x0 + 3, y0 + 3, x1 - 3, y1 - 3], outline=OUTLINE)
    for x, y in [(x0 + 1, y0 + 1), (x1 - 1, y0 + 1), (x0 + 1, y1 - 1), (x1 - 1, y1 - 1)]:
        d.point((x, y), fill=OUTLINE)
    d.line([x0 + 3, y0 + 2, x0 + 40, y0 + 2], fill=(232, 196, 240, 255))

    panel(d, TIMELINE)
    panel(d, MAP)
    panel(d, OFFICE, inner=None)
    return img


def nine(w, h, fill, edge, light, dark):
    img = Image.new("RGBA", (w, h), CLEAR)
    d = ImageDraw.Draw(img)
    d.rectangle([1, 0, w - 2, h - 1], fill=OUTLINE)
    d.rectangle([0, 1, w - 1, h - 2], fill=OUTLINE)
    d.rectangle([1, 1, w - 2, h - 2], fill=edge)
    d.rectangle([2, 2, w - 3, h - 3], fill=fill)
    d.line([2, 2, w - 3, 2], fill=light)
    d.line([2, h - 3, w - 3, h - 3], fill=dark)
    return img


def button(fill, edge, light, dark, corner=CYAN):
    """Botón 24x16 estilo mockup: cuerpo morado y corchetes cian en las esquinas."""
    w, h = 24, 16
    img = nine(w, h, fill, edge, light, dark)
    d = ImageDraw.Draw(img)
    for x, sx in [(0, 1), (w - 1, -1)]:
        for y, sy in [(0, 1), (h - 1, -1)]:
            d.line([x, y + sy * 1, x, y + sy * 4], fill=corner)
            d.line([x + sx * 1, y, x + sx * 4, y], fill=corner)
    return img


def device():
    w = h = 20
    img = Image.new("RGBA", (w, h), CLEAR)
    d = ImageDraw.Draw(img)
    d.rectangle([1, 0, w - 2, h - 1], fill=OUTLINE)
    d.rectangle([0, 1, w - 1, h - 2], fill=OUTLINE)
    d.rectangle([1, 1, w - 2, h - 2], outline=PURPLE)
    d.rectangle([2, 2, w - 3, h - 3], outline=CYAN_DARK)
    d.rectangle([3, 3, w - 4, h - 4], outline=CYAN)
    d.rectangle([4, 4, w - 5, h - 5], fill=(11, 12, 24, 255), outline=OUTLINE)
    d.point((3, 3), fill=CYAN_DARK)
    d.point((w - 4, 3), fill=CYAN_DARK)
    d.point((3, h - 4), fill=CYAN_DARK)
    d.point((w - 4, h - 4), fill=CYAN_DARK)
    d.line([4, 3, 7, 3], fill=CYAN_LIGHT)
    return img


def arrow(direction, color, light, dark):
    img = Image.new("RGBA", (9, 11), CLEAR)
    d = ImageDraw.Draw(img)
    pts = [(1, 5), (7, 0), (7, 10)] if direction == "left" else [(7, 5), (1, 0), (1, 10)]
    outline_pts = [(0, 5), (8, -1), (8, 11)] if direction == "left" else [(8, 5), (0, -1), (0, 11)]
    d.polygon(outline_pts, fill=OUTLINE)
    d.polygon(pts, fill=color)
    if direction == "left":
        d.line([2, 5, 6, 1], fill=light)
        d.line([3, 6, 6, 9], fill=dark)
    else:
        d.line([2, 1, 6, 5], fill=light)
        d.line([2, 9, 5, 6], fill=dark)
    return img


def gear(color, dark):
    img = Image.new("RGBA", (16, 16), CLEAR)
    d = ImageDraw.Draw(img)
    c = 7.5
    # dientes
    for ang in range(0, 360, 45):
        a = np.radians(ang)
        x, y = c + np.cos(a) * 6, c + np.sin(a) * 6
        d.rectangle([round(x - 1.5), round(y - 1.5), round(x + 0.5), round(y + 0.5)], fill=color)
    d.ellipse([2, 2, 13, 13], fill=color)
    d.ellipse([5, 5, 10, 10], fill=OUTLINE)
    d.ellipse([6, 6, 9, 9], fill=dark)
    img = img_outline(img)
    return img


def speaker(on, color, dark):
    img = Image.new("RGBA", (18, 16), CLEAR)
    d = ImageDraw.Draw(img)
    d.rectangle([2, 5, 4, 10], fill=color)
    d.polygon([(5, 5), (9, 1), (9, 14), (5, 10)], fill=color)
    d.line([3, 6, 3, 9], fill=dark)
    if on:
        d.arc([7, 4, 13, 11], -50, 50, fill=color)
        d.arc([7, 1, 16, 14], -50, 50, fill=color)
    else:
        for i in range(5):
            d.point((11 + i, 5 + i), fill=RED)
            d.point((15 - i, 5 + i), fill=RED)
    return img_outline(img)


def img_outline(img, color=OUTLINE):
    a = np.array(img)
    m = a[:, :, 3] > 0
    k = cv2.dilate(m.astype(np.uint8), np.array([[0, 1, 0], [1, 1, 1], [0, 1, 0]], np.uint8)) > 0
    ring = k & ~m
    a[ring] = color
    return Image.fromarray(a)


def notebook_icon():
    """Libreta pixelada propia (22x24): tapa marrón, anillas y una pluma."""
    img = Image.new("RGBA", (22, 24), CLEAR)
    d = ImageDraw.Draw(img)
    d.rectangle([3, 2, 17, 21], fill=(150, 96, 58, 255))          # tapa trasera
    d.rectangle([2, 1, 16, 20], fill=(239, 226, 196, 255))        # hojas
    d.line([2, 20, 16, 20], fill=(196, 176, 140, 255))
    for y in range(5, 19, 3):
        d.line([5, y, 14, y], fill=(120, 150, 186, 255))
    d.line([4, 3, 4, 19], fill=(214, 112, 120, 255))
    for y in range(3, 20, 3):                                    # anillas
        d.point((1, y), fill=(160, 164, 180, 255))
        d.point((2, y), fill=(90, 92, 110, 255))
    # pluma en diagonal
    for i in range(9):
        d.point((19 - i, 4 + i), fill=(64, 58, 112, 255))
        d.point((20 - i, 4 + i), fill=(98, 90, 160, 255))
    d.point((11, 13), fill=(240, 220, 160, 255))
    return img_outline(img)


def badge():
    """Pastilla 9-patch 13x13 (márgenes 6): se estira para 2-3 cifras."""
    img = Image.new("RGBA", (13, 13), CLEAR)
    d = ImageDraw.Draw(img)
    d.ellipse([0, 0, 12, 12], fill=OUTLINE)
    d.ellipse([1, 1, 11, 11], fill=CREAM)
    d.ellipse([2, 2, 10, 10], fill=(168, 44, 64, 255))
    return img


def cursors():
    """Cursores dibujados en una rejilla de 48x48 dentro de imágenes de 1024."""
    out = {}
    imgs = {}
    for key, name in (("arrow", "mouse_normal"), ("hand", "mouse_clic_idle"),
                      ("hand_press", "mouse_clic_click")):
        im = cv2.imread(str(REF / f"{name}.png"), cv2.IMREAD_UNCHANGED)
        idx = ((np.arange(48) + 0.5) * 1024 / 48).astype(int)
        n = im[idx][:, idx]
        n[:, :, 3] = np.where(n[:, :, 3] > 128, 255, 0)
        imgs[key] = n
    # mismo recorte para las tres, así el punto caliente no se mueve
    alpha = sum((v[:, :, 3] > 0).astype(int) for v in imgs.values())
    ys, xs = np.nonzero(alpha)
    for key, n in imgs.items():
        crop = n[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
        out[key] = Image.fromarray(cv2.cvtColor(crop, cv2.COLOR_BGRA2RGBA))
    return out


def battery():
    """Pila con tres rayitas de carga y el borne de 1 px a la derecha."""
    img = Image.new("RGBA", (13, 7), CLEAR)
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, 11, 6], outline=CYAN)
    d.rectangle([12, 2, 12, 4], fill=CYAN)
    for i in range(3):
        d.rectangle([2 + i * 3, 2, 3 + i * 3, 4], fill=CYAN)
    return img


def wifi():
    img = Image.new("RGBA", (15, 11), CLEAR)
    d = ImageDraw.Draw(img)
    for r, c in ((7, CYAN_DARK), (4, CYAN)):
        d.arc([7 - r, 9 - r, 7 + r, 9 + r], 215, 325, fill=c)
        d.arc([7 - r, 8 - r, 7 + r, 8 + r], 215, 325, fill=c)
    d.rectangle([6, 8, 8, 9], fill=CYAN_LIGHT)
    return img


def drop(full):
    """Gota del medidor de humedad: vacía o llena (la escena recorta la llena)."""
    w, h = 32, 50
    img = Image.new("RGBA", (w, h), CLEAR)
    d = ImageDraw.Draw(img)

    def shape(k, color):
        for y in range(k, h - k):
            if y < 30:
                half = max(0.0, (y - k) / (30 - k)) ** 1.35 * (15 - k)
            else:
                half = (max(0, 1 - ((y - 33) / (16.0 - k)) ** 2)) ** 0.5 * (15.5 - k)
            if half > 0.2:
                d.line([round(15.5 - half), y, round(15.5 + half), y], fill=color)

    shape(0, PURPLE)
    shape(1, CYAN)
    shape(3, CYAN if full else (16, 18, 36, 255))
    if full:
        d.rectangle([9, 34, 10, 38], fill=CYAN_LIGHT)
        d.rectangle([11, 40, 12, 41], fill=CYAN_LIGHT)
    return img


def thermometer(full):
    """Termómetro del medidor de temperatura (la escena recorta el lleno)."""
    img = Image.new("RGBA", (32, 50), CLEAR)
    d = ImageDraw.Draw(img)
    dark, red, light = (16, 18, 36, 255), (206, 62, 62, 255), (244, 134, 120, 255)

    def shape(k, color):
        d.rounded_rectangle([10 + k, k, 21 - k, 40], 6 - k, fill=color)
        d.ellipse([5 + k, 28 + k, 26 - k, 49 - k], fill=color)

    shape(0, PURPLE)
    shape(1, CYAN)
    shape(3, red if full else dark)
    if full:
        d.rectangle([14, 6, 14, 30], fill=light)
        d.rectangle([11, 35, 12, 38], fill=light)
    for y in range(6, 28, 5):
        d.rectangle([24, y, 27, y], fill=CYAN_DARK)
    return img


def seven_segment():
    """Dígitos 0-9 de 7 segmentos (27x46 c/u) con los segmentos apagados."""
    w, h, t = 27, 46, 5
    on, off, halo = (214, 240, 248, 255), (42, 36, 68, 255), (86, 169, 196, 70)
    m, r, b = h // 2, w - 1, h - 1

    def hor(y):
        return [(4, y), (6, y - 2), (r - 6, y - 2), (r - 4, y), (r - 6, y + 2), (6, y + 2)]

    def ver(x, y0, y1):
        return [(x, y0), (x + 2, y0 + 2), (x + 2, y1 - 2), (x, y1), (x - 2, y1 - 2), (x - 2, y0 + 2)]

    seg = {"a": hor(3), "g": hor(m), "d": hor(b - 3),
           "f": ver(3, 4, m - 1), "b": ver(r - 3, 4, m - 1),
           "e": ver(3, m + 1, b - 4), "c": ver(r - 3, m + 1, b - 4)}
    lit = ["abcdef", "bc", "abged", "abgcd", "fgbc", "afgcd", "afgedc", "abc", "abcdefg", "abcdfg"]
    sheet = Image.new("RGBA", (w * 10, h), CLEAR)
    for n, on_segs in enumerate(lit):
        img = Image.new("RGBA", (w, h), CLEAR)
        d = ImageDraw.Draw(img)
        for k, pts in seg.items():
            if k not in on_segs:
                d.polygon(pts, fill=off)
        for k in on_segs:
            d.polygon(seg[k], fill=on)
        a = np.array(img)
        m_on = (a[..., 0] == on[0]).astype(np.uint8)
        ring = (cv2.dilate(m_on, np.ones((3, 3), np.uint8)) > 0) & (a[..., 3] == 0)
        a[ring] = halo
        sheet.paste(Image.fromarray(a), (n * w, 0))
    return sheet


def close_btn(color):
    img = Image.new("RGBA", (13, 13), CLEAR)
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, 12, 12], fill=OUTLINE)
    d.rectangle([1, 1, 11, 11], fill=(36, 22, 40, 255), outline=color)
    for i in range(5):
        d.point((4 + i, 4 + i), fill=CREAM)
        d.point((8 - i, 4 + i), fill=CREAM)
    return img


def from_ref(name, box, size):
    """Recorta un icono de referencia y lo reduce a size px con contorno."""
    im = cv2.imread(str(REF / f"{name}.png"), cv2.IMREAD_UNCHANGED)
    x, y, w, h = box
    for ex, ey, ew, eh in ERASE.get(name, []):
        im[ey:ey + eh, ex:ex + ew] = 0
    crop = im[y:y + h, x:x + w]
    s = (size - 2) / max(w, h)
    small = cv2.resize(crop, (max(1, round(w * s)), max(1, round(h * s))), interpolation=cv2.INTER_AREA)
    out = np.zeros((size, size, 4), np.uint8)
    oy = (size - small.shape[0]) // 2
    ox = (size - small.shape[1]) // 2
    out[oy:oy + small.shape[0], ox:ox + small.shape[1]] = small
    out[:, :, 3] = np.where(out[:, :, 3] > 110, 255, 0)
    rgba = cv2.cvtColor(out, cv2.COLOR_BGRA2RGBA)
    return img_outline(Image.fromarray(rgba))


# ondas laterales que a 18 px solo ensucian el icono (x, y, ancho, alto)
ERASE = {
    "icono_router": [(270, 360, 81, 135), (673, 360, 81, 135)],
    "icono_humedad": [(545, 370, 90, 100), (305, 355, 70, 105)],
}

ICONS = {
    "nevera": ("icono_nevera", (156, 368, 236, 300)),
    "nevera_abierta": ("icono_nevera", (564, 360, 357, 308)),
    "pir": ("icono_pir", (42, 57, 333, 372)),
    "contacto": ("icono_cerradura", (0, 275, 363, 474)),
    "cerradura": ("icono_cerradura_inteligente", (336, 200, 425, 624)),
    "joyero": ("icono_joyero", (336, 295, 352, 434)),
    "router": ("icono_router", (328, 312, 368, 400)),
    "humedad": ("icono_humedad", (336, 312, 352, 400)),
    "gatera": ("icono_gatera", (351, 313, 402, 388)),
}


# Iconos sin referencia, dibujados aquí (se cambian al tener el arte):
# cada letra es un color; "." es transparente.
INK = {"k": (22, 24, 40), "g": (120, 130, 152), "l": (184, 194, 212), "w": (226, 232, 242),
       "d": (70, 78, 102), "r": (206, 62, 62), "o": (240, 150, 70), "y": (250, 214, 110),
       "v": (72, 214, 110), "c": (110, 200, 226), "n": (34, 44, 70)}
DRAWN = {
    "temperatura": """
......kkkk......
.....klwwlk.....
.....klwwlk.kk..
.....klwwlkkddk.
.....klrrlk.kk..
.....klrrlkkkk..
.....klrrlkdddk.
.....klrrlkkkk..
.....klrrlk.kk..
.....klrrlkkddk.
....kllrrllkkk..
...klrrrrrrlk...
...klrywrrrlk...
...klrrrrrrlk...
....klrrrrlk....
.....kkkkkk.....""",
    "calefactor": """
................
.kkkkkkkkkkkkkk.
klwwwwwwwwwwwwlk
klkkkkkkkkklllgk
klkooyooyoklvlgk
klkkkkkkkkklllgk
klkooyooyoklkkgk
klkkkkkkkkklkdgk
klkooyooyoklkkgk
klkkkkkkkkklllgk
klllllllllllllgk
kggggggggggggggk
.kkkkkkkkkkkkkk.
..kdk......kdk..
..kkk......kkk..
................""",
    "medidor": """
...kkkkkkkkkk...
..klwwwwwwwwlk..
.klkkkkkkkkkklk.
.klknnnnnnnnklk.
.klkncnccncnklk.
.klknnnnnnnnklk.
.klkkkkkkkkkklk.
.kllllllyylllgk.
.kllllllyylllgk.
.kllllyyyylllgk.
.kllllllyylllgk.
.klllllyylllvgk.
.kggggggggggggk.
..kkkkkkkkkkkk..
.....kd..dk.....
.....kk..kk.....""",
    "panel": """
.kkkkkkkkkkkkkk.
klggggggggggggdk
kgkkkkkkkkkkkkdk
kgknnnnnnnnnnkdk
kgknccccccnvnkdk
kgknnnnnnnnnnkdk
kgkncccccnnnnkdk
kgknnnnnnnnnnkdk
kgkncccccccnnkdk
kgknnnnnnnnnnkdk
kgknccccnnnonkdk
kgknnnnnnnnnnkdk
kgkkkkkkkkkkkkdk
kddddddlldddddkk
.kkkkkkkkkkkkkk.
................""",
}


def drawn(rows):
    img = Image.new("RGBA", (18, 18), CLEAR)
    for y, row in enumerate(rows.strip("\n").split("\n")):
        for x, ch in enumerate(row):
            if ch in INK:
                img.putpixel((x + 1, y + 1), (*INK[ch], 255))
    return img


def main():
    save(hud_bg(), "hud_bg.png", OUT)
    frame = hud_frame()
    for name, (x0, y0, x1, y1) in PANELS.items():
        save(frame.crop((x0, y0, x1 + 1, y1 + 1)), f"panel_{name}.png", OUT)
    save(nine(12, 12, (14, 16, 32, 255), LILAC_DARK, (40, 34, 66, 255), OUTLINE), "menu_panel.png", OUT)
    for key, img in cursors().items():
        save(img, f"cursor_{key}.png", OUT)
    save(device(), "device.png", OUT)
    save(button(PURPLE, PURPLE_DARK, (139, 92, 160, 255), PURPLE_DARK), "button.png", OUT)
    save(button((126, 78, 150, 255), PURPLE, LILAC_DARK, PURPLE_DARK, CYAN_LIGHT), "button_hover.png", OUT)
    save(button(PURPLE_DARK, OUTLINE, PURPLE, OUTLINE, CYAN_DARK), "button_pressed.png", OUT)
    save(button(GRAY_DARK, OUTLINE, GRAY, OUTLINE, GRAY), "button_disabled.png", OUT)
    for side in ("left", "right"):
        save(arrow(side, CYAN, CYAN_LIGHT, CYAN_DARK), f"arrow_{side}.png", OUT)
        save(arrow(side, CYAN_LIGHT, (230, 248, 255, 255), CYAN), f"arrow_{side}_hover.png", OUT)
        save(arrow(side, LILAC, (240, 210, 250, 255), PURPLE), f"arrow_{side}_pressed.png", OUT)
        save(arrow(side, GRAY_DARK, GRAY, OUTLINE), f"arrow_{side}_disabled.png", OUT)
        turned = "up" if side == "left" else "down"
        for suffix in ("", "_hover", "_pressed", "_disabled"):
            img = Image.open(OUT / f"arrow_{side}{suffix}.png").transpose(Image.Transpose.ROTATE_270)
            save(img, f"arrow_{turned}{suffix}.png", OUT)
    for key, rows in DRAWN.items():
        save(drawn(rows), f"icon_{key}.png", OUT)
    save(thermometer(False), "thermo_empty.png", OUT)
    save(thermometer(True), "thermo_full.png", OUT)
    save(wifi(), "wifi.png", OUT)
    save(drop(False), "drop_empty.png", OUT)
    save(drop(True), "drop_full.png", OUT)
    save(seven_segment(), "digits.png", OUT)
    save(gear((168, 176, 204, 255), GRAY_DARK), "gear.png", OUT)
    save(gear((214, 222, 240, 255), GRAY), "gear_hover.png", OUT)
    save(speaker(True, (168, 176, 204, 255), GRAY_DARK), "sound_on.png", OUT)
    save(speaker(False, (168, 176, 204, 255), GRAY_DARK), "sound_off.png", OUT)
    save(notebook_icon(), "notebook_icon.png", OUT)
    save(badge(), "badge.png", OUT)
    save(battery(), "battery.png", OUT)
    save(close_btn(LILAC_DARK), "close.png", OUT)
    save(close_btn(LILAC), "close_hover.png", OUT)
    save(nine(16, 16, (20, 20, 40, 255), PANEL_LINE, (40, 44, 78, 255), OUTLINE), "clue_card.png", OUT)
    save(nine(16, 16, (30, 26, 56, 255), LILAC_DARK, PURPLE, OUTLINE), "clue_card_center.png", OUT)
    save(button(PURPLE, PURPLE_DARK, (139, 92, 160, 255), PURPLE_DARK, LILAC), "conclude.png", OUT)
    save(button((126, 78, 150, 255), PURPLE, LILAC_DARK, PURPLE_DARK, (240, 210, 250, 255)), "conclude_hover.png", OUT)
    save(button((40, 40, 46, 255), OUTLINE, (58, 58, 66, 255), OUTLINE, (70, 70, 80, 255)), "conclude_disabled.png", OUT)

    # orbes de estado: gris (sin revisar), cian (viendo), morado (revisado)
    im = cv2.imread(str(REF / "estados.png"), cv2.IMREAD_UNCHANGED)
    orbs = []
    for x in (94, 552, 1010):
        crop = im[127:127 + 386, x:x + 389]
        small = cv2.resize(crop, (7, 7), interpolation=cv2.INTER_AREA)
        small[:, :, 3] = np.where(small[:, :, 3] > 100, 255, 0)
        orbs.append(small)
    sheet = cv2.cvtColor(np.hstack(orbs), cv2.COLOR_BGRA2RGBA)
    save(Image.fromarray(sheet), "orbs.png", OUT)

    for key, (name, box) in ICONS.items():
        save(from_ref(name, box, 18), f"icon_{key}.png", OUT)


if __name__ == "__main__":
    main()
