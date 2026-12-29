"""Importa las ilustraciones animadas de las escenas de historia.

La referencia puede ser:
  - una tira de cuadros de 672x378: se recortan al centro a 640x360 (la
    resolución del juego) sin reescalar, para que los pixeles queden nítidos.
  - una cuadrícula de cuadros de 1024x576: se copia tal cual y la escena la
    muestra a la resolución de la ventana, sin perder detalle.
  - una cuadrícula de cuadros de 640x360, en una o varias hojas
    (Escena_<Nombre>_hoja1.png, _hoja2.png...): se apilan en orden.

Entrada: tools/art/ref/scenes/Escena_<Nombre>.png
Salida:  assets/sprites/scenes/<nombre>.png  (640x360 en fila, o la cuadrícula tal cual)
"""
from PIL import Image

from common import H, ROOT, W, save

SRC = ROOT / "tools/art/ref/scenes"
OUT = ROOT / "assets/sprites/scenes"
FRAME_W, FRAME_H = 672, 378
HD_W, HD_H = 1024, 576


def main():
    for path in sorted(SRC.glob("Escena_*_hoja1.png")):
        stem = path.stem.removesuffix("_hoja1")
        sheets = [Image.open(p).convert("RGB") for p in sorted(SRC.glob(stem + "_hoja*.png"))]
        out = Image.new("RGB", (sheets[0].width, sum(s.height for s in sheets)))
        y = 0
        for s in sheets:
            out.paste(s, (0, y))
            y += s.height
        save(out, stem.removeprefix("Escena_").lower() + ".png", OUT)
        print(f"  {out.width // W * (out.height // H)} cuadros en {len(sheets)} hojas")
    for path in sorted(SRC.glob("Escena_*.png")):
        if "_hoja" in path.stem:
            continue
        strip = Image.open(path).convert("RGB")
        name = path.stem.removeprefix("Escena_").lower() + ".png"
        if strip.height % HD_H == 0 and strip.width % HD_W == 0:
            save(strip, name, OUT)
            print(f"  {strip.width // HD_W * (strip.height // HD_H)} cuadros HD")
            continue
        frames = strip.width // FRAME_W
        dx, dy = (FRAME_W - W) // 2, (FRAME_H - H) // 2
        sheet = Image.new("RGB", (W * frames, H))
        for i in range(frames):
            box = (i * FRAME_W + dx, dy, i * FRAME_W + dx + W, dy + H)
            sheet.paste(strip.crop(box), (i * W, 0))
        save(sheet, name, OUT)
        print(f"  {frames} cuadros")


if __name__ == "__main__":
    main()
