"""Importa las ilustraciones animadas de las escenas de historia.

La referencia puede ser:
  - una tira de cuadros de 672x378: se recortan al centro a 640x360 (la
    resolución del juego) sin reescalar, para que los pixeles queden nítidos.
  - una cuadrícula de cuadros de 1024x576: se copia tal cual y la escena la
    muestra a la resolución de la ventana, sin perder detalle.
  - una cuadrícula de cuadros de 640x360, en una o varias hojas
    (Escena_<Nombre>_hoja1.png, _hoja2.png...): se apilan en orden.

  - una cuadrícula de cuadros de 480x270 o 448x252: también se copia tal cual.

Entrada: tools/art/ref/scenes/Escena_<Nombre>.png
Salida:  assets/sprites/scenes/<nombre>.png  (640x360 en fila, o la cuadrícula tal cual)
"""
import numpy as np
from PIL import Image

from common import H, ROOT, W, save
from gen_container import cool_down
import eyes
import scene_fix

SRC = ROOT / "tools/art/ref/scenes"
OUT = ROOT / "assets/sprites/scenes"
FRAME_W, FRAME_H = 672, 378
HD_W, HD_H = 1024, 576
SMALL_W, SMALL_H = 448, 252
MID_W, MID_H = 480, 270


def heater_off(sheet):
    """Interior del contenedor: el calefactor va apagado (es la pista del caso 3)."""
    a = np.array(sheet)[..., ::-1]
    cells = [a[y:y + H, x:x + W] for y in range(0, a.shape[0], H) for x in range(0, a.shape[1], W)]
    still = np.median(np.stack([c[195:360, 380:580] for c in cells]), 0).astype(np.uint8)
    yy, xx = np.mgrid[195:360, 380:580]
    # quietos: la rejilla, el aire caliente de encima y la luz en el piso
    frozen = ((xx >= 486) & (yy >= 215)) | (yy >= 275)
    for c in cells:
        c[195:360, 380:580][frozen] = still[frozen]
        cool_down(c, (490, 290), (75, 75), [(495, 311, 507, 325)], 0.5)
    return Image.fromarray(a[..., ::-1])


def gray(sheet, name, w, h):
    """Ojos de Mía en gris, menos en las escenas donde van azules (ver eyes.py)."""
    if name not in eyes.SCENES:
        return sheet
    return Image.fromarray(eyes.gray_sheet(np.array(sheet), name, w, h))


def main():
    for path in sorted(SRC.glob("Escena_*_hoja1.png")):
        stem = path.stem.removesuffix("_hoja1")
        sheets = [Image.open(p).convert("RGB") for p in sorted(SRC.glob(stem + "_hoja*.png"))]
        out = Image.new("RGB", (sheets[0].width, sum(s.height for s in sheets)))
        y = 0
        for s in sheets:
            out.paste(s, (0, y))
            y += s.height
        if stem == "Escena_Interior":
            out = heater_off(out)
        if stem.removeprefix("Escena_").lower() in scene_fix.FIXES:
            out = Image.fromarray(scene_fix.fix(stem.removeprefix("Escena_").lower(), np.array(out), W, H).copy())
        name = stem.removeprefix("Escena_").lower()
        save(gray(out, name, W, H), name + ".png", OUT)
        print(f"  {out.width // W * (out.height // H)} cuadros en {len(sheets)} hojas")
    for path in sorted(SRC.glob("Escena_*.png")):
        if "_hoja" in path.stem:
            continue
        strip = Image.open(path).convert("RGB")
        name = path.stem.removeprefix("Escena_").lower() + ".png"
        for w, h in ((HD_W, HD_H), (MID_W, MID_H), (SMALL_W, SMALL_H)):
            if strip.height % h == 0 and strip.width % w == 0:
                save(gray(strip, name.removesuffix(".png"), w, h), name, OUT)
                print(f"  {strip.width // w * (strip.height // h)} cuadros de {w}x{h}")
                break
        else:
            import_strip(strip, name)


def import_strip(strip, name):
    frames = strip.width // FRAME_W
    dx, dy = (FRAME_W - W) // 2, (FRAME_H - H) // 2
    sheet = Image.new("RGB", (W * frames, H))
    for i in range(frames):
        box = (i * FRAME_W + dx, dy, i * FRAME_W + dx + W, dy + H)
        sheet.paste(strip.crop(box), (i * W, 0))
    save(gray(sheet, name.removesuffix(".png"), W, H), name, OUT)
    print(f"  {frames} cuadros")


if __name__ == "__main__":
    main()
