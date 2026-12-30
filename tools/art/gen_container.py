"""Panel del contenedor de Cuenca (reemplaza a la oficina en el nivel 3).

Igual que gen_office: todo se arma sobre el fondo de 864x1152 y se reduce de
una sola vez. Las hojas calzan exactas sobre el fondo, pero cada cuadro trae un
parche rectangular con pixeles fuera de lugar que aquí se corrigen:
  - restos de los dedos entre el parche y el filo de la laptop
  - la sombra del brazo y de la taza cortada en línea recta
  - el vapor viejo pintado en el fondo, debajo del animado
  - ruido leve en todo el parche, que hacía parpadear el piso y la ropa

El calefactor del fondo se apaga (cool_down): en el caso está sin luz toda la
noche aunque la app diga lo contrario. Solo queda prendido su foquito.

Salidas (assets/sprites/container/): base.png, mia.png (8 tecleando + 8
tomando café), vapor.png y layout.json
"""
import json

import cv2
import numpy as np

from eyes import gray_eyes

from gen_office import CROP_Y, ROOT, SCALE, save, shrink, to_panel_rect

REF = ROOT / "tools/art/ref/container"
OUT = ROOT / "assets/sprites/container"
TYPING = (260, 580)            # esquina de cada hoja dentro del fondo
CAFE = (120, 580)
SEAM = 371                     # fila donde termina el parche (en el cuadro)
LAPTOP_EDGE = 375              # fila del filo de la laptop
CUP_BOX = (150, 820, 262, 1000)    # taza con su vapor, en el fondo
CUP_TOP = 912                  # de aquí hacia arriba es vapor
STEAM_POS = (161, 788)


def cool_down(img, center, radius, keep, dim=0.62):
    """Apaga un calefactor: quita lo naranja y baja la luz alrededor.

    center y radius: elipse del resplandor. keep: rectángulos que no se tocan.
    """
    h, w = img.shape[:2]
    yy, xx = np.mgrid[:h, :w].astype(np.float32)
    d = np.hypot((xx - center[0]) / radius[0], (yy - center[1]) / radius[1])
    k = np.clip((1.0 - d) / 0.35, 0, 1)
    for x0, y0, x1, y1 in keep:
        k[y0:y1, x0:x1] = 0
    src = img.astype(np.float32)
    # la luz que da el calefactor es lo que le sobra de rojo sobre azul
    warm = np.clip((src[..., 2] - src[..., 0] - 24) / 90, 0, 1) * k
    lum = src @ np.array([0.114, 0.587, 0.299], np.float32)
    cold = lum[..., None] * np.array([0.98, 0.97, 0.94], np.float32) * dim
    out = src * (1 - warm[..., None]) + cold * warm[..., None]
    img[:] = np.clip(out, 0, 255).astype(np.uint8)


def grid(name, cols, rows):
    im = cv2.imread(str(REF / name), cv2.IMREAD_COLOR)
    h, w = im.shape[0] // rows, im.shape[1] // cols
    return [im[r * h:(r + 1) * h, c * w:(c + 1) * w].copy() for r in range(rows) for c in range(cols)]


def diff(a, b):
    return np.abs(a.astype(np.int16) - b.astype(np.int16)).max(2)


def fix_seam(frame, base, laptop_x0):
    """Continúa los dedos y las sombras más allá del corte del parche."""
    changed = diff(frame[SEAM - 9:SEAM], base[SEAM - 9:SEAM]).max(0) > 25
    changed = cv2.dilate(changed.astype(np.uint8)[None], np.ones((1, 9), np.uint8))[0] > 0
    for x in np.flatnonzero(changed):
        if x >= laptop_x0:
            frame[SEAM:LAPTOP_EDGE, x] = frame[SEAM - 1, x]
    # sobre la mesa: la sombra se apaga de a poco en vez de cortarse
    fade = 16
    above = frame[SEAM - 3:SEAM, :laptop_x0].astype(np.float32).mean(0)
    below = base[SEAM - 3:SEAM, :laptop_x0].astype(np.float32).mean(0)
    ratio = np.clip(above / np.maximum(below, 1), 0.4, 1.0)
    ratio = cv2.blur(ratio[None], (21, 1))[0]
    for x in range(laptop_x0):
        r = ratio[x]
        if r.mean() > 0.98 or diff(frame[SEAM:SEAM + 4, x:x + 1], base[SEAM:SEAM + 4, x:x + 1]).max() > 14:
            continue
        for k in range(fade):
            frame[SEAM + k, x] = base[SEAM + k, x] * (r + (1 - r) * k / fade)
    # y el óvalo de la taza, cortado en su lado derecho
    edge = 155
    for y in range(SEAM, 420):
        ratio = np.clip(frame[y, edge - 4:edge].astype(np.float32).mean(0)
                        / np.maximum(base[y, edge - 4:edge].astype(np.float32).mean(0), 1), 0.4, 1.0)
        if laptop_x0 > edge and ratio.mean() < 0.96:
            for k in range(14):
                now = frame[y, edge + k].astype(np.float32)
                frame[y, edge + k] = np.minimum(now, base[y, edge + k] * (ratio + (1 - ratio) * k / 14))


