"""Caja de diálogo redibujada a la resolución del juego (640x360).

Sigue el diseño de ref/dialogue_box_ref.png: marco cian para el retrato,
caja azul noche con doble borde morado, esquinas cian a la derecha y una
pestaña morada con corte diagonal para el nombre.

Genera en assets/sprites/dialogue/:
  portrait_frame.png  marco del retrato (116x116, interior transparente de 108)
  box.png             cuerpo de la caja (512x80)
  name_tab.png        pestaña del nombre, 9-patch (márgenes: izq 8, der 20)
  arrow.png           flecha de "siguiente"
"""
from PIL import Image, ImageDraw

from common import CLEAR, ROOT, save

OUT_DIR = ROOT / "assets/sprites/dialogue"

OUTLINE = (9, 14, 35, 255)
CYAN = (86, 169, 196, 255)
CYAN_DARK = (56, 125, 150, 255)
PURPLE = (107, 64, 128, 255)
PURPLE_DARK = (61, 39, 83, 255)
TAB = (49, 27, 68, 255)
TAB_LIGHT = (118, 65, 139, 255)
BODY = (12, 14, 26, 255)


def corner(d, x, y, sx, sy, length=8, thick=3):
    """Esquina en L cian con contorno. sx, sy = dirección (+1/-1) hacia adentro."""
    xs = sorted([x, x + sx * (length - 1)])
    ys = sorted([y, y + sy * (thick - 1)])
    d.rectangle([xs[0] - 1, ys[0] - 1, xs[1] + 1, ys[1] + 1], fill=OUTLINE)
    xs2 = sorted([x, x + sx * (thick - 1)])
    ys2 = sorted([y, y + sy * (length - 1)])
    d.rectangle([xs2[0] - 1, ys2[0] - 1, xs2[1] + 1, ys2[1] + 1], fill=OUTLINE)
    d.rectangle([xs[0], ys[0], xs[1], ys[1]], fill=CYAN)
    d.rectangle([xs2[0], ys2[0], xs2[1], ys2[1]], fill=CYAN)
    # brillo en la punta exterior
    d.point((x, y), fill=(150, 215, 232, 255))


def portrait_frame(size=116):
    img = Image.new("RGBA", (size, size), CLEAR)
    d = ImageDraw.Draw(img)
    n = size - 1
    d.rectangle([0, 0, n, n], outline=OUTLINE)
    d.rectangle([1, 1, n - 1, n - 1], outline=CYAN)
    d.rectangle([2, 2, n - 2, n - 2], outline=CYAN_DARK)
    d.rectangle([3, 3, n - 3, n - 3], outline=OUTLINE)
    for x, y, sx, sy in [(1, 1, 1, 1), (n - 1, 1, -1, 1), (1, n - 1, 1, -1), (n - 1, n - 1, -1, -1)]:
        corner(d, x, y, sx, sy)
    return img


def box(w=512, h=80):
    img = Image.new("RGBA", (w, h), CLEAR)
    d = ImageDraw.Draw(img)
    r, b = w - 1, h - 1
    d.rectangle([0, 0, r, b], fill=BODY, outline=OUTLINE)
    # doble borde arriba y abajo
    d.line([0, 1, r - 1, 1], fill=PURPLE)
    d.line([0, 2, r - 1, 2], fill=OUTLINE)
    d.line([0, 4, r - 6, 4], fill=PURPLE_DARK)
    d.line([0, b - 1, r - 1, b - 1], fill=PURPLE)
    d.line([0, b - 2, r - 1, b - 2], fill=PURPLE_DARK)
    d.line([0, b - 4, r - 6, b - 4], fill=PURPLE_DARK)
    # lado derecho: línea exterior e interior
    d.line([r - 1, 1, r - 1, b - 1], fill=PURPLE)
    d.line([r - 5, 5, r - 5, b - 5], fill=PURPLE_DARK)
    d.point((r - 6, 4), fill=PURPLE_DARK)
    d.point((r - 6, b - 4), fill=PURPLE_DARK)
    # trazos cian junto a las esquinas derechas
    for y in (4, b - 4):
        for x0, x1 in [(r - 40, r - 31), (r - 28, r - 26), (r - 23, r - 12)]:
            d.line([x0, y, x1, y], fill=CYAN_DARK)
    corner(d, r, 0, -1, 1)
    corner(d, r, b, -1, -1)
    return img


def name_tab(w=40, h=18):
    """9-patch: 8 px a la izquierda (triángulo), 20 px a la derecha (corte)."""
    img = Image.new("RGBA", (w, h), CLEAR)
    px = img.load()
    slant_start = w - 20
    for y in range(h):
        cut = slant_start + y  # el borde derecho baja en diagonal
        for x in range(0, min(w, cut + 1)):
            if y == 0 or x == cut:
                px[x, y] = OUTLINE
            elif y == 1:
                px[x, y] = PURPLE_DARK
            elif y >= h - 2:
                px[x, y] = TAB_LIGHT
            else:
                px[x, y] = TAB
        # franja cian paralela al corte
        for k in (2, 3):
            if cut + k < w:
                px[cut + k, y] = CYAN if k == 2 else CYAN_DARK
        if cut + 4 < w:
            px[cut + 4, y] = OUTLINE
    # triángulo a la izquierda
    mid = h // 2
    for i in range(4):
        for y in range(mid - 3 + i, mid + 3 - i):
            px[1 + i, y] = TAB_LIGHT
    return img


def arrow():
    img = Image.new("RGBA", (11, 9), CLEAR)
    d = ImageDraw.Draw(img)
    d.polygon([(0, 0), (10, 0), (5, 5)], fill=CYAN)
    d.line([1, 0, 9, 0], fill=(150, 215, 232, 255))
    d.line([2, 8, 8, 8], fill=CYAN_DARK)
    return img


def main():
    save(portrait_frame(), "portrait_frame.png", OUT_DIR)
    save(box(), "box.png", OUT_DIR)
    save(name_tab(), "name_tab.png", OUT_DIR)
    save(arrow(), "arrow.png", OUT_DIR)


if __name__ == "__main__":
    main()
