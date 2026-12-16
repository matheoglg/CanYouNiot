"""Importa las ilustraciones animadas de las escenas de historia.

La referencia es una tira horizontal de cuadros de 672x378. Cada cuadro se
recorta al centro a 640x360 (la resolución del juego) sin reescalar, para
que los pixeles queden nítidos.

Entrada: tools/art/ref/scenes/Escena_<Nombre>.png
Salida:  assets/sprites/scenes/<nombre>.png  (cuadros de 640x360 en fila)
"""
from PIL import Image

from common import H, ROOT, W, save

SRC = ROOT / "tools/art/ref/scenes"
OUT = ROOT / "assets/sprites/scenes"
FRAME_W, FRAME_H = 672, 378


def main():
    for path in sorted(SRC.glob("Escena_*.png")):
        strip = Image.open(path).convert("RGB")
        frames = strip.width // FRAME_W
        dx, dy = (FRAME_W - W) // 2, (FRAME_H - H) // 2
        sheet = Image.new("RGB", (W * frames, H))
        for i in range(frames):
            box = (i * FRAME_W + dx, dy, i * FRAME_W + dx + W, dy + H)
            sheet.paste(strip.crop(box), (i * W, 0))
        save(sheet, path.stem.removeprefix("Escena_").lower() + ".png", OUT)
        print(f"  {frames} cuadros")


if __name__ == "__main__":
    main()
