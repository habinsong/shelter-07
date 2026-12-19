"""쉼터의 기계, 화로와 인체 소리. 외부 녹음 없이 생성한다."""
from functools import partial

import numpy as np


def build_room(api):
    sr, axis, place, fade = (api[k] for k in ("SR", "t_axis", "place", "fade"))
    noise = partial(api["periodic_noise"], rng=np.random.default_rng(60))
    rng = np.random.default_rng(707)
    tau = 2 * np.pi

    def hearth():
        t = axis(12)
        air = 0.65 + 0.24 * noise(12, 0.3, 3) + 0.18 * noise(12, 3, 12)
        y = air * (0.56 * noise(12, 56, 380, -0.7) + 0.15 * noise(12, 410, 3600, -0.9))
        # 장작 속 수분이 터지면서 뒤따르는 작은 불티
        for at in rng.uniform(0.02, 11.72, 52):
            for _ in range(rng.integers(1, 5)):
                u = axis(0.12)
                f = rng.uniform(700, 3400)
                snap = np.sin(tau * f * u) * np.exp(-u * 450)
                snap += noise(0.12, 420, 8400, -0.35) * np.exp(-u * 125)
                place(y, fade(snap, 0.25) * rng.uniform(0.04, 0.52), at + rng.uniform(0, 0.1))
        return y

    def hit(f, length, decay, bite=0.4):
        t = axis(length)
        y = sum(amp * np.sin(tau * f * ratio * t) * np.exp(-rate * decay * t)
                for ratio, amp, rate in [(1, 0.72, 1), (1.57, 0.37, 1.2), (2.81, 0.24, 1.6), (4.38, 0.13, 2)])
        y += bite * noise(length, 140, 8000, -0.15) * np.exp(-t * 105)
        return fade(y, 0.6)

    def clock():
        y = np.zeros(4 * sr)
        for i, f in enumerate([847, 634, 842, 639]):
            place(y, hit(f, 0.08, 93, 1.5), i + 0.01)
            place(y, hit(f * 0.48, 0.13, 57), i + 0.027)
        return y

    def duct():
        t = axis(8)
        blade = tau * 94 * t + 0.52 * np.sin(tau * 0.375 * t)
        air = noise(8, 75, 1800, -0.85) * (1 + noise(8, 0.25, 2.5) * 0.16 + 0.11 * np.sin(blade))
        return air + 0.11 * np.sin(blade) + 0.045 * np.sin(blade * 2) + 0.035 * np.sin(tau * 47 * t)

    def leak():
        t = axis(7)
        pressure = noise(7, 0.3, 6)
        jet = noise(7, 820, 10500, -0.3) + 0.52 * noise(7, 2400, 3100)
        whistle = np.sin(tau * 1260 * t + 6 * np.sin(tau * t) + pressure * 18)
        return (jet + 0.057 * whistle) * (1 + 0.24 * pressure) + 0.34 * noise(7, 120, 900)

    def water(pouring):
        sec = 2 if pouring else 8
        t = axis(sec)
        y = 0.27 * noise(sec, 420, 7900, -0.4) * (1 + 0.5 * noise(sec, 3, 20))
        for at in rng.uniform(0, sec - 0.13, sec * 68):
            u = axis(0.12)
            f = rng.uniform(380, 2500) * (1 + 0.3 * at if pouring else 1)
            bubble = np.sin(tau * f * u * (1 + 2.3 * u)) * np.exp(-u * rng.uniform(48, 145))
            place(y, fade(bubble, 0.8) * rng.uniform(0.02, 0.21), at)
        if pouring:
            y *= np.clip(np.minimum(t * 6, (1.53 - t) * 4), 0, 1)
            place(y, hit(1680, 0.3, 19) * 0.28, 1.59)
            place(y, hit(732, 0.25, 26) * 0.16, 1.63)
        return y

    def fracture():
        t = axis(1.7)
        y = noise(1.7, 38, 182, -0.4) * np.exp(-t * 3)
        for at in (0.01, 0.06, 0.092, 0.23):
            place(y, hit(rng.uniform(86, 246), 0.59, 13, 2.4) * rng.uniform(0.4, 1.0), at)
        for at in rng.uniform(0.21, 1.45, 46):
            place(y, hit(rng.uniform(420, 1820), 0.15, 52, 1.3) * 0.16 / (1 + 2 * at), at)
        return fade(y, 3)

    def latch():
        t = axis(0.85)
        y = noise(0.85, 240, 4200, -0.55) * 0.45 * np.exp(-((t - 0.19) / 0.115) ** 2)
        for at, f, amp in [(0.01, 564, 0.35), (0.31, 119, 1), (0.357, 374, 0.62), (0.42, 782, 0.19)]:
            place(y, hit(f, 0.42, 15, 0.8) * amp, at)
        return fade(y)

    def motor(start):
        t = axis(1.6)
        speed = np.clip((t - 0.3) / 0.77, 0, 1) if start else np.clip(1 - t / 1.22, 0, 1)
        phase = tau * np.cumsum(6 + 22 * speed) / sr
        pulses = (0.5 + 0.5 * np.cos(phase)) ** 6
        y = (0.24 + pulses) * (np.sin(3 * phase) + 0.35 * np.sin(7 * phase) + noise(1.6, 75, 2500, -0.7))
        y *= np.clip((1.56 - t) * 2, 0, 1) if start else np.sqrt(speed)
        place(y, hit(182, 0.35, 24, 1.4), 0.02 if start else 1.15)
        return fade(y, 15)

    def brake():
        t = axis(1.4)
        f = 910 - 430 * t + 4 * np.sin(tau * 23 * t)
        y = noise(1.4, 140, 3800, -0.62) + 0.13 * np.sin(tau * np.cumsum(f) / sr)
        y *= np.sin(np.minimum(t, 1) * np.pi) * (1 + 0.4 * np.sin(tau * (12 * t - 5 * t * t)))
        place(y, hit(139, 0.4, 16, 0.7), 0.96)
        return y

    def collapse():
        t = axis(1.5)
        y = noise(1.5, 230, 3850, -0.8) * np.exp(-((t - 0.28) / 0.19) ** 2)
        place(y, hit(71, 0.67, 13, 0.65), 0.29)
        place(y, hit(127, 0.45, 21, 0.58) * 0.47, 0.43)
        place(y, hit(914, 0.26, 28) * 0.1, 0.49)
        return fade(y)

    def pulse():
        y = np.zeros(4 * sr)
        for at in [0.025, 0.83, 1.614, 2.427, 3.231]:
            for delay, f, amp in [(0, 61, 1), (0.19, 83, 0.63)]:
                u = axis(0.27)
                beat = np.sin(tau * f * u * (1 - u)) + 0.35 * np.sin(tau * 2.07 * f * u)
                beat += 0.55 * noise(0.27, 35, 170)
                place(y, fade(beat * np.exp(-u * 24), 18) * amp, at + delay)
        return y

    def breath():
        t = axis(7)
        y = np.zeros_like(t)
        for start, span, pitch in [(0, 1.18, 1220), (1.35, 1.84, 580), (3.48, 1.04, 1180), (4.76, 1.95, 540)]:
            env = np.sin(np.pi * np.clip((t - start) / span, 0, 1)) ** 1.6
            air = noise(7, 190, 3450, -0.7) + noise(7, pitch - 210, pitch + 210) * 0.7
            y += env * air * (1 + 0.21 * noise(7, 1, 14))
        return y

    return {
        "Hearth": hearth, "Clockwork": clock, "Duct": duct, "PressureLeak": leak,
        "Inrush": lambda: water(False), "TeaPour": lambda: water(True),
        "Fracture": fracture, "VentLatch": latch, "Ignition": lambda: motor(True),
        "CoastDown": lambda: motor(False), "Brake": brake, "Collapse": collapse,
        "Pulse": pulse, "Breath": breath,
    }
