"""Globo de diálogo: caja 9-patch y colita que apunta a la detective."""
from PIL import Image

from common import C, CLEAR, save

BOX = [
    ".BBBBB.",
    "BCCCCCB",
    "BCCCCCB",
    "BCCCCCB",
    "BCCCCCB",
    "BCCCCCB",
    ".BBBBB.",
]
# La punta queda en la esquina inferior derecha (9, 6).
# La fila 0 se superpone al borde inferior de la caja para unirlas.
TAIL = [
    "BCCCCCB...",
    ".BCCCCB...",
    "..BCCCCB..",
    "...BBCCB..",
    ".....BCCB.",
    "......BCB.",
    "........BB",
]


def paint(rows):
    img = Image.new("RGBA", (len(rows[0]), len(rows)), CLEAR)
    px = img.load()
    colors = {"B": C["black"], "C": C["title"]}
    for y, row in enumerate(rows):
        for x, v in enumerate(row):
            if v in colors:
                px[x, y] = colors[v]
    return img


def main():
    save(paint(BOX), "bubble_box.png")
    save(paint(TAIL), "bubble_tail.png")


if __name__ == "__main__":
    main()
