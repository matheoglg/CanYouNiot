"""Sombrero fedora que reemplaza al cursor del mouse en el menú."""
from PIL import Image

from common import C, CLEAR, outline, save

W, H = 34, 18  # cuadro: del alto de las letras del menú


def hat():
    """Sombrero fedora: cuadro 0 normal, cuadro 1 inclinado (golpecito)."""
    def base():
        img = Image.new("RGBA", (W, H), CLEAR)
        px = img.load()
        crown, shade, band, shine = C["niot"], C["purple_shadow"], C["noir"], C["neon"]
        ox, oy = 1, 1
        # copa con hendidura arriba
        for y in range(1, 10):
            for x in range(7, 23):
                if y == 1 and 12 <= x <= 16:
                    continue
                px[ox + x, oy + y] = shade if x >= 18 else crown
        for x in range(8, 11):
            px[ox + x, oy + 1] = shine
        px[ox + 8, oy + 2] = shine
        px[ox + 12, oy + 2] = shade
        px[ox + 16, oy + 2] = shade
        # cinta
        for y in (7, 8):
            for x in range(7, 23):
                px[ox + x, oy + y] = band
        px[ox + 9, oy + 7] = shine
        # ala
        for x in range(0, 30):
            px[ox + x, oy + 10] = crown if x < 19 else shade
        for x in range(2, 28):
            px[ox + x, oy + 11] = shade
        px[ox + 0, oy + 10] = shine
        px[ox + 1, oy + 10] = shine
        return img

    normal = outline(base(), C["black"])
    # inclinado: se corre cada columna hacia abajo (cizalla), más limpio que rotar
    src = base()
    tilt = Image.new("RGBA", src.size, CLEAR)
    for x in range(src.width):
        dy = (x - 6) // 7
        col = src.crop((x, 0, x + 1, src.height))
        tilt.alpha_composite(col, (x, max(0, dy)))
    tilted = outline(tilt, C["black"])
    sheet = Image.new("RGBA", (W * 2, H), CLEAR)
    sheet.alpha_composite(normal, (0, 0))
    sheet.alpha_composite(tilted, (W, 0))
    return sheet


def main():
    save(hat(), "hat_cursor.png")


if __name__ == "__main__":
    main()
