"""Arreglos de las ilustraciones de historia que import_scene.py importa.

Las hojas originales mueven a los personajes por fracciones de pixel, y eso
mezcla colores vecinos: caras borrosas en unos cuadros y nítidas en otros. Aquí
cada cuadro se vuelve a armar solo con pixeles de un cuadro nítido de la misma
hoja, corridos una cantidad entera (crisp). El movimiento es el mismo.

Los parpadeos originales dejaban dibujado el contorno del ojo abierto; se
pintan de nuevo sobre el cuadro nítido: párpado de color piel y una sola línea.
"""
import cv2
import numpy as np


# --- Herramientas -------------------------------------------------------------

def crisp(frames, box, refs, variants=None, face=None, reach=2, win=5, pen=1.2, limit=None):
    """Rearma la zona box de cada cuadro con pixeles de los cuadros refs.

    variants: {cuadro: {ref: imagen}} usa otra versión del ref (ojos cerrados)
    con el mismo corrimiento. face: rectángulo que se mueve como una sola pieza
    (ojos y boca), para que no se partan las líneas. limit: si nada se parece, deja el pixel original.
    """
    x0, y0, x1, y1 = box
    pad = reach + win
    X0, Y0 = max(0, x0 - pad), max(0, y0 - pad)
    area = (slice(Y0, y1 + pad), slice(X0, x1 + pad))
    inner = (slice(y0 - Y0, y1 - Y0), slice(x0 - X0, x1 - X0))
    moves = [(r, dy, dx) for r in refs for dy in range(-reach, reach + 1)
             for dx in range(-reach, reach + 1) if abs(dx) + abs(dy) <= reach + 1]
    look = [np.roll(refs[r][area], (dy, dx), (0, 1)) for r, dy, dx in moves]
    out = []
    for k, f in enumerate(frames):
        g = f[area].astype(np.float32)
        best = np.full(g.shape[:2], 1e9, np.float32)
        new = f[area].copy()
        alt = (variants or {}).get(k)
        for (r, dy, dx), c in zip(moves, look):
            cost = cv2.blur(np.abs(g - c).mean(2), (win, win)) + pen * (abs(dx) + abs(dy))
            m = cost < best
            best[m] = cost[m]
            new[m] = c[m]
        if limit is not None:
            far = cv2.blur(np.abs(g - new).mean(2), (3, 3)) > limit
            far = cv2.dilate(far.astype(np.uint8), np.ones((3, 3), np.uint8)) > 0
            new[far] = f[area][far]
        if face:
            fa = (slice(face[1] - Y0, face[3] - Y0), slice(face[0] - X0, face[2] - X0))
            r, dy, dx = min(zip(moves, look), key=lambda q: np.minimum(
                np.abs(g[fa] - q[1][fa]).mean(2), 60).mean() + 0.3 * (abs(q[0][1]) + abs(q[0][2])))[0]
            new[fa] = np.roll((alt or refs)[r][area], (dy, dx), (0, 1))[fa]
        o = f.copy()
        o[y0:y1, x0:x1] = new[inner]
        out.append(o)
    return out


def lids(img, eyes, skin, lash, close):
    """Baja los párpados. eyes: lista de dict con
      box     zona del ojo abierto, se tapa con piel
      shut    fila de la pestaña en cada columna, con el ojo cerrado
      half    lo mismo a medio cerrar (debajo sigue el ojo abierto)
    Una columna None no lleva pestaña."""
    out = img.copy()
    skin, lash = np.array(skin, float), np.array(lash, float)
    crease, soft = skin * (0.86, 0.88, 0.94), skin * 0.45 + lash * 0.55
    for e in eyes:
        x0, y0, x1, y1 = e["box"]
        rows = e["shut" if close else "half"]
        last = [i for i, y in enumerate(rows) if y is not None] or [0]
        for i, y in enumerate(rows):
            x = x0 + i
            out[y0:(y1 if close or y is None else y - 1) + 1, x] = skin
            if y is None:
                continue
            tip = i in (last[0], last[-1])
            out[y, x] = soft if tip else lash
            if close and not tip and last[0] + 1 < i < last[-1] - 1:
                out[y - 3, x] = crease   # pliegue del párpado
    return out


