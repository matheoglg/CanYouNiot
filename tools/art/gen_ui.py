"""Textos del menú con una fuente pixel dibujada a mano.

Cada opción se exporta en 3 estados para usarla en un TextureButton:
normal, seleccionada y deshabilitada.
"""
from PIL import Image

from common import C, CLEAR, save

# Glifos de 9 filas: 0-6 sobre la línea base, 7-8 descendentes.
# Minúsculas usan las filas 2-6. "." = vacío, "#" = tinta.
GLYPHS = {
    "J": ["..###", "...#.", "...#.", "...#.", "...#.", "#..#.", ".##.."],
    "C": [".###", "#...", "#...", "#...", "#...", "#...", ".###"],
    "O": [".##.", "#..#", "#..#", "#..#", "#..#", "#..#", ".##."],
    "S": [".###", "#...", "#...", ".##.", "...#", "...#", "###."],
    "P": ["###.", "#..#", "#..#", "###.", "#...", "#...", "#..."],
    "a": ["", "", ".##.", "...#", ".###", "#..#", ".###"],
    "c": ["", "", ".###", "#...", "#...", "#...", ".###"],
    "d": ["...#", "...#", ".###", "#..#", "#..#", "#..#", ".###"],
    "e": ["", "", ".##.", "#..#", "####", "#...", ".###"],
    "é": ["..#.", ".#..", ".##.", "#..#", "####", "#...", ".###"],
    "g": ["", "", ".###", "#..#", "#..#", "#..#", ".###", "...#", ".##."],
    "i": ["#", "", "#", "#", "#", "#", "#"],
    "l": ["#.", "#.", "#.", "#.", "#.", "#.", ".#"],
    "m": ["", "", "####.", "#.#.#", "#.#.#", "#.#.#", "#.#.#"],
    "n": ["", "", "###.", "#..#", "#..#", "#..#", "#..#"],
    "o": ["", "", ".##.", "#..#", "#..#", "#..#", ".##."],
    "ó": ["..#.", ".#..", ".##.", "#..#", "#..#", "#..#", ".##."],
    "p": ["", "", "###.", "#..#", "#..#", "#..#", "###.", "#...", "#..."],
    "r": ["", "", "#.##", "##..", "#...", "#...", "#..."],
    "s": ["", "", ".###", "#...", ".##.", "...#", "###."],
    "t": ["", ".#..", "###.", ".#..", ".#..", ".#..", "..##"],
    "u": ["", "", "#..#", "#..#", "#..#", "#..#", ".###"],
    "x": ["", "", "#..#", "#..#", ".##.", "#..#", "#..#"],
    " ": ["...", "", "", "", "", "", ""],
}
ROWS = 9
SCALE = 2

WORDS = {
    "play": "Jugar",
    "continue": "Continuar",
    "options": "Opciones",
    "credits": "Créditos",
    "quit": "Salir",
}


def glyph_width(rows):
    return max(len(r) for r in rows)


def render(text, color, shadow=C["black"], scale=SCALE):
    width = sum(glyph_width(GLYPHS[ch]) + 1 for ch in text) - 1
    img = Image.new("RGBA", (width, ROWS + 1), CLEAR)
    px = img.load()
    x = 0
    for ch in text:
        rows = GLYPHS[ch]
        for y, row in enumerate(rows):
            for dx, v in enumerate(row):
                if v == "#":
                    px[x + dx, y + 1] = shadow  # sombra 1px abajo
        x += glyph_width(rows) + 1
    x = 0
    for ch in text:
        rows = GLYPHS[ch]
        for y, row in enumerate(rows):
            for dx, v in enumerate(row):
                if v == "#":
                    px[x + dx, y] = color
        x += glyph_width(rows) + 1
    return img.resize((img.width * scale, img.height * scale), Image.NEAREST)


def main():
    for key, word in WORDS.items():
        save(render(word, C["ui"]), f"btn_{key}_normal.png")
        save(render(word, C["ui_sel"]), f"btn_{key}_hover.png")
        save(render(word, C["niot"], shadow=C["noir"]), f"btn_{key}_disabled.png")
    save(render("Próximamente", C["neon"]), "toast_coming_soon.png")


if __name__ == "__main__":
    main()
