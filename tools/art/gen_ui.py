"""Textos del menú renderizados con la fuente m5x7 (Daniel Linssen).

Cada opción se exporta en 3 estados para usarla en un TextureButton:
normal, seleccionada y deshabilitada.
"""
from PIL import Image, ImageDraw, ImageFont

from common import C, CLEAR, ROOT, save

FONT = ROOT / "assets/fonts/m5x7.ttf"
FONT_SIZE = 16  # tamaño nativo de m5x7: 1 unidad = 1 pixel
SCALE = 2

WORDS = {
    "play": "Jugar",
    "continue": "Continuar",
    "options": "Opciones",
    "credits": "Créditos",
    "quit": "Salir",
}


def render(text, color, shadow=C["black"], scale=SCALE):
    """Texto en m5x7 sin suavizado, con sombra de 1px y escalado entero."""
    font = ImageFont.truetype(str(FONT), FONT_SIZE)
    x0, _, x1, _ = font.getbbox(text)
    _, y0, _, y1 = font.getbbox("ÁÉÓpgj¿")  # misma altura para todas las palabras
    mask = Image.new("L", (x1 - x0, y1 - y0 + 1), 0)
    d = ImageDraw.Draw(mask)
    d.fontmode = "1"
    d.text((-x0, -y0), text, font=font, fill=255)
    img = Image.new("RGBA", mask.size, CLEAR)
    sh = mask.crop((0, 0, mask.width, mask.height - 1))
    img.paste(Image.new("RGBA", sh.size, shadow), (0, 1), sh)
    img.paste(Image.new("RGBA", mask.size, color), (0, 0), mask)
    return img.resize((img.width * scale, img.height * scale), Image.NEAREST)


def main():
    for key, word in WORDS.items():
        save(render(word, C["ui"]), f"btn_{key}_normal.png")
        save(render(word, C["ui_sel"]), f"btn_{key}_hover.png")
        save(render(word, C["niot"], shadow=C["noir"]), f"btn_{key}_disabled.png")
    save(render("Próximamente", C["neon"]), "toast_coming_soon.png")


if __name__ == "__main__":
    main()