def real_change(frame, base):
    """1 donde el cuadro cambia de verdad; el ruido del parche queda fuera."""
    d = cv2.GaussianBlur(diff(frame, base).astype(np.float32), (0, 0), 1.2)
    weak = (d > 9).astype(np.uint8)
    n, lab, st, _ = cv2.connectedComponentsWithStats(weak)
    keep = np.zeros_like(weak)
    for i in range(1, n):
        part = lab == i
        if st[i, cv2.CC_STAT_AREA] >= 60 and d[part].max() > 32:
            keep[part] = 1
    return cv2.dilate(cv2.morphologyEx(keep, cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8)), np.ones((3, 3), np.uint8))


def paste(base, clean, frame, at, extra=None):
    x, y = at
    h, w = frame.shape[:2]
    m = real_change(frame, base[y:y + h, x:x + w])
    if extra is not None:
        m[extra] = 0
    out = clean.copy()
    out[y:y + h, x:x + w][m > 0] = frame[m > 0]
    return out


def main():
    base = cv2.imread(str(REF / "fondo.png"), cv2.IMREAD_COLOR)
    typing, cafe = grid("tecleando.png", 4, 2), grid("tomando_cafe.png", 4, 2)
    tx, ty = TYPING
    cx, cy = CAFE

    # fondo sin el vapor pintado: el del cuadro en que la taza no está
    clean = base.copy()
    x0, y0, x1, _ = CUP_BOX
    empty = cafe[4]
    clean[y0:CUP_TOP, x0:x1] = empty[y0 - cy:CUP_TOP - cy, x0 - cx:x1 - cx]
    cool_down(clean, (600, 285), (105, 85), [(625, 295, 641, 314)])

    variants = []
    for f in typing:
        fix_seam(f, base[ty:ty + 500, tx:tx + 390], 40)
        variants.append(paste(base, clean, f, TYPING))
    for i, f in enumerate(cafe):
        fix_seam(f, base[cy:cy + 500, cx:cx + 530], 180)
        specks = np.zeros(f.shape[:2], bool)
        if 3 <= i <= 5:
            specks[:150, :282] = True      # motas sueltas sobre el piso
        variants.append(paste(base, clean, f, CAFE, specks))

    pr = to_panel_rect((cx, cy, cx + 530, cy + 500))
    cells = [shrink(v)[pr[1]:pr[3], pr[0]:pr[2]].copy() for v in variants]
    for c in cells:
        gray_eyes(c, (62, 24, 84, 34))
    save(OUT / "mia.png", np.hstack(cells))
    save(OUT / "base.png", shrink(clean))

    # vapor animado (con transparencia), en su sitio sobre la taza
    sheet = cv2.imread(str(REF / "vapor.png"), cv2.IMREAD_UNCHANGED).astype(np.float32)
    n = 6
    w = sheet.shape[1] // n
    sx, sy = STEAM_POS
    sr = to_panel_rect((sx, sy, sx + w, sy + sheet.shape[0]), pad=0)
    out = []
    for i in range(n):
        full = np.zeros((*base.shape[:2], 4), np.float32)
        full[sy:sy + sheet.shape[0], sx:sx + w] = sheet[:, i * w:(i + 1) * w]
        full[..., :3] *= full[..., 3:] / 255
        small = cv2.resize(full, (round(base.shape[1] * SCALE), round(base.shape[0] * SCALE)),
                           interpolation=cv2.INTER_AREA)[CROP_Y:]
        a = small[..., 3:]
        small[..., :3] = np.where(a > 0, small[..., :3] * 255 / np.maximum(a, 1e-3), 0)
        small[..., 3:] = np.minimum(a * 1.5, 255)
        out.append(np.clip(small[sr[1]:sr[3], sr[0]:sr[2]], 0, 255).astype(np.uint8))
    save(OUT / "vapor.png", np.hstack(out))

    cup = to_panel_rect((160, 900, 240, 990), pad=1)
    layout = {
        "mia": {"pos": pr[:2], "frame": (pr[2] - pr[0], pr[3] - pr[1]), "keyboard": list(range(8)),
                "mouse": [], "coffee": list(range(8, 16)), "frames": 16},
        "vapor": {"pos": sr[:2], "frame": (sr[2] - sr[0], sr[3] - sr[1]), "frames": n},
        "taza": [cup[0], cup[1], cup[2] - cup[0], cup[3] - cup[1]],
    }
    (OUT / "layout.json").write_text(json.dumps(layout, indent=1) + "\n")
    print(json.dumps(layout))
    return variants, clean


if __name__ == "__main__":
    main()