def blink(at, refs, eyes, skin, lash, hold=1):
    """Cuadros de un parpadeo que empieza en at: medio, cerrado (hold), medio."""
    v = {}
    half = {r: lids(i, eyes, skin, lash, False) for r, i in refs.items()}
    shut = {r: lids(i, eyes, skin, lash, True) for r, i in refs.items()}
    for a in at:
        v[a] = half
        v.update({a + 1 + i: shut for i in range(hold)})
        v[a + 1 + hold] = half
    return v


# --- Tren ---------------------------------------------------------------------

GLASS_TOP, GLASS_LOW = np.array([33, 20, 18]), np.array([44, 29, 21])
SHINE = np.array([56, 43, 42])


def train_plate(frames):
    """El vagón quieto, sin luces ni destellos y sin los reflejos del vidrio."""
    plate = np.median(np.stack(frames), 0).astype(np.uint8)
    # borde de Mía contra el vidrio de la derecha
    ys = [100, 105, 110, 115, 120, 125, 130, 135, 140, 145, 150, 155, 160, 165, 170, 176]
    xs = [510, 510, 511, 513, 515, 518, 521, 523, 526, 527, 531, 534, 537, 540, 543, 547]
    for y in range(97, 176):
        edge = int(np.interp(y, ys, xs))
        right = int(np.interp(y, [50, 170], [593, 602]))
        if y > np.interp(edge, [545, 604], [173, 167]):
            edge = max(edge, 1000)
        for x in range(edge, right):
            if y > np.interp(x, [545, 604], [173, 167]):
                break
            if x < edge + 12 and int(plate[y, x, 2]) > int(plate[y, x, 0]) + (0 if y < 140 else 8):
                continue   # mechones sueltos
            plate[y, x] = glass(x, y)
    # del otro lado de Mía: silueta oscura junto a su pelo
    for y in range(120, 188):
        for x in range(419, 442):
            b, g, r = (int(v) for v in plate[y, x])
            if b >= r and max(b, g, r) < 50:
                plate[y, x] = GLASS_TOP if y < 150 + (x + y) % 2 else GLASS_LOW
    return plate


