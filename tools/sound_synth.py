#!/usr/bin/env python3
"""효과음 합성: numpy만으로 WAV를 만든다. 외부 샘플/저작권 자료를 쓰지 않는다.
사용: python3 tools/sound_synth.py  ->  assets/audio/*.wav
반복용 소리는 정확한 주기 길이로 만들어 이음매가 없다.
"""
import wave
from pathlib import Path

import numpy as np

SR = 44100
OUT = Path(__file__).resolve().parent.parent / "assets" / "audio"
RNG = np.random.default_rng(60)


def t_axis(sec):
    return np.arange(int(SR * sec)) / SR


def env_exp(n, decay):
    return np.exp(-np.arange(n) / SR * decay)


def fade(x, ms=8):
    k = int(SR * ms / 1000)
    if k * 2 >= len(x):
        return x
    x = x.copy()
    x[:k] *= np.linspace(0, 1, k)
    x[-k:] *= np.linspace(1, 0, k)
    return x


def periodic_noise(sec, lo, hi, slope=0.0):
    """주파수 영역에서 만든 잡음: 길이가 정확해 반복해도 이음매가 없다."""
    n = int(SR * sec)
    spec = np.zeros(n // 2 + 1, dtype=complex)
    f = np.fft.rfftfreq(n, 1 / SR)
    band = (f >= lo) & (f <= hi)
    phase = RNG.uniform(0, 2 * np.pi, band.sum())
    mag = np.ones(band.sum())
    if slope:
        mag = (np.maximum(f[band], 1) / max(lo, 1)) ** slope
    spec[band] = mag * np.exp(1j * phase)
    x = np.fft.irfft(spec, n)
    return x / np.max(np.abs(x))


def lowpass(x, cutoff):
    n = len(x)
    spec = np.fft.rfft(x)
    f = np.fft.rfftfreq(n, 1 / SR)
    spec[f > cutoff] = 0
    return np.fft.irfft(spec, n)


def bandpass(x, lo, hi):
    n = len(x)
    spec = np.fft.rfft(x)
    f = np.fft.rfftfreq(n, 1 / SR)
    spec[(f < lo) | (f > hi)] = 0
    return np.fft.irfft(spec, n)


def tone(freq, sec, decay=0.0, partials=((1, 1.0),)):
    t = t_axis(sec)
    y = sum(a * np.sin(2 * np.pi * freq * p * t) for p, a in partials)
    if decay:
        y = y * env_exp(len(t), decay)
    return y


def bell(freq, sec, decay=5.0):
    return tone(freq, sec, decay, ((1, 1.0), (2.76, 0.35), (5.4, 0.15), (8.9, 0.06)))


def place(buf, sound, at):
    i = int(SR * at)
    end = min(len(buf), i + len(sound))
    buf[i:end] += sound[: end - i]


def norm(x, peak=0.8):
    m = np.max(np.abs(x))
    return x / m * peak if m > 0 else x


def save(name, x):
    OUT.mkdir(parents=True, exist_ok=True)
    x = np.clip(norm(x), -1, 1)
    pcm = (x * 32767).astype(np.int16)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


def lamp_hum():
    t = t_axis(3.0)
    y = np.sin(2 * np.pi * 60 * t) + 0.5 * np.sin(2 * np.pi * 120 * t) + 0.25 * np.sin(2 * np.pi * 180 * t)
    y += 0.08 * np.sin(2 * np.pi * 420 * t) * (0.6 + 0.4 * np.sin(2 * np.pi * 2 * t))
    y += 0.05 * periodic_noise(3.0, 2000, 6000)
    return norm(y, 0.35)


def drip():
    buf = np.zeros(int(SR * 2.4))
    for at, f0 in ((0.05, 1900), (1.35, 1500)):
        t = t_axis(0.22)
        f = f0 * np.exp(-t * 7)
        d = np.sin(2 * np.pi * np.cumsum(f) / SR) * env_exp(len(t), 22)
        place(buf, fade(d, 2), at)
        place(buf, fade(d * 0.3, 2), at + 0.13)
    return norm(buf, 0.6)


def rumble():
    n = periodic_noise(4.0, 20, 110, slope=-0.5)
    t = t_axis(4.0)
    am = 0.6 + 0.4 * np.sin(2 * np.pi * 7 * t)
    y = n * am
    k = int(SR * 0.4)
    y[:k] *= np.linspace(0, 1, k)
    y[-k:] *= np.linspace(1, 0, k)
    return norm(y, 0.85)


def radio():
    buf = np.zeros(int(SR * 1.6))
    s = bandpass(periodic_noise(0.35, 300, 3400), 300, 3400)
    place(buf, fade(s * 0.5), 0.0)
    place(buf, fade(tone(880, 0.18, 3, ((1, 1), (3, 0.1)))), 0.4)
    place(buf, fade(tone(660, 0.18, 3, ((1, 1), (3, 0.1)))), 0.65)
    place(buf, fade(tone(990, 0.4, 3, ((1, 1), (3, 0.1)))), 0.95)
    return norm(buf, 0.7)


def static():
    n = bandpass(periodic_noise(1.5, 200, 8000), 200, 8000)
    crackle = np.zeros(len(n))
    for i in RNG.integers(0, len(n) - 200, 40):
        crackle[i : i + 120] += RNG.uniform(-1, 1, 120) * np.linspace(1, 0, 120)
    return fade(norm(n * 0.45 + crackle * 0.7, 0.6), 20)


def kettle():
    t = t_axis(2.2)
    vib = 1 + 0.01 * np.sin(2 * np.pi * 6 * t)
    f = 2100 + 500 * (1 - np.exp(-t * 2))
    y = np.sin(2 * np.pi * np.cumsum(f * vib) / SR)
    steam = bandpass(periodic_noise(2.2, 3000, 9000), 3000, 9000) * 0.5
    y = (y * 0.45 + steam) * np.minimum(1, t * 6) * np.minimum(1, (2.2 - t) * 4)
    return norm(y, 0.6)


def musicbox():
    notes = [523.25, 659.25, 783.99, 659.25, 880.0, 783.99, 659.25, 523.25]
    buf = np.zeros(int(SR * 5.2))
    for i, f in enumerate(notes):
        place(buf, fade(bell(f, 1.6, 3.2)), 0.45 * i)
    return norm(buf, 0.7)


def crank():
    buf = np.zeros(int(SR * 1.0))
    for i in range(7):
        at = 0.02 + i * 0.12
        tick = tone(1900 + 120 * (i % 2), 0.05, 90) + bandpass(RNG.uniform(-1, 1, int(SR * 0.05)), 1500, 6000)
        place(buf, fade(tick, 1), at)
        place(buf, fade(tone(110, 0.09, 40), 1) * 0.6, at)
    return norm(buf, 0.75)


def click():
    t = t_axis(0.09)
    y = np.sin(2 * np.pi * 1500 * t) * env_exp(len(t), 70) + bandpass(RNG.uniform(-1, 1, len(t)), 2000, 8000) * env_exp(len(t), 120) * 0.5
    return norm(fade(y, 1), 0.7)


def wind():
    n = periodic_noise(4.0, 120, 1800, slope=-0.8)
    t = t_axis(4.0)
    return norm(n * (0.6 + 0.4 * np.sin(2 * np.pi * 0.5 * t)), 0.6)


def purr():
    n = lowpass(periodic_noise(2.0, 40, 400), 400)
    t = t_axis(2.0)
    am = 0.5 + 0.5 * np.sin(2 * np.pi * 25 * t)
    return norm(n * am + 0.3 * np.sin(2 * np.pi * 50 * t) * am, 0.7)


def forest():
    n = periodic_noise(6.0, 200, 2500, slope=-1.0) * 0.35
    buf = n.copy()
    for at, f0 in ((0.8, 3200), (3.7, 3800)):
        t = t_axis(0.3)
        f = f0 + 700 * np.sin(2 * np.pi * 9 * t)
        place(buf, fade(np.sin(2 * np.pi * np.cumsum(f) / SR) * env_exp(len(t), 8) * 0.35, 4), at)
    return norm(buf, 0.5)


def sea():
    n = periodic_noise(8.0, 60, 2500, slope=-0.6)
    t = t_axis(8.0)
    swell = 0.55 + 0.45 * np.sin(2 * np.pi * 0.125 * t - 1.0)
    return norm(n * swell, 0.6)


def night():
    n = periodic_noise(6.0, 80, 600, slope=-1.2) * 0.5
    buf = n.copy()
    for start in np.arange(0.5, 5.5, 1.5):
        for i in range(4):
            t = t_axis(0.05)
            place(buf, fade(np.sin(2 * np.pi * 4600 * t) * 0.18, 4), start + i * 0.07)
    return norm(buf, 0.5)


def ready():
    buf = np.zeros(int(SR * 0.6))
    place(buf, fade(bell(784, 0.4, 7)), 0.0)
    place(buf, fade(bell(1175, 0.45, 6)), 0.12)
    return norm(buf, 0.7)


def start():
    buf = np.zeros(int(SR * 1.6))
    for i, f in enumerate((392, 523.25, 659.25, 784)):
        place(buf, fade(bell(f, 1.0, 3.5)), 0.14 * i)
    place(buf, fade(tone(196, 1.2, 2.5, ((1, 1), (2, 0.4)))), 0.0)
    return norm(buf, 0.75)


def alert():
    buf = np.zeros(int(SR * 1.0))
    for i in range(2):
        place(buf, fade(tone(660, 0.18, 2.0, ((1, 1), (2, 0.2))) + tone(520, 0.18, 2.0), 3), 0.0 + 0.3 * i)
    return norm(buf, 0.6)


SOUNDS = {
    "LampHum": lamp_hum,
    "Drip": drip,
    "Rumble": rumble,
    "Radio": radio,
    "Static": static,
    "Kettle": kettle,
    "MusicBox": musicbox,
    "Crank": crank,
    "Click": click,
    "Wind": wind,
    "Purr": purr,
    "Forest": forest,
    "Sea": sea,
    "Night": night,
    "Ready": ready,
    "Start": start,
    "Alert": alert,
}

from sound_synth_extra import build_extra

SOUNDS.update(
    build_extra(
        {
            "SR": SR,
            "RNG": RNG,
            "t_axis": t_axis,
            "env_exp": env_exp,
            "fade": fade,
            "periodic_noise": periodic_noise,
            "lowpass": lowpass,
            "bandpass": bandpass,
            "tone": tone,
            "bell": bell,
            "place": place,
            "norm": norm,
        }
    )
)

if __name__ == "__main__":
    for name, fn in SOUNDS.items():
        save(name, fn())
        print("saved", name)
