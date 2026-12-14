"""Cielo, suelo y dos capas de edificios del menú.

Las ventanas no se hornean en los PNG: se exportan a data/menu/windows.json
para que Godot las dibuje y pueda prenderlas/apagarlas en tiempo real.
"""
import json
import random

from common import C, H, ROOT, W, canvas, save

HORIZON_Y = 172  # donde termina la ciudad y empieza la calle


def bands(img, spec, x0=0, x1=W):
    """spec: lista de (y0, y1, color, color_dither | None)."""
    px = img.load()
    for y0, y1, col, dcol in spec:
        for y in range(y0, y1):
            for x in range(x0, x1):
                px[x, y] = dcol if dcol and (x + y) % 2 == 0 else col


def sky_and_ground():
    img, _ = canvas()
    bands(img, [
        (0, 20, C["noir"], None),
        (20, 32, C["noir"], C["sky_top"]),
        (32, 52, C["sky_top"], None),
        (52, 64, C["sky_top"], C["night_blue"]),
        (64, 80, C["night_blue"], None),
        (80, 92, C["night_blue"], C["sky_mid"]),
        (92, 108, C["sky_mid"], None),
        (108, 120, C["sky_mid"], C["horizon"]),
        (120, HORIZON_Y, C["horizon"], None),
        # calle
        (HORIZON_Y, 200, C["noir"], None),
        (200, 214, C["noir"], C["sky_dither"]),
        (214, 252, C["sky_dither"], None),
        (252, 268, C["sky_dither"], C["purple_shadow"]),
        (268, H, C["purple_shadow"], None),
    ])
    # brillo morado tenue al fondo de la pantalla (dither 25%)
    px = img.load()
    for y in range(318, H):
        for x in range(W):
            step = 4 if y < 340 else 2
            if x % step == 0 and (y % 2 == 0) and ((x // step + y // 2) % 2 == 0):
                px[x, y] = C["niot"]
    # bordillo de la vereda
    for x in range(W):
        px[x, HORIZON_Y] = C["horizon"]
    return img


def building_row(rng, color, rim, top_range, width_range, layer, windows, x_start=-10):
    img, d = canvas()
    x = x_start
    while x < W:
        bw = rng.randint(*width_range)
        top = rng.randint(*top_range)
        d.rectangle([x, top, x + bw - 1, HORIZON_Y - 1], fill=color)
        # borde superior iluminado por el cielo
        d.line([x, top, x + bw - 1, top], fill=rim)
        # detalles de azotea
        r = rng.random()
        if r < 0.25:  # antena
            ax = x + rng.randint(3, bw - 4)
            ah = rng.randint(6, 14)
            d.line([ax, top - ah, ax, top - 1], fill=color)
            d.point((ax, top - ah), fill=rim)
        elif r < 0.45:  # tanque de agua
            tx = x + rng.randint(2, max(3, bw - 9))
            d.rectangle([tx, top - 5, tx + 5, top - 1], fill=color)
            d.line([tx, top - 5, tx + 5, top - 5], fill=rim)
        elif r < 0.6:  # escalón en la azotea
            sw = bw // 2
            d.rectangle([x + 2, top - 4, x + 2 + sw, top - 1], fill=color)
            d.line([x + 2, top - 4, x + 2 + sw, top - 4], fill=rim)
        # ventanas
        ww, wh = rng.choice([(2, 2), (2, 3), (3, 2)])
        gx, gy = ww + rng.randint(2, 3), wh + rng.randint(2, 3)
        lit_p = rng.uniform(0.2, 0.5)
        for wy in range(top + 4, HORIZON_Y - 6, gy):
            for wx in range(x + 3, x + bw - 3 - ww, gx):
                windows.append({
                    "x": wx, "y": wy, "w": ww, "h": wh,
                    "layer": layer, "lit": rng.random() < lit_p,
                })
        x += bw + rng.randint(-2, 2)
    return img


def main():
    rng = random.Random(1907)
    windows = []
    save(sky_and_ground(), "bg_sky.png")
    save(building_row(rng, C["sky_dither"], C["metal"], (92, 135), (16, 34),
                      "back", windows), "bg_buildings_back.png")
    save(building_row(rng, C["noir"], C["purple_shadow"], (118, 152), (22, 48),
                      "front", windows, x_start=-20), "bg_buildings_front.png")
    out = ROOT / "data/menu/windows.json"
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps(windows, separators=(",", ":")), encoding="utf-8")
    print("ok", out, len(windows), "ventanas")


if __name__ == "__main__":
    main()
