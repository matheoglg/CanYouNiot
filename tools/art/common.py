"""Utilidades compartidas para generar el pixel art del menú.

Todo se dibuja a la resolución nativa del juego (640x360) y solo con
colores de la paleta, sin antialiasing.
"""
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
PALETTE_FILE = ROOT / "assets/palettes/canyouniot_noir_menu.gpl"
OUT_MENU = ROOT / "assets/sprites/menu"

W, H = 640, 360


def load_palette(path=PALETTE_FILE):
    pal = {}
    for line in path.read_text(encoding="utf-8").splitlines():
        parts = line.split(None, 3)
        if len(parts) == 4 and parts[0].isdigit():
            r, g, b, name = int(parts[0]), int(parts[1]), int(parts[2]), parts[3].strip()
            pal[name] = (r, g, b, 255)
    return pal


P = load_palette()

# Alias cortos para no escribir los nombres largos en cada script
C = {
    "black": P["Negro Puro"],
    "noir": P["Fondo Noir"],
    "sky_top": P["Cielo Superior"],
    "sky_dither": P["Dithering Cielo"],
    "night_blue": P["Azul Nocturno"],
    "sky_mid": P["Cielo Medio"],
    "horizon": P["Horizonte Nocturno"],
    "hair_shadow": P["Sombra Cabello"],
    "purple_shadow": P["Sombra Purpura"],
    "metal": P["Poste Metalico"],
    "niot": P["NIOT Purpura Base"],
    "neon": P["NIOT Neon Realce"],
    "lamp_edge": P["Borde Luz Farola"],
    "window": P["Ventanas Amarillas"],
    "ground_lit": P["Suelo Iluminado"],
    "cone": P["Cono Farola"],
    "bulb": P["Foco Farola"],
    "cyan_shadow": P["Sombra Cian Tablet"],
    "ui": P["UI Opciones y Brillo Cian"],
    "skin_shadow": P["Sombra Piel"],
    "ui_sel": P["UI Seleccionada"],
    "title": P["Titulo CAN YOU"],
    "hair": P["Cabello Cenizo"],
    "skin": P["Piel Iluminada"],
}

CLEAR = (0, 0, 0, 0)


def canvas(w=W, h=H, fill=CLEAR):
    img = Image.new("RGBA", (w, h), fill)
    return img, ImageDraw.Draw(img)


def checker(img, box, color, phase=0, mask=None):
    """Pinta un patrón de damero (dithering 50%) dentro de box."""
    x0, y0, x1, y1 = box
    px = img.load()
    for y in range(max(0, y0), min(img.height, y1)):
        for x in range(max(0, x0), min(img.width, x1)):
            if (x + y + phase) % 2 == 0 and (mask is None or mask(x, y)):
                px[x, y] = color


def outline(img, color, diagonal=False):
    """Agrega contorno de 1px alrededor de los píxeles opacos."""
    src = img.copy().load()
    px = img.load()
    w, h = img.size
    offs = [(1, 0), (-1, 0), (0, 1), (0, -1)]
    if diagonal:
        offs += [(1, 1), (-1, -1), (1, -1), (-1, 1)]
    for y in range(h):
        for x in range(w):
            if src[x, y][3] == 0:
                for dx, dy in offs:
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3] > 0:
                        px[x, y] = color
                        break
    return img


def save(img, name, folder=OUT_MENU):
    folder.mkdir(parents=True, exist_ok=True)
    img.save(folder / name)
    print("ok", folder / name)
