"""Efectos de sonido placeholder sintetizados (sin samples externos).

Genera:
  assets/audio/sfx/ui_hover.wav      - blip al pasar por una opción
  assets/audio/sfx/hat_tap.wav       - golpecito del sombrero al hacer clic
  assets/audio/sfx/lamp_flicker.wav  - chispazo eléctrico de la farola
  assets/audio/ambient/rain_loop.ogg - lluvia en loop (requiere ffmpeg)
"""
import subprocess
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


def ui_hover():
    tt = t(0.06)
    freq = np.where(tt < 0.025, 660, 990)
    wave_ = np.sign(np.sin(2 * np.pi * freq * tt))
    env = np.exp(-tt * 45)
    return wave_ * env * 0.18


def hat_tap():
    tt = t(0.12)
    body = np.sin(2 * np.pi * (170 - 400 * tt) * tt) * np.exp(-tt * 40)
    click = lowpass(rng.uniform(-1, 1, tt.size), 0.35) * np.exp(-tt * 140)
    return (body * 0.6 + click * 0.5) * 0.7


def lamp_flicker():
    tt = t(0.45)
    saw = 2 * ((tt * 120) % 1) - 1
    buzz = lowpass(saw, 0.25)
    gate = np.repeat(rng.random(int(tt.size / 600) + 1) > 0.35, 600)[: tt.size]
    crackle = (rng.random(tt.size) > 0.997) * rng.uniform(-1, 1, tt.size)
    env = np.minimum(1, tt * 60) * np.exp(-tt * 3)
    return (buzz * gate * 0.5 + crackle * 0.6) * env * 0.6


def rain_loop(sec=8.0):
    n = int(SR * sec)
    fade = int(SR * 0.5)
    noise = rng.uniform(-1, 1, n + fade)
    hiss = lowpass(noise, 0.18) - lowpass(noise, 0.02)  # pasa banda simple
    drops = np.zeros(n + fade)
    for _ in range(int(sec * 25)):
        i = rng.integers(0, n + fade - 400)
        drops[i:i + 400] += np.sin(np.linspace(0, 60, 400)) * np.exp(-np.linspace(0, 8, 400)) * rng.uniform(0.05, 0.2)
    x = hiss * 0.9 + drops
    # loop sin cortes: se mezcla la cola con el inicio
    ramp = np.linspace(0, 1, fade)
    out = x[:n].copy()
    out[:fade] = x[:fade] * ramp + x[n:n + fade] * (1 - ramp)
    return out / np.max(np.abs(out)) * 0.5


def main():
    sfx = ROOT / "assets/audio/sfx"
    write_wav(sfx / "ui_hover.wav", ui_hover())
    write_wav(sfx / "hat_tap.wav", hat_tap())
    write_wav(sfx / "lamp_flicker.wav", lamp_flicker())
    tmp = ROOT / "assets/audio/ambient/_rain_tmp.wav"
    write_wav(tmp, rain_loop())
    ogg = ROOT / "assets/audio/ambient/rain_loop.ogg"
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(tmp),
                    "-c:a", "libvorbis", "-q:a", "3", str(ogg)], check=True)
    tmp.unlink()
    print("ok", ogg)


if __name__ == "__main__":
    main()
