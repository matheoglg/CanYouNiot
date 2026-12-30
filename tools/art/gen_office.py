"""Panel de la oficina NIoT (abajo a la derecha del gameplay).

Los sprites de referencia vienen remuestreados (no están en una rejilla de
píxel limpia), así que todo se compone primero a la resolución del fondo
base (864x1152) y luego se reduce de una sola vez al tamaño del panel. Así
cada animación encaja exacta sobre el fondo, sin costuras.

Salidas (assets/sprites/office/):
  base.png       fondo de la oficina, 181x216
  mia.png        Mía: 4 cuadros tecleando + 8 tomando café (un solo rect)
                 Cada cuadro se arma por capas sobre la misma mesa vacía: Mía,
                 brazo, manos y taza. Así nada queda pintado en el fondo.
  tupper.png     tuppers con LED: apagado / encendido
  letrero.png    letrero NIoT: 0 apagado, 1 encendido, 2-5 fallas
  layout.json    posición de cada parche dentro del panel
"""
import json
from pathlib import Path

import cv2
import numpy as np

from eyes import gray_eyes

ROOT = Path(__file__).resolve().parents[2]
REF = ROOT / "tools/art/ref/office"
OUT = ROOT / "assets/sprites/office"

SCALE = 0.21           # base 864x1152 -> 181x242
CROP_Y = 9             # filas recortadas arriba (en el panel)
PANEL = (181, 216)
EYES = (36, 26, 60, 40)   # los ojos de Mía dentro de su cuadro

# dónde cae cada hoja dentro del fondo base (template matching)
TYPING = dict(x=328, y=573, s=0.690)
CAFE = dict(x=246, y=560, s=1.100)
TUPPER = dict(x=635, y=960, s=1.0)
SIGN = dict(x=140, y=20, s=1.0)

# --- tomando_cafe.png, en px de la hoja (cada cuadro mide 324x366)
CAFE_DESK = 312         # desde esta fila empieza la mesa
CAFE_MIC = (66, 222)    # el micrófono está a la izquierda de x y debajo de y
CAFE_CUP_TOP = (280, 279, 260, 999, 999, 999, 279, 279)  # tapa de la taza en la mesa
CAFE_FREE = 5           # cuadro sin mano ni taza sobre la mesa
# la hoja trae restos de dibujo: un dedo suelto en el teclado (todos menos el
# primer cuadro) y un pedazo de mano sobre la falda (cuadros 3 y 4)
CAFE_FINGER = (97, 306, 115, 346)
CAFE_SLIVER = (184, 284, 246, 313)
CAFE_ARMREST = (84, 274, 130, CAFE_DESK)   # el brazo de la silla (cuadros 3 a 5)

# orden y duración de los cuadros del sorbo: la taza sube y baja pasando por el
# cuadro 5 (a medio camino) para que no salte de la mesa a la boca
SIP = [0, 1, 2, 5, 3, 4, 3, 5, 6, 7, 0]
SIP_TIME = [0.10, 0.12, 0.11, 0.10, 0.12, 0.60, 0.12, 0.11, 0.12, 0.12, 0.10]

OLD_CUP = (170, 896, 240, 1004)          # taza de la base, x0, y0, x1, y1
KEYS_X = 374            # a la izquierda la alfombrilla, a la derecha el teclado
DESK_EDGE = (902, 911)  # filas del borde de la mesa, igual en todo el ancho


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


