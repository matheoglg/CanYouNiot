"""Ojos de Mía: su color normal es gris, como en los retratos.

El azul queda solo para los momentos ligados al monstruo o a la katana; por
ahora, la llamada de ??? (telefono.png). gray_eyes() quita el azul dentro de un
rectángulo de la cara y conserva la luz de cada pixel.
"""
import cv2
import numpy as np

# escena -> rectángulo de los ojos dentro del cuadro (con margen por si se mueve)
SCENES = {
    "bus": (374, 92, 430, 126), "garita": (280, 98, 314, 122), "oficina": (626, 168, 700, 206),
    "tren": (440, 97, 484, 117), "despertando": (146, 172, 176, 192),
    "contenedor": (134, 68, 147, 81), "interior": (196, 184, 236, 200),
}


def gray_eyes(img, box):
    """Cambia img (BGR) en el sitio."""
    x0, y0, x1, y1 = box
    roi = img[y0:y1, x0:x1]
    hsv = cv2.cvtColor(roi, cv2.COLOR_BGR2HSV)
    blue = (hsv[..., 0] > 82) & (hsv[..., 0] < 134) & (hsv[..., 1] > 34)
    light = roi.astype(np.float32) @ np.array([0.114, 0.587, 0.299], np.float32)
    gray = np.clip(light[..., None] * np.array([1.06, 1.0, 0.94]), 0, 255)
    roi[blue] = gray[blue].astype(np.uint8)
    return img


def gray_sheet(rgb, name, w, h):
    """Hoja RGB en cuadrícula de w x h; devuelve la hoja corregida."""
    bgr = rgb[..., ::-1].copy()
    for y in range(0, bgr.shape[0], h):
        for x in range(0, bgr.shape[1], w):
            gray_eyes(bgr[y:y + h, x:x + w], SCENES[name])
    return bgr[..., ::-1].copy()
