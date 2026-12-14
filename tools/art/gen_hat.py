"""Sombrero fedora que reemplaza al cursor del mouse en el menú."""
from PIL import Image

from common import C, CLEAR, outline, save
from gen_ui import SCALE


def hat():
    """Sombrero fedora: cuadro 0 normal, cuadro 1 inclinado (golpecito)."""
    def base():
        img = Image.new("RGBA", (26, 18), CLEAR)
        px = img.load()
        crown, shade, band, shine = C["niot"], C["purple_shadow"], C["noir"], C["neon"]
        ox, oy = 2, 4
        # copa con hendidura arriba
        for y in range(2, 9):
            for x in range(5, 17):
                if y == 2 and 9 <= x <= 12:
                    continue
                px[ox + x, oy + y] = shade if x >= 13 else crown
        for x in range(6, 9):
            px[ox + x, oy + 2] = shine
        px[ox + 9, oy + 3] = shade
        px[ox + 12, oy + 3] = shade
        # cinta
        for x in range(5, 17):
            px[ox + x, oy + 7] = band
        px[ox + 6, oy + 7] = C["neon"]
        # ala
        for x in range(0, 22):
            px[ox + x, oy + 9] = crown if x < 15 else shade
        for x in range(2, 20):
            px[ox + x, oy + 10] = shade
        px[ox + 0, oy + 9] = shine
        return img

    normal = outline(base(), C["black"])
    # inclinado: se corre cada columna hacia abajo (cizalla), más limpio que rotar
    src = base()
    tilt = Image.new("RGBA", src.size, CLEAR)
    for x in range(src.width):
        dy = (x - 4) // 6
        col = src.crop((x, 0, x + 1, src.height))
        tilt.alpha_composite(col, (x, max(0, dy)))
    tilted = outline(tilt, C["black"])
    sheet = Image.new("RGBA", (52, 18), CLEAR)
    sheet.alpha_composite(normal, (0, 0))
    sheet.alpha_composite(tilted, (26, 0))
    # mismo tamaño de pixel que los textos del menú
    return sheet.resize((52 * SCALE, 18 * SCALE), Image.NEAREST)


def main():
    save(hat(), "hat_cursor.png")


if __name__ == "__main__":
    main()
