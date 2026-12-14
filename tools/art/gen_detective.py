"""Detective (placeholder jugable) mirando su tablet.

Sprite sheet de 2 cuadros (respiración) + capa de brillo de la tablet.
Estilo plano, contorno negro, pocos tonos. Pensado para ser reemplazado
por el arte final dibujado a mano con las mismas medidas.
"""
from PIL import Image, ImageDraw

from common import C, CLEAR, outline, save

FW, FH = 72, 160  # tamaño de cada cuadro


def draw_frame(breath):
    img = Image.new("RGBA", (FW, FH), CLEAR)
    d = ImageDraw.Draw(img)
    b = breath  # desplazamiento vertical del torso y la cabeza
    cx = 36

    suit, fold, lit = C["noir"], C["horizon"], C["metal"]
    hair, hair_sh, hair_lit = C["hair"], C["hair_shadow"], C["ground_lit"]
    skin, skin_sh = C["skin"], C["skin_shadow"]

    # --- piernas y zapatos (no respiran)
    d.polygon([(cx - 11, 86), (cx - 1, 86), (cx - 2, 148), (cx - 10, 148)], fill=suit)
    d.polygon([(cx + 1, 86), (cx + 11, 86), (cx + 10, 148), (cx + 2, 148)], fill=suit)
    d.line([(cx - 11, 88), (cx - 10, 147)], fill=fold)
    d.line([(cx + 10, 88), (cx + 9, 147)], fill=fold)
    d.line([(cx - 5, 100), (cx - 6, 140)], fill=fold)  # raya del pantalón
    d.line([(cx + 6, 100), (cx + 6, 140)], fill=fold)
    d.polygon([(cx - 11, 148), (cx - 1, 148), (cx - 1, 153), (cx - 14, 153), (cx - 14, 151)], fill=C["black"])
    d.polygon([(cx + 1, 148), (cx + 11, 148), (cx + 14, 151), (cx + 14, 153), (cx + 1, 153)], fill=C["black"])
    d.line([(cx - 12, 150), (cx - 8, 150)], fill=lit)
    d.line([(cx + 8, 150), (cx + 12, 150)], fill=lit)

    # --- pelo largo por detrás (cae sobre los hombros)
    d.polygon([(cx - 17, 14 + b), (cx + 17, 14 + b), (cx + 19, 58 + b), (cx + 13, 64 + b),
               (cx + 9, 50 + b), (cx - 9, 50 + b), (cx - 13, 64 + b), (cx - 19, 58 + b)], fill=hair_sh)

    # --- torso (saco)
    d.polygon([(cx - 17, 39 + b), (cx + 17, 39 + b), (cx + 15, 62 + b), (cx + 12, 86),
               (cx - 12, 86), (cx - 15, 62 + b)], fill=suit)
    d.line([(cx - 16, 39 + b), (cx - 6, 37 + b)], fill=lit)   # hombros iluminados
    d.line([(cx + 6, 37 + b), (cx + 16, 39 + b)], fill=lit)
    # camisa y corbata
    d.polygon([(cx - 6, 36 + b), (cx + 6, 36 + b), (cx, 54 + b)], fill=C["ui"])
    d.polygon([(cx - 1, 39 + b), (cx + 1, 39 + b), (cx + 2, 62 + b), (cx, 65 + b), (cx - 2, 62 + b)],
              fill=C["cyan_shadow"])
    d.line([(cx - 1, 44 + b), (cx + 1, 46 + b)], fill=C["night_blue"])  # rayas de la corbata
    d.line([(cx - 1, 51 + b), (cx + 1, 53 + b)], fill=C["night_blue"])
    # solapas
    d.line([(cx - 7, 37 + b), (cx - 3, 62 + b)], fill=fold)
    d.line([(cx + 7, 37 + b), (cx + 3, 62 + b)], fill=fold)
    # cinturón
    d.rectangle([cx - 12, 82, cx + 12, 85], fill=C["black"])
    d.rectangle([cx - 2, 82, cx + 1, 85], fill=lit)

    # --- brazo derecho (mano en la cadera)
    d.polygon([(cx + 15, 40 + b), (cx + 20, 44 + b), (cx + 22, 64 + b), (cx + 15, 79),
               (cx + 11, 77), (cx + 16, 63 + b), (cx + 13, 46 + b)], fill=suit)
    d.line([(cx + 20, 45 + b), (cx + 21, 62 + b)], fill=fold)
    d.rectangle([cx + 10, 76, cx + 14, 81], fill=skin_sh)

    # --- brazo izquierdo (sostiene la tablet)
    d.polygon([(cx - 15, 40 + b), (cx - 20, 44 + b), (cx - 21, 64 + b), (cx - 8, 70 + b),
               (cx - 7, 65 + b), (cx - 15, 60 + b), (cx - 13, 46 + b)], fill=suit)
    d.line([(cx - 20, 45 + b), (cx - 20, 62 + b)], fill=fold)

    # --- tablet (vemos el dorso, la pantalla mira a la detective)
    d.polygon([(cx - 14, 55 + b), (cx + 4, 52 + b), (cx + 6, 66 + b), (cx - 12, 69 + b)], fill=C["horizon"])
    d.line([(cx - 14, 55 + b), (cx + 4, 52 + b)], fill=C["ui"])  # borde que brilla
    d.line([(cx - 13, 56 + b), (cx + 4, 53 + b)], fill=C["cyan_shadow"])
    d.rectangle([cx - 8, 64 + b, cx - 4, 69 + b], fill=skin)  # mano
    d.point((cx - 4, 64 + b), fill=skin_sh)

    # --- cuello y cabeza (el casco de pelo va detrás de la cara)
    d.ellipse([cx - 14, 0 + b, cx + 14, 24 + b], fill=hair)
    d.rectangle([cx - 3, 30 + b, cx + 3, 37 + b], fill=skin_sh)
    d.polygon([(cx - 10, 12 + b), (cx + 10, 12 + b), (cx + 10, 25 + b), (cx + 5, 31 + b),
               (cx - 5, 31 + b), (cx - 10, 25 + b)], fill=skin)
    # mejilla sombreada del lado contrario a la tablet
    d.line([(cx + 9, 18 + b), (cx + 9, 25 + b)], fill=skin_sh)
    # ojos mirando hacia abajo
    for ex in (cx - 7, cx + 3):
        d.line([(ex, 18 + b), (ex + 4, 18 + b)], fill=C["black"])
        d.rectangle([ex + 1, 19 + b, ex + 3, 20 + b], fill=C["night_blue"])
        d.point((ex + 1, 19 + b), fill=C["black"])
    d.line([(cx - 8, 16 + b), (cx - 5, 16 + b)], fill=C["hair_shadow"])  # cejas
    d.line([(cx + 4, 16 + b), (cx + 7, 16 + b)], fill=C["hair_shadow"])
    d.line([(cx - 1, 27 + b), (cx + 1, 27 + b)], fill=skin_sh)  # boca

    # --- pelo de adelante: casco + flequillo + mechones laterales
    d.rectangle([cx - 14, 10 + b, cx - 10, 44 + b], fill=hair)
    d.rectangle([cx + 10, 10 + b, cx + 14, 44 + b], fill=hair)
    d.polygon([(cx - 14, 44 + b), (cx - 10, 44 + b), (cx - 12, 50 + b)], fill=hair)
    d.polygon([(cx + 10, 44 + b), (cx + 14, 44 + b), (cx + 12, 50 + b)], fill=hair)
    # flequillo con puntas
    fringe = [(cx - 11, 10 + b), (cx + 11, 10 + b), (cx + 10, 16 + b), (cx + 7, 12 + b),
              (cx + 5, 15 + b), (cx + 2, 12 + b), (cx - 1, 16 + b), (cx - 3, 12 + b),
              (cx - 6, 15 + b), (cx - 8, 12 + b), (cx - 10, 16 + b)]
    d.polygon(fringe, fill=hair)
    d.line([(cx + 12, 14 + b), (cx + 12, 42 + b)], fill=hair_sh)
    d.line([(cx - 3, 3 + b), (cx - 1, 12 + b)], fill=hair_sh)  # raya del peinado
    # brillo de la farola en la coronilla
    d.line([(cx - 8, 3 + b), (cx - 4, 1 + b)], fill=hair_lit)
    d.line([(cx + 3, 1 + b), (cx + 8, 3 + b)], fill=hair_lit)

    outline(img, C["black"])
    return img


def draw_glow(breath):
    """Luz cian de la pantalla sobre la cara y las manos (se suma en Godot)."""
    img = Image.new("RGBA", (FW, FH), CLEAR)
    d = ImageDraw.Draw(img)
    b, cx = breath, 36
    cyan, soft = C["ui"], C["cyan_shadow"]
    # reflejo en los ojos
    d.point((cx - 5, 20 + b), fill=cyan)
    d.point((cx + 5, 20 + b), fill=cyan)
    # resplandor sobre la tablet
    for i, x in enumerate(range(cx - 13, cx + 4)):
        if i % 2 == 0:
            d.point((x, 51 + b - i // 6), fill=soft)
    # dedos iluminados
    d.line([(cx - 8, 64 + b), (cx - 5, 64 + b)], fill=cyan)
    return img


def sheet(fn):
    s = Image.new("RGBA", (FW * 2, FH), CLEAR)
    for i, b in enumerate((0, 1)):
        s.alpha_composite(fn(b), (i * FW, 0))
    return s


def main():
    save(sheet(draw_frame), "detective_idle.png")
    save(sheet(draw_glow), "detective_tablet_glow.png")


if __name__ == "__main__":
    main()
