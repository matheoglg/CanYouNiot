"""Efectos de sonido sintetizados que aún no tienen versión final.

Genera:
  assets/audio/sfx/lamp_flicker.wav  - chispazo eléctrico de la farola
  assets/audio/sfx/neon_off.wav      - pop tecnológico del letrero NIoT al apagarse
  assets/audio/sfx/neon_on.wav       - el mismo pop, subiendo, al encenderse
  assets/audio/sfx/neon_flicker.wav  - chisporroteo corto cuando el letrero falla
  assets/audio/sfx/denied.wav        - zumbido de compra no disponible
  assets/audio/sfx/wrong_answer.wav  - bleep raro para una respuesta incorrecta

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


def chirp(f0, f1, sec):
    tt = t(sec)
    f = f0 * (f1 / f0) ** (tt / sec)
    return np.sin(2 * np.pi * np.cumsum(f) / SR), tt


def neon_pop(up):
    """Clic seco + barrido de frecuencia + un zumbido que se corta."""
    tone, tt = chirp(380, 1400, 0.16) if up else chirp(1500, 220, 0.2)
    env = np.minimum(1, tt * 400) * np.exp(-tt * (22 if up else 16))
    click = np.zeros_like(tt)
    click[:60] = np.hanning(120)[60:] * rng.uniform(-1, 1, 60)
    saw = 2 * ((tt * 120) % 1) - 1
    buzz = lowpass(saw, 0.3) * np.exp(-tt * 30) * 0.35
    return (np.sign(tone) * 0.25 + tone * 0.35) * env + click * 0.8 + buzz


def neon_flicker():
    tt = t(0.14)
    saw = 2 * ((tt * 120) % 1) - 1
    gate = np.repeat(rng.random(int(tt.size / 300) + 1) > 0.4, 300)[: tt.size]
    crackle = (rng.random(tt.size) > 0.99) * rng.uniform(-1, 1, tt.size)
    env = np.minimum(1, tt * 200) * np.exp(-tt * 18)
    return (lowpass(saw, 0.3) * gate * 0.45 + crackle * 0.5) * env * 0.7


def wrong_answer():
    """Dos bleeps cuadrados que bajan y tiemblan, como un error de consola."""
    out = []
    for f0, sec in ((330, 0.11), (196, 0.2)):
        tt = t(sec)
        f = f0 * (1 + 0.04 * np.sin(2 * np.pi * 38 * tt)) * (1 - 0.15 * tt / sec)
        sq = np.sign(np.sin(2 * np.pi * np.cumsum(f) / SR))
        env = np.minimum(1, tt * 300) * np.minimum(1, (sec - tt) * 60)
        out += [lowpass(sq, 0.35) * env * 0.35, np.zeros(int(SR * 0.03))]
    return np.concatenate(out)


def denied():
    """Zumbido corto y grave en dos golpes: compra no disponible."""
    out = []
    for sec in (0.09, 0.14):
        tt = t(sec)
        f = 118 * (1 - 0.12 * tt / sec)
        ph = np.cumsum(f) / SR
        saw = 2 * (ph % 1) - 1
        sq = np.sign(np.sin(2 * np.pi * np.cumsum(f * 1.51) / SR))
        env = np.minimum(1, tt * 400) * np.minimum(1, (sec - tt) * 80)
        out += [lowpass(saw * 0.6 + sq * 0.4, 0.4) * env * 0.5, np.zeros(int(SR * 0.05))]
    return np.concatenate(out)


def main():
    sfx = ROOT / "assets/audio/sfx"
    write_wav(sfx / "lamp_flicker.wav", lamp_flicker())
    write_wav(sfx / "neon_off.wav", neon_pop(False))
    write_wav(sfx / "neon_on.wav", neon_pop(True))
    write_wav(sfx / "neon_flicker.wav", neon_flicker())
    write_wav(sfx / "wrong_answer.wav", wrong_answer())
    write_wav(sfx / "denied.wav", denied())


if __name__ == "__main__":
    main()
