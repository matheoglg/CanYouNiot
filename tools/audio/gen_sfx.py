"""Efectos de sonido sintetizados que aún no tienen versión final.

Genera:
  assets/audio/sfx/lamp_flicker.wav  - chispazo eléctrico de la farola

Los demás sonidos (clic, blip, lluvia, sirena, música) son archivos reales
en assets/audio/ y no se generan aquí.
"""
import wave
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
SR = 22050
rng = np.random.default_rng(7)


def write_wav(path, x):
    path.parent.mkdir(parents=True, exist_ok=True)
    x = np.clip(x, -1, 1)
    data = (x * 32767).astype("<i2").tobytes()
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data)
    print("ok", path)


def t(sec):
    return np.arange(int(SR * sec)) / SR


def lowpass(x, alpha):
    y = np.empty_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc += alpha * (v - acc)
        y[i] = acc
    return y


def lamp_flicker():
    tt = t(0.45)
    saw = 2 * ((tt * 120) % 1) - 1
    buzz = lowpass(saw, 0.25)
    gate = np.repeat(rng.random(int(tt.size / 600) + 1) > 0.35, 600)[: tt.size]
    crackle = (rng.random(tt.size) > 0.997) * rng.uniform(-1, 1, tt.size)
    env = np.minimum(1, tt * 60) * np.exp(-tt * 3)
    return (buzz * gate * 0.5 + crackle * 0.6) * env * 0.6


def main():
    write_wav(ROOT / "assets/audio/sfx/lamp_flicker.wav", lamp_flicker())


if __name__ == "__main__":
    main()