def floor_mask(img):
    """1 donde hay baldosa del piso (azul grisáceo), 0 en lo demás."""
    hsv = cv2.cvtColor(img, cv2.COLOR_BGR2HSV)
    h, sat, v = hsv[..., 0], hsv[..., 1], hsv[..., 2]
    m = ((h >= 100) & (h <= 135) & (sat >= 18) & (v >= 50) & (v <= 150)).astype(np.uint8)
    # las juntas de las baldosas son más oscuras: se cierran para no dejar rayas
    m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8))
    m = cv2.morphologyEx(m, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
    return m


def desk_free(base, typing):
    """La base sin taza, sin Mía y sin manos: solo mesa, teclado y piso."""
    out = base.copy()
    # taza vieja: la mesa es lisa, se rellena de lado a lado
    x0, y0, x1, y1 = OLD_CUP
    a = out[y0:y1, x0 - 12:x0 - 4].astype(np.float32).mean(1, keepdims=True)
    b = out[y0:y1, x1 + 2:x1 + 7].astype(np.float32).mean(1, keepdims=True)
    t = np.linspace(0, 1, x1 - x0)[None, :, None]
    out[y0:y1, x0:x1] = (a * (1 - t) + b * t).astype(np.uint8)
    # piso detrás de Mía
    x, y = TYPING["x"], TYPING["y"]
    person = 1 - floor_mask(out)
    person = cv2.dilate(person, np.ones((7, 7), np.uint8))
    top = 600
    for r in range(top, DESK_EDGE[0]):
        tile = np.median(out[r, 594:634], 0)
        m = (person[r, x:592] > 0) | (r > 840)
        out[r, x:592][m] = tile
    # mesa y teclado: cada lado sale del cuadro en que esa mano no estorba
    s = TYPING["s"]
    keys = [cv2.resize(f, None, fx=s, fy=s, interpolation=cv2.INTER_AREA) for f in typing]
    h, w = keys[0].shape[:2]
    r0 = DESK_EDGE[0] - y
    k = KEYS_X - x
    out[y + r0:y + h, x:KEYS_X] = keys[0][r0:, :k]
    out[y + r0:y + h, KEYS_X:x + w - 4] = keys[2][r0:, k:w - 4]
    # punta de los dedos de la base, que asomaba junto a la hoja
    for r in range(DESK_EDGE[0], 953):
        out[r, 310:x + 2] = keys[0][r - y, 4]
    return out


def coffee_layers(cafe):
    """Recorta de cada cuadro lo que se mueve: (color, máscara) en px de la base."""
    cafe = [f.copy() for f in cafe]
    x0, y0, x1, y1 = CAFE_FINGER
    for f in cafe[1:]:
        t = np.linspace(0, 1, x1 - x0)[None, :, None]
        a, b = f[y0:y1, x0 - 3:x0 - 2].astype(float), f[y0:y1, x1 + 3:x1 + 4].astype(float)
        f[y0:y1, x0:x1] = (a * (1 - t) + b * t).astype(np.uint8)
    x0, y0, x1, y1 = CAFE_SLIVER
    for i in (3, 4):
        cafe[i][y0:y1, x0:x1] = cafe[CAFE_FREE][y0:y1, x0:x1]
    s, free = CAFE["s"], cafe[CAFE_FREE]
    out = []
    for i, f in enumerate(cafe):
        h, w = f.shape[:2]
        body = 1 - floor_mask(f)
        moved = np.abs(f.astype(int) - free).max(2)
        moved = (moved > 26).astype(np.uint8)
        moved = cv2.morphologyEx(moved, cv2.MORPH_CLOSE, np.ones((9, 9), np.uint8))
        moved = cv2.morphologyEx(moved, cv2.MORPH_OPEN, np.ones((5, 5), np.uint8))
        mx, my = CAFE_MIC
        m = body.copy()
        m[my:, :mx] = moved[my:, :mx]
        m[CAFE_DESK:] = moved[CAFE_DESK:]
        m[CAFE_DESK:, 116:] = 0          # de ese lado la mano es la del tecleo
        m[my:CAFE_CUP_TOP[i], :mx] = 0   # el micrófono es el de la base
        n, lab, st, _ = cv2.connectedComponentsWithStats(m)
        big = [k for k in range(1, n) if st[k, cv2.CC_STAT_AREA] > 500]
        m = np.isin(lab, big).astype(np.uint8)
        # huecos chicos (corbata, camisa) y el traje, que se confunden con el piso
        cs, _ = cv2.findContours(1 - m, cv2.RETR_LIST, cv2.CHAIN_APPROX_NONE)
        cv2.drawContours(m, [c for c in cs if cv2.contourArea(c) < 260], -1, 1, -1)
        for y in range(230, CAFE_DESK):
            xs = np.flatnonzero(m[y, mx:300]) + mx
            if len(xs):
                m[y, xs[0]:xs[-1] + 1] = 1
        if i in (3, 4, 5):
            x0, y0, x1, y1 = CAFE_ARMREST
            m[y0:y1, mx:x0] = 0
            m[y0:y1, x0:x1] = 1
        solid = m
        size = (round(w * s), round(h * s))
        out.append((cv2.resize(f, size, interpolation=cv2.INTER_CUBIC),
                    cv2.resize(solid.astype(np.float32), size, interpolation=cv2.INTER_AREA)))
    return out


def paste(dst, layer, clip=None):
    """Pega una capa del café; el monitor de la base queda delante."""
    img, m = layer
    x, y = CAFE["x"], CAFE["y"]
    h, w = m.shape
    m = m.copy()
    if clip is not None:
        m *= clip
    m[953 - y:, 302 - x:] = 0
    m = m[..., None]
    roi = dst[y:y + h, x:x + w].astype(np.float32)
    dst[y:y + h, x:x + w] = np.clip(img * m + roi * (1 - m), 0, 255).astype(np.uint8)
    return (x, y, x + w, y + h)


def shrink(img):
    """Base completa -> panel (con el recorte vertical)."""
    h = round(img.shape[0] * SCALE)
    w = round(img.shape[1] * SCALE)
    small = cv2.resize(img, (w, h), interpolation=cv2.INTER_AREA)
    # un poco de enfoque para recuperar los bordes de pixel art
    blur = cv2.GaussianBlur(small, (0, 0), 0.6)
    small = cv2.addWeighted(small, 1.5, blur, -0.5, 0)
    return level_desk(small[CROP_Y:CROP_Y + PANEL[1], :PANEL[0]].copy())


def level_desk(panel):
    """El borde de atrás de la mesa a una sola altura (la base trae un escalón)."""
    y = 180
    line, wood = np.array([38, 30, 49]), np.array([73, 86, 128])
    for x in range(34, 146):
        floor, desk = panel[y - 2, x].astype(int), panel[y + 3, x].astype(int)
        if np.abs(floor - (104, 75, 70)).max() < 26 and desk[2] - desk[0] > 30 and 95 < desk[2] < 150:
            panel[y - 1, x] = panel[y - 2, x]
            panel[y, x] = line
            panel[y + 1, x] = (wood + desk) // 2
            panel[y + 2, x] = desk
    return panel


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

    layers = coffee_layers(cafe)
    empty = desk_free(base, typing)
    # taza sola (del primer cuadro del café), para cuando Mía teclea
    only_cup = np.zeros(layers[0][1].shape, np.float32)
    only_cup[295:, :round(63 * CAFE["s"])] = 1

    # la mesa sin la taza vieja; con y sin la mano que ya trae la base
    x0, y0, x1, y1 = OLD_CUP
    base[y0:y1, x0:x1] = empty[y0:y1, x0:x1]
    no_hand = base.copy()
    no_hand[DESK_EDGE[0]:953, 300:TYPING["x"] + 8] = empty[DESK_EDGE[0]:953, 300:TYPING["x"] + 8]

    # estado por defecto: letrero encendido, tuppers apagados, Mía tecleando
    for b in (base, no_hand, empty):
        place(b, sign[1], SIGN)
        place(b, tupper[0], TUPPER)

    layout = {"size": PANEL}

    # --- Mía: un solo rectángulo que cubre tecleo y café
    rects = []
    variants = []
    for i, f in enumerate(typing):
        img = (no_hand if i < 2 else base).copy()   # 2 y 3: la mano va en el mouse
        rects.append(place(img, f, TYPING, feather=6))
        paste(img, layers[0], only_cup)
        variants.append(img)
    right = round(typing[0].shape[1] * TYPING["s"] * 0.62)
    for layer in layers:
        img = empty.copy()
        # mano derecha: la del tecleo, así no salta al tomar la taza
        t = cv2.resize(typing[0], None, fx=TYPING["s"], fy=TYPING["s"], interpolation=cv2.INTER_AREA)
        hx, hy = TYPING["x"] + right, DESK_EDGE[0] - 14
        img[hy:TYPING["y"] + t.shape[0], hx:TYPING["x"] + t.shape[1] - 6] = \
            t[hy - TYPING["y"]:, right:t.shape[1] - 6]
        rects.append(paste(img, layer))
        variants.append(img)
    union = (min(r[0] for r in rects), min(r[1] for r in rects),
             max(r[2] for r in rects), max(r[3] for r in rects))
    pr = to_panel_rect(union)
    sheet = np.hstack([shrink(v)[pr[1]:pr[3], pr[0]:pr[2]] for v in variants])
    fw = pr[2] - pr[0]
    for x in range(0, sheet.shape[1], fw):
        gray_eyes(sheet[:, x:x + fw], EYES)
    save(OUT / "mia.png", sheet)
    layout["mia"] = {"pos": pr[:2], "frame": (pr[2] - pr[0], pr[3] - pr[1]),
                     "keyboard": [0, 1], "mouse": [2, 3], "coffee": [4 + i for i in SIP], "coffee_time": SIP_TIME}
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

    # --- letrero. Los cuadros apagados de la hoja traen una placa oscura y
    # cuadrada alrededor de las letras; en su lugar el apagado se arma desde el
    # encendido: se le quita el resplandor (la parte borrosa) y las letras se
    # toman del cuadro apagado. Las fallas apagan solo la parte que falla.
    f1 = sign[1].astype(np.float32)
    f0 = sign[0].astype(np.float32)
    hsv = cv2.cvtColor(sign[1], cv2.COLOR_BGR2HSV)
    lit = ((hsv[..., 1] > 80) & (hsv[..., 2] > 100)).astype(np.uint8)
    letters = cv2.dilate(lit, np.ones((5, 5), np.uint8))
    h, w = f1.shape[:2]
    corners = np.concatenate([f1[:12, :12].reshape(-1, 3), f1[:12, -12:].reshape(-1, 3),
                              f1[-12:, :12].reshape(-1, 3), f1[-12:, -12:].reshape(-1, 3)])
    wall = np.median(corners, 0)
    off = f1 - cv2.GaussianBlur(f1, (0, 0), 8) + wall
    lm = cv2.GaussianBlur(letters.astype(np.float32), (0, 0), 0.8)[..., None]
    off = off * (1 - lm) + f0 * lm
    # el borde del cuadro vuelve a la base sin escalón
    edge = np.ones((h, w), np.float32)
    ramp = 30
    edge[:ramp] *= np.linspace(0, 1, ramp)[:, None]
    edge[-ramp:] *= np.linspace(1, 0, ramp)[:, None]
    edge[:, :ramp] *= np.linspace(0, 1, ramp)[None, :]
    edge[:, -ramp:] *= np.linspace(1, 0, ramp)[None, :]
    edge = edge[..., None]

    def mix(mask):
        return f1 * (1 - mask) + off * mask

    synth = [off]
    synth.append(f1)
    for k in (2, 3, 4):
        v = cv2.cvtColor(sign[k], cv2.COLOR_BGR2HSV)[..., 2]
        part = (lit > 0) & (v < 90)
        pm = cv2.dilate(part.astype(np.uint8), np.ones((31, 31), np.uint8)).astype(np.float32)
        pm = cv2.GaussianBlur(pm, (0, 0), 8)[..., None]
        pm = np.maximum(pm, cv2.dilate(part.astype(np.uint8), np.ones((7, 7), np.uint8))[..., None])
        synth.append(mix(pm))
    synth.append(mix(np.full((h, w, 1), 0.55, np.float32)))
    out = []
    for f in synth:
        img = base_panel_typing.copy()
        x, y = SIGN["x"], SIGN["y"]
        roi = img[y:y + h, x:x + w].astype(np.float32)
        img[y:y + h, x:x + w] = np.clip(roi + (f - f1) * edge, 0, 255).astype(np.uint8)
        r = (x, y, x + w, y + h)
        out.append(img)
    pr = to_panel_rect(r, pad=0)
    save(OUT / "letrero.png", np.hstack([shrink(v)[pr[1]:pr[3], pr[0]:pr[2]] for v in out]))
    layout["letrero"] = {"pos": pr[:2], "frame": (pr[2] - pr[0], pr[3] - pr[1])}

    panel = shrink(base_panel_typing)
    x, y = layout["mia"]["pos"]
    gray_eyes(panel[y:, x:], EYES)
    save(OUT / "base.png", panel)
    (OUT / "layout.json").write_text(json.dumps(layout, indent=1))
    print(json.dumps(layout))


if __name__ == "__main__":
    main()
