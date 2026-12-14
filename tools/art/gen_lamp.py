"""Farola inteligente: poste, foco (2 cuadros) y luz (encendida / tenue).

Las capas de luz ocupan todo el lienzo (640x360) para colocarlas en 0,0.
"""
from common import C, CLEAR, canvas, outline, save

BULB = (479, 44)          # punto de donde sale el cono
GROUND_Y = 338            # centro del charco de luz
CONE_HALF_TOP = 7
CONE_HALF_BOTTOM = 94
POLE_X = 578              # borde izquierdo del poste
POLE_TOP = 34
SENSOR_Y = 150            # caja del sensor IoT en el poste
SHADOW = (479, 339, 34, 4)  # sombra de la detective: centro x, y, radio x, radio y


def cone_half(y):
    t = (y - BULB[1]) / (GROUND_Y - BULB[1])
    return CONE_HALF_TOP + (CONE_HALF_BOTTOM - CONE_HALF_TOP) * t


def in_ellipse(x, y, cx, cy, rx, ry):
    return ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1


def light(state):
    img, _ = canvas()
    px = img.load()
    cx = BULB[0]
    for y in range(BULB[1], GROUND_Y + 1):
        hw = cone_half(y)
        for x in range(int(cx - hw) - 1, int(cx + hw) + 2):
            d = hw - abs(x - cx)  # distancia al borde del cono
            if d < 0:
                continue
            if state == "on":
                if d < 3:
                    if (x + y) % 2 == 0:
                        px[x, y] = C["lamp_edge"]
                elif d < 6:
                    px[x, y] = C["lamp_edge"]
                else:
                    px[x, y] = C["cone"]
            else:  # tenue: solo damero
                if d >= 3 and (x + y) % 2 == 0:
                    px[x, y] = C["lamp_edge"] if d < 6 else C["cone"]
    # charco de luz en el suelo
    rx, ry = CONE_HALF_BOTTOM + 8, 13
    for y in range(GROUND_Y - ry, GROUND_Y + ry + 1):
        for x in range(cx - rx, cx + rx + 1):
            if not (0 <= y < img.height):
                continue
            inner = in_ellipse(x, y, cx, GROUND_Y, rx - 6, ry - 3)
            outer = in_ellipse(x, y, cx, GROUND_Y, rx, ry)
            if state == "on":
                if inner:
                    px[x, y] = C["ground_lit"]
                elif outer and (x + y) % 2 == 0:
                    px[x, y] = C["ground_lit"]
            elif inner and (x + y) % 2 == 0:
                px[x, y] = C["ground_lit"]
    # sombra de la detective bajo sus pies (la luz cae desde arriba)
    sx, sy, srx, sry = SHADOW
    for y in range(sy - sry, sy + sry + 1):
        for x in range(sx - srx, sx + srx + 1):
            core = in_ellipse(x, y, sx, sy, srx - 5, sry - 1)
            edge = in_ellipse(x, y, sx, sy, srx, sry)
            if state == "on":
                if core:
                    px[x, y] = C["noir"]
                elif edge and (x + y) % 2 == 0:
                    px[x, y] = C["noir"]
            elif core and (x + y) % 2 == 0:
                px[x, y] = C["noir"]
    return img


def pole():
    img, d = canvas()
    m, hl = C["metal"], C["horizon"]
    # base
    d.rectangle([POLE_X - 3, 318, POLE_X + 6, 341], fill=m)
    d.rectangle([POLE_X - 1, 312, POLE_X + 4, 317], fill=m)
    d.line([POLE_X - 3, 318, POLE_X + 6, 318], fill=hl)
    # poste
    d.rectangle([POLE_X, POLE_TOP, POLE_X + 3, 317], fill=m)
    d.line([POLE_X, POLE_TOP, POLE_X, 317], fill=hl)
    # brazo y tirante diagonal
    d.rectangle([BULB[0] + 8, POLE_TOP, POLE_X + 3, POLE_TOP + 3], fill=m)
    d.line([BULB[0] + 8, POLE_TOP, POLE_X + 3, POLE_TOP], fill=hl)
    d.line([POLE_X - 1, POLE_TOP + 22, POLE_X - 22, POLE_TOP + 4], fill=m, width=2)
    # carcasa de la lámpara
    d.polygon([(BULB[0] - 11, 42), (BULB[0] + 11, 42), (BULB[0] + 8, 35), (BULB[0] - 8, 35)], fill=m)
    d.line([BULB[0] - 8, 35, BULB[0] + 8, 35], fill=hl)
    # caja del sensor IoT (el LED lo dibuja Godot)
    d.rectangle([POLE_X - 5, SENSOR_Y, POLE_X, SENSOR_Y + 8], fill=m)
    d.line([POLE_X - 5, SENSOR_Y, POLE_X, SENSOR_Y], fill=hl)
    d.point((POLE_X - 3, SENSOR_Y + 3), fill=C["black"])
    outline(img, C["black"])
    return img


def bulb():
    """Foco: cuadro 0 encendido, cuadro 1 apagado (24x4)."""
    img, d = canvas(48, 4)
    for i, (core, rim) in enumerate([(C["bulb"], C["cone"]), (C["horizon"], C["metal"])]):
        ox = i * 24
        d.rectangle([ox + 3, 0, ox + 20, 2], fill=rim)
        d.rectangle([ox + 6, 0, ox + 17, 1], fill=core)
    return img


def main():
    save(light("on"), "lamp_light_on.png")
    save(light("dim"), "lamp_light_dim.png")
    save(pole(), "lamp_pole.png")
    save(bulb(), "lamp_bulb.png")


if __name__ == "__main__":
    main()
