"""Panel de la oficina NIoT (abajo a la derecha del gameplay).

Los sprites de referencia vienen remuestreados (no están en una rejilla de
píxel limpia), así que todo se compone primero a la resolución del fondo
base (864x1152) y luego se reduce de una sola vez al tamaño del panel. Así
cada animación encaja exacta sobre el fondo, sin costuras.

Salidas (assets/sprites/office/):
  base.png       fondo de la oficina, 181x216
  mia.png        Mía: 4 cuadros tecleando + 8 tomando café (un solo rect)
  tupper.png     tuppers con LED: apagado / encendido
  letrero.png    letrero NIoT: 0 apagado, 1 encendido, 2-5 fallas
  layout.json    posición de cada parche dentro del panel
"""
import json
from pathlib import Path

import cv2
import numpy as np

ROOT = Path(__file__).resolve().parents[2]
REF = ROOT / "tools/art/ref/office"
OUT = ROOT / "assets/sprites/office"

SCALE = 0.21           # base 864x1152 -> 181x242
CROP_Y = 9             # filas recortadas arriba (en el panel)
PANEL = (181, 216)

# dónde cae cada hoja dentro del fondo base (template matching)
TYPING = dict(x=328, y=573, s=0.690)
CAFE = dict(x=246, y=560, s=1.100)
TUPPER = dict(x=635, y=960, s=1.0)
SIGN = dict(x=140, y=20, s=1.0)

# taza de la base (se borra) y taza del cuadro 0 del café (se pega)
OLD_CUP = (176, 900, 244, 1000)          # x0, y0, x1, y1 en la base
NEW_CUP = (250, 862, 322, 963)


def frames(path, n):
    im = cv2.imread(str(path), cv2.IMREAD_COLOR)
    w = im.shape[1] / n
    return [im[:, round(i * w):round((i + 1) * w)] for i in range(n)]


def place(dst, src, spec, feather=0):
    """Pega src escalado en dst; feather suaviza los bordes del parche."""
    s = spec["s"]
    t = src if s == 1.0 else cv2.resize(src, None, fx=s, fy=s, interpolation=cv2.INTER_AREA)
    h, w = t.shape[:2]
    x, y = spec["x"], spec["y"]
    if feather:
        m = np.zeros((h, w), np.float32)
        m[feather:-feather, feather:-feather] = 1
        m = cv2.GaussianBlur(m, (0, 0), feather / 2)[..., None]
        roi = dst[y:y + h, x:x + w].astype(np.float32)
        dst[y:y + h, x:x + w] = (t * m + roi * (1 - m)).astype(np.uint8)
    else:
        dst[y:y + h, x:x + w] = t
    return (x, y, x + w, y + h)


def shrink(img):
    """Base completa -> panel (con el recorte vertical)."""
    h = round(img.shape[0] * SCALE)
    w = round(img.shape[1] * SCALE)
    small = cv2.resize(img, (w, h), interpolation=cv2.INTER_AREA)
    # un poco de enfoque para recuperar los bordes de pixel art
    blur = cv2.GaussianBlur(small, (0, 0), 0.6)
    small = cv2.addWeighted(small, 1.5, blur, -0.5, 0)
    return small[CROP_Y:CROP_Y + PANEL[1], :PANEL[0]]


def to_panel_rect(r, pad=2):
    x0, y0, x1, y1 = r
    px0 = max(0, int(x0 * SCALE) - pad)
    py0 = max(0, int(y0 * SCALE) - CROP_Y - pad)
    px1 = min(PANEL[0], int(np.ceil(x1 * SCALE)) + pad)
    py1 = min(PANEL[1], int(np.ceil(y1 * SCALE)) - CROP_Y + pad)
    return px0, py0, px1, py1


def save(path, img):
    path.parent.mkdir(parents=True, exist_ok=True)
    cv2.imwrite(str(path), img)


def main():
    base = cv2.imread(str(REF / "fondo_base.png"), cv2.IMREAD_COLOR)
    typing = frames(REF / "mia_typeando.jpg", 4)
    cafe = frames(REF / "tomando_cafe.png", 8)
    tupper = frames(REF / "leds_tupper.png", 2)
    sign = frames(REF / "letrero_niot.png", 6)

    # La taza del café está más cerca de Mía que la de la base: se borra la
    # vieja y se deja la del cuadro 0 del café, así no salta al tomar.
    x0, y0, x1, y1 = OLD_CUP
    mask = np.zeros(base.shape[:2], np.uint8)
    mask[y0:y1, x0:x1] = 255
    base = cv2.inpaint(base, mask, 6, cv2.INPAINT_TELEA)
    cafe0 = base.copy()
    place(cafe0, cafe[0], CAFE)
    nx0, ny0, nx1, ny1 = NEW_CUP
    m = np.zeros((ny1 - ny0, nx1 - nx0), np.float32)
    m[4:-4, 4:-4] = 1
    m = cv2.GaussianBlur(m, (0, 0), 2)[..., None]
    roi = base[ny0:ny1, nx0:nx1].astype(np.float32)
    base[ny0:ny1, nx0:nx1] = (cafe0[ny0:ny1, nx0:nx1] * m + roi * (1 - m)).astype(np.uint8)

    # estado por defecto: letrero encendido, tuppers apagados, Mía tecleando
    place(base, sign[1], SIGN)
    place(base, tupper[0], TUPPER)

    layout = {"size": PANEL}

    # --- Mía: un solo rectángulo que cubre tecleo y café
    rects = []
    variants = []
    for f in typing:
        img = base.copy()
        rects.append(place(img, f, TYPING, feather=6))
        variants.append(img)
    for f in cafe:
        img = base.copy()
        place(img, typing[0], TYPING, feather=6)
        rects.append(place(img, f, CAFE, feather=6))
        variants.append(img)
    union = (min(r[0] for r in rects), min(r[1] for r in rects),
             max(r[2] for r in rects), max(r[3] for r in rects))
    pr = to_panel_rect(union)
    sheet = np.hstack([shrink(v)[pr[1]:pr[3], pr[0]:pr[2]] for v in variants])
    save(OUT / "mia.png", sheet)
    layout["mia"] = {"pos": pr[:2], "frame": (pr[2] - pr[0], pr[3] - pr[1]),
                     "typing": [0, 1, 2, 3], "coffee": list(range(4, 12))}
    base_panel_typing = variants[0]

    # --- tuppers
    out = []
    for f in tupper:
        img = base_panel_typing.copy()
        r = place(img, f, TUPPER)
        out.append(img)
    pr = to_panel_rect(r)
    save(OUT / "tupper.png", np.hstack([shrink(v)[pr[1]:pr[3], pr[0]:pr[2]] for v in out]))
    layout["tupper"] = {"pos": pr[:2], "frame": (pr[2] - pr[0], pr[3] - pr[1])}

    # --- letrero
    out = []
    for f in sign:
        img = base_panel_typing.copy()
        r = place(img, f, SIGN)
        out.append(img)
    pr = to_panel_rect(r, pad=0)
    save(OUT / "letrero.png", np.hstack([shrink(v)[pr[1]:pr[3], pr[0]:pr[2]] for v in out]))
    layout["letrero"] = {"pos": pr[:2], "frame": (pr[2] - pr[0], pr[3] - pr[1])}

    save(OUT / "base.png", shrink(base_panel_typing))
    (OUT / "layout.json").write_text(json.dumps(layout, indent=1))
    print(json.dumps(layout))


if __name__ == "__main__":
    main()