def glass(x, y):
    left = np.interp(y, [55, 130, 176], [578, 529, 499])
    right = np.interp(y, [62, 113, 176], [594, 557, 511])
    base = GLASS_LOW if y > 134 + (x // 2 + y) % 3 else GLASS_TOP
    if left <= x < right:
        k = 1.0 if y < 122 else 0.6 if y < 146 else 0.35
        return (base + (SHINE - base) * k).astype(np.uint8)
    return base.astype(np.uint8)


def fix_train(frames):
    plate = train_plate(frames)
    med = np.median(np.stack(frames), 0)
    dark = (med.max(2) < 62) & (med[..., 0] >= med[..., 2] - 2)
    changed = np.abs(plate.astype(int) - med).max(2) > 0
    H, W = plate.shape[:2]
    yy, xx = np.mgrid[:H, :W]
    panes = ((xx > 412) & (xx < 606) & (yy < 180)) | ((xx > 258) & (xx < 384) & (yy < 206)) | \
            ((xx < 176) & (yy > 110) & (yy < 232))
    band = ((xx > 412) & (yy > 132)) | ((xx > 258) & (xx < 384) & (yy > 150)) | ((xx < 176) & (yy > 190))

    def clean(f):
        """Un cuadro sin luces de fuera ni reflejos."""
        o = f.copy()
        m = panes & (dark | changed)
        o[m] = plate[m]
        # luces pegadas al borde de los personajes
        m = panes & band & (f.max(2) > 90) & (f.max(2).astype(int) - med.max(2) > 30)
        o[m] = plate[m]
        return o

    base = [clean(f) for f in frames]
    lash = (18, 16, 26)
    # el vagón queda quieto salvo las agarraderas; los personajes van por partes
    out = []
    for f, b in zip(frames, base):
        o = b.copy()
        lit = panes & band & (dark | changed) & (f.max(2) > 90) & \
            (f.max(2).astype(int) - med.max(2) > 30)
        o[lit] = f[lit]
        out.append(o)

    dome = {0: base[0], 36: base[36]}
    eyes = [dict(box=(199, 138, 209, 144), shut=[None, 142, 143, 143, 143, 143, 143, 143, 143, 142, None],
                 half=[None, 141, 140, 140, 140, 140, 140, 140, 140, 141, None]),
            dict(box=(220, 138, 226, 145), shut=[142, 143, 144, 144, 144, 143, 142],
                 half=[142, 141, 141, 141, 141, 141, 142])]
    out = crisp(out, (150, 95, 255, 300), dome, blink((7, 31), dome, eyes, (200, 221, 254), lash),
                face=(197, 131, 229, 163))
    presi = {6: base[6]}
    eyes = [dict(box=(324, 116, 329, 120), shut=[118, 119, 119, 119, 119, 118], half=[117] * 6),
            dict(box=(342, 114, 351, 118), shut=[116, 117, 117, 118, 118, 118, 117, 117, 116, None],
                 half=[None] + [115] * 8 + [None])]
    out = crisp(out, (268, 70, 412, 300), presi, blink((15, 40), presi, eyes, (143, 194, 253), lash),
                face=(323, 108, 362, 140))
    mia = {6: base[6]}
    eyes = [dict(box=(444, 105, 453, 112), shut=[None, 109, 110, 110, 110, 110, 110, 109, None, None],
                 half=[None, 108, 107, 107, 107, 107, 107, 108, None, None]),
            dict(box=(464, 101, 478, 109),
                 shut=[None, 106, 107, 107, 107, 107, 107, 107, 107, 106, 106, 106, 105, 104, None],
                 half=[None, 105, 104, 104, 104, 104, 104, 104, 104, 104, 104, 103, 103, 102, None])]
    out = crisp(out, (414, 45, 545, 300), mia, blink((3, 25), mia, eyes, (192, 222, 255), lash),
                face=(445, 99, 481, 131))
    # las luces de fuera pasan por encima del vidrio ya rearmado
    for f, o in zip(frames, out):
        lit = panes & band & (dark | changed) & (f.max(2) > 90) & \
            (f.max(2).astype(int) - med.max(2) > 30) & (np.abs(o.astype(int) - plate).max(2) < 12)
        o[lit] = f[lit]
    return out


# --- Oficina de noche: el presidente y Mía ------------------------------------------

def hold(frames, still, line=None, boxes=(), x_from=0, y_from=0):
    """Deja quieto lo que no se mueve (ventana, sofá, puerta): el original lo
    ondulaba junto con el personaje. line: puntos (x, y); todo lo que está por
    encima de esa línea, desde x_from e y_from, sale del cuadro still."""
    h, w = still.shape[:2]
    yy, xx = np.mgrid[:h, :w]
    m = np.zeros((h, w), bool)
    if line:
        top = np.interp(xx[0], [p[0] for p in line], [p[1] for p in line])
        m |= (yy < top[None, :]) & (yy >= y_from) & (xx >= x_from) & (xx < line[-1][0])
    for x0, y0, x1, y1 in boxes:
        m[y0:y1, x0:x1] = True
    out = [f.copy() for f in frames]
    for f in out:
        f[m] = still[m]
    return out


def fix_presi_door(frames, at):
    ref = {20: frames[20]}
    eyes = [dict(box=(37, 126, 42, 129), shut=[128, 129, 129, 129, 129, 128], half=[127] * 6),
            dict(box=(47, 127, 52, 130), shut=[129, 130, 130, 130, 130, 129], half=[128] * 6)]
    out = crisp(frames, (2, 92, 92, 245), ref, blink(at, ref, eyes, (145, 197, 254), (24, 26, 44)),
                face=(33, 121, 53, 135))
    return hold(out, frames[20], boxes=((59, 118, 75, 142), (61, 190, 76, 212)))


# Ojos de Mía despertando, pixel por pixel. Se dibujan con el grosor de su propia
# pestaña: "." deja lo que había, s y t son piel, k pestaña, b punta de la
# pestaña, c pliegue del párpado, h pelo.
AWAKE_INK = {"s": (197, 229, 255), "t": (191, 227, 255), "k": (17, 15, 31), "b": (38, 51, 91),
             "c": (166, 200, 238), "h": (88, 103, 141)}
AWAKE_EYES = {
    "half": [((162, 175), (". s s s s s s s s s .",
                           ". s s s s s s k k k .",
                           ". s k k k k k k k s .",
                           ". k k k . . . . . . .")),
             ((148, 182), (". . . . . h . . .",
                           ". . s s s s s . .",
                           ". s s s s s s s .",
                           ". k k k k k k s .",
                           ". k . . . . . . ."))],
    "shut": [((162, 175), (". s s s s s s s s s .",
                           ". s s c c c c c s s b",
                           ". s s s s s s s s k .",
                           "h b s s s s s k k b s",
                           ". s k k k k k k s s .",
                           "t t t b k k b t t s .",
                           "t t t t t t t t . . .")),
             ((148, 182), (". . . . . h . . .",
                           ". . s s s s s . .",
                           ". s s c c c s s .",
                           "h s s s s s s s .",
                           "b k s s s s s b .",
                           "h b k k k k k s .",
                           "h . s b b b s s ."))],
}


def awake_eyes(img, state):
    out = img.copy()
    for (x0, y0), rows in AWAKE_EYES[state]:
        for dy, row in enumerate(rows):
            for dx, ch in enumerate(row.split()):
                if ch != ".":
                    out[y0 + dy, x0 + dx] = AWAKE_INK[ch]
    return out


def light_on_glass(frames, out, box):
    """La luz de la ventana sigue pasando aunque lo demás esté quieto."""
    x0, y0, x1, y1 = box
    f0 = frames[0][y0:y1, x0:x1].astype(int)
    pane = ((f0[..., 0] > 180) & (f0[..., 0] > f0[..., 2] + 15)).astype(np.uint8)
    pane = cv2.erode(pane, np.ones((3, 3), np.uint8)) > 0
    for f, o in zip(frames, out):
        o[y0:y1, x0:x1][pane] = f[y0:y1, x0:x1][pane]
    return out


def fix_awake(frames):
    """Mía y el presidente quietos: solo pestañean, cada uno a su tiempo."""
    still = frames[0].copy()
    still[92:245, 2:92] = frames[20][92:245, 2:92]
    # motas de polvo que quedarían congeladas en la pared y el sofá
    med = np.median(np.stack(frames), 0)
    dust = (still.max(2).astype(int) - med.max(2) > 14) & (np.arange(still.shape[1]) > 212)
    dust[190:] = False
    still[dust] = med[dust]
    zone = np.zeros(still.shape[:2], bool)
    zone[92:245, 2:92] = True
    zone[140:280, 100:400] = True
    eyes = [dict(box=(37, 126, 42, 129), shut=[128, 129, 129, 129, 129, 128], half=[127] * 6),
            dict(box=(47, 127, 52, 130), shut=[129, 130, 130, 130, 130, 129], half=[128] * 6)]
    skin, lash = (145, 197, 254), (24, 26, 44)
    pose = {20: awake_eyes(still, "half"), 21: awake_eyes(still, "shut"), 22: awake_eyes(still, "half"),
            35: lids(still, eyes, skin, lash, False), 36: lids(still, eyes, skin, lash, True),
            37: lids(still, eyes, skin, lash, False)}
    out = []
    for k, f in enumerate(frames):
        o = f.copy()
        o[zone] = pose.get(k, still)[zone]
        out.append(o)
    return light_on_glass(frames, out, (160, 140, 300, 162))


def fix_asleep(frames):
    out = crisp(frames, (100, 140, 400, 280), {0: frames[0]})
    out = hold(out, frames[0], x_from=165, y_from=140, line=[
        (165, 194), (186, 199), (192, 196), (205, 192), (212, 190), (222, 193), (232, 197), (245, 198),
        (260, 196), (272, 192), (285, 189), (300, 191), (312, 198), (325, 208), (335, 215), (350, 215),
        (360, 220), (378, 221), (390, 225)])
    out = light_on_glass(frames, out, (160, 140, 300, 165))
    return fix_presi_door(out, (10, 31))


def fix_bedroom(frames):
    """Mía de espaldas; con limit la lluvia de la ventana sigue cayendo."""
    return crisp(frames, (228, 85, 398, 312), {0: frames[0]}, limit=9)


FIXES = {"tren": fix_train, "dormitorio": fix_bedroom, "despertando": fix_awake, "durmiendo": fix_asleep}


def fix(name, sheet, w, h):
    """sheet: hoja RGB (numpy) en cuadrícula de w x h."""
    a = sheet[..., ::-1]
    cells = [(y, x) for y in range(0, a.shape[0], h) for x in range(0, a.shape[1], w)]
    frames = FIXES[name]([a[y:y + h, x:x + w].copy() for y, x in cells])
    out = np.empty_like(a)
    for (y, x), f in zip(cells, frames):
        out[y:y + h, x:x + w] = f
    return out[..., ::-1]
