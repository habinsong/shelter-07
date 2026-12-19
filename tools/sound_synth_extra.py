"""추가 자작 효과음·환경음 24종 합성 모듈(tools/sound_synth.py에서 호출)."""
import numpy as np


def build_extra(dsp):
    SR = dsp["SR"]
    RNG = dsp["RNG"]
    t_axis = dsp["t_axis"]
    env_exp = dsp["env_exp"]
    fade = dsp["fade"]
    periodic_noise = dsp["periodic_noise"]
    lowpass = dsp["lowpass"]
    bandpass = dsp["bandpass"]
    tone = dsp["tone"]
    bell = dsp["bell"]
    place = dsp["place"]
    norm = dsp["norm"]

    def sweep(f0, f1, sec, decay=0.0):
        t = t_axis(sec)
        f = f0 * (f1 / f0) ** (t / sec)
        y = np.sin(2 * np.pi * np.cumsum(f) / SR)
        return y * env_exp(len(t), decay) if decay else y

    def dawn():
        buf = np.zeros(int(SR * 2.0))
        for i, freq in enumerate((523.25, 659.25, 783.99, 1046.5)):
            place(buf, fade(bell(freq, 1.35, 2.8), 6), 0.16 * i)
        pad = tone(261.63, 1.8, 1.4, ((1, 0.4), (2, 0.2)))
        place(buf, fade(pad, 60), 0.05)
        return norm(buf, 0.65)

    def meow():
        sec = 0.72
        t = t_axis(sec)
        # 고양이 경계 울음: 올라갔다 내려오는 피치 + 고양이 성도 포르만트 대역
        u = t / sec
        pitch = 430 + 270 * np.sin(np.pi * np.clip(u * 1.15, 0, 1)) - 90 * u
        phase = 2 * np.pi * np.cumsum(pitch) / SR
        src = sum((1.0 / k) * np.sin(k * phase) for k in range(1, 9))
        f1 = bandpass(src, 900, 1550) * 1.0
        f2 = bandpass(src, 2100, 3100) * 0.55
        env = np.minimum(1, t * 18) * np.exp(-np.maximum(0, t - 0.25) * 4.5)
        return norm(fade((f1 + f2) * env, 12), 0.72)

    def vent_fan():
        buf = np.zeros(int(SR * 1.5))
        c_noise = bandpass(RNG.uniform(-1, 1, int(SR * 0.08)), 1200, 5000) * env_exp(int(SR * 0.08), 80)
        clack = tone(220, 0.08, 45, ((1, 1), (2.4, 0.4))) + c_noise * 0.5
        place(buf, fade(clack, 2), 0.01)
        t = t_axis(1.35)
        air = bandpass(periodic_noise(1.35, 180, 2600, slope=-0.7), 180, 2600)
        hum = sweep(90, 210, 1.35) * 0.18
        env = np.minimum(1, t * 4.5) * np.minimum(1, (1.35 - t) * 3.0)
        place(buf, (air * 0.75 + hum) * env, 0.12)
        return norm(buf, 0.7)

    def pump():
        buf = np.zeros(int(SR * 1.35))
        for at in (0.04, 0.58):
            thud = sweep(170, 62, 0.2, 14)
            rush = bandpass(RNG.uniform(-1, 1, int(SR * 0.42)), 300, 2200) * env_exp(int(SR * 0.42), 5.5)
            place(buf, fade(thud * 0.8, 3), at)
            place(buf, fade(rush * 0.55, 8), at + 0.06)
        return norm(buf, 0.75)

    def fire():
        sec = 1.8
        t = t_axis(sec)
        whoosh = bandpass(periodic_noise(sec, 90, 900, slope=-0.6), 90, 900)
        whoosh *= np.minimum(1, t * 5) * np.exp(-t * 1.4)
        crackle = np.zeros(len(t))
        for i in RNG.integers(int(SR * 0.12), len(t) - 240, 55):
            n = int(RNG.integers(45, 160))
            pop = bandpass(RNG.uniform(-1, 1, n), 1800, 7500) * env_exp(n, 45)
            crackle[i : i + n] += pop * RNG.uniform(0.3, 1.0)
        return norm(fade(whoosh * 0.8 + crackle * 0.55, 15), 0.72)

    def sizzle():
        sec = 1.7
        t = t_axis(sec)
        hiss = bandpass(periodic_noise(sec, 2600, 10500), 2600, 10500) * 0.65
        env = np.minimum(1, t * 9) * np.minimum(1, (sec - t) * 3.5)
        pops = np.zeros(len(t))
        for i in RNG.integers(int(SR * 0.05), len(t) - 180, 90):
            n = int(RNG.integers(30, 110))
            pops[i : i + n] += RNG.uniform(-1, 1, n) * env_exp(n, 70) * 0.45
        return norm(fade((hiss + pops) * env, 12), 0.65)

    def bowl():
        buf = np.zeros(int(SR * 0.9))
        # 도자기 그릇·수저 달그락 2회 + 나무 탁자 내려놓기
        place(buf, fade(tone(150, 0.14, 28, ((1, 1), (1.9, 0.3))), 2) * 0.7, 0.04)
        for at, f0 in ((0.18, 1460), (0.36, 1720)):
            clink = tone(f0, 0.32, 16, ((1, 1.0), (1.98, 0.45), (3.12, 0.2)))
            place(buf, fade(clink, 2) * 0.65, at)
        return norm(buf, 0.7)

    def soil():
        buf = np.zeros(int(SR * 1.1))
        for at in (0.04, 0.34):
            n = int(SR * 0.26)
            rustle = bandpass(RNG.uniform(-1, 1, n), 500, 3400) * np.sin(np.linspace(0, np.pi, n))
            place(buf, rustle * 0.7, at)
        for at, f0 in ((0.55, 1300), (0.72, 1550), (0.88, 1180)):
            d = sweep(f0, f0 * 0.6, 0.14, 24)
            place(buf, fade(d * 0.55, 2), at)
        return norm(buf, 0.68)

    def grow():
        buf = np.zeros(int(SR * 1.25))
        for i, freq in enumerate((659.25, 830.61, 987.77, 1318.5)):
            place(buf, fade(bell(freq, 0.75, 4.2), 4), 0.1 * i)
        return norm(buf, 0.68)

    def hammock():
        sec = 2.4
        t = t_axis(sec)
        sway = 0.5 - 0.5 * np.cos(2 * np.pi * t / 1.2)
        cloth = bandpass(periodic_noise(sec, 140, 1100, slope=-0.9), 140, 1100) * (0.25 + 0.75 * sway)
        creak = np.zeros(len(t))
        for at, f0, f1 in ((0.22, 340, 410), (1.42, 390, 320)):
            c = sweep(f0, f1, 0.38, 4.0) * (0.6 + 0.4 * np.sin(2 * np.pi * 24 * t_axis(0.38)))
            place(creak, fade(c, 20) * 0.35, at)
        return norm(fade(cloth * 0.7 + creak, 40), 0.55)

    def repair():
        buf = np.zeros(int(SR * 1.0))
        for at, f0 in ((0.04, 1180), (0.34, 1320)):
            hit = tone(f0, 0.26, 18, ((1, 1), (2.42, 0.5), (4.1, 0.25)))
            thud = sweep(260, 90, 0.1, 35) * 0.6
            place(buf, fade(hit + np.pad(thud, (0, len(hit) - len(thud))), 2), at)
        for i in range(3):
            click_n = bandpass(RNG.uniform(-1, 1, int(SR * 0.04)), 2000, 7000) * env_exp(int(SR * 0.04), 90)
            place(buf, click_n * 0.65, 0.66 + i * 0.08)
        return norm(buf, 0.75)

    def bulkhead():
        buf = np.zeros(int(SR * 1.45))
        slide = bandpass(periodic_noise(0.95, 55, 650, slope=-0.6), 55, 650)
        grate = tone(82, 0.95, 0.6, ((1, 0.6), (2.1, 0.25))) * (0.7 + 0.3 * np.sin(2 * np.pi * 12 * t_axis(0.95)))
        place(buf, fade(slide * 0.75 + grate * 0.35, 30), 0.02)
        slam = sweep(140, 32, 0.42, 7.5) + bandpass(RNG.uniform(-1, 1, int(SR * 0.42)), 80, 1400) * env_exp(
            int(SR * 0.42), 14
        ) * 0.6
        place(buf, fade(slam, 3), 0.94)
        return norm(buf, 0.85)

    def power_down():
        buf = np.zeros(int(SR * 1.35))
        snap = bandpass(RNG.uniform(-1, 1, int(SR * 0.06)), 900, 5000) * env_exp(int(SR * 0.06), 95)
        place(buf, snap * 0.9, 0.01)
        drop = sweep(340, 44, 1.25, 2.2) + 0.35 * sweep(680, 88, 1.25, 2.6)
        place(buf, fade(drop, 12), 0.05)
        return norm(buf, 0.75)

    def power_up():
        buf = np.zeros(int(SR * 1.35))
        snap = bandpass(RNG.uniform(-1, 1, int(SR * 0.06)), 1200, 6000) * env_exp(int(SR * 0.06), 90)
        place(buf, snap * 0.85, 0.01)
        rise = sweep(75, 240, 0.95, 0.5) * np.minimum(1, t_axis(0.95) * 6)
        place(buf, fade(rise * 0.55, 18), 0.06)
        place(buf, fade(bell(880, 0.45, 6.0), 4) * 0.65, 0.86)
        return norm(buf, 0.72)

    def revive():
        buf = np.zeros(int(SR * 1.3))
        for i, freq in enumerate((349.23, 440.0, 523.25, 698.46)):
            place(buf, fade(bell(freq, 0.95, 3.4), 6), 0.09 * i)
        return norm(buf, 0.7)

    def impact():
        sec = 0.75
        thud = sweep(125, 28, sec, 6.5)
        crisp = bandpass(RNG.uniform(-1, 1, int(SR * sec)), 120, 2200) * env_exp(int(SR * sec), 16)
        return norm(fade(thud * 0.9 + crisp * 0.5, 3), 0.85)

    def ar_scan():
        buf = np.zeros(int(SR * 0.6))
        place(buf, fade(sweep(520, 1760, 0.24, 5.5) * 0.65, 4), 0.01)
        place(buf, fade(tone(1320, 0.14, 16), 2) * 0.6, 0.25)
        place(buf, fade(tone(1760, 0.22, 12), 2) * 0.65, 0.36)
        return norm(buf, 0.65)

    def diesel_loop():
        # 2.0초 정수 주기 반복: 16Hz 점화 리듬 + 64/128/192Hz 엔진 배음
        sec = 2.0
        t = t_axis(sec)
        chug = 0.55 + 0.45 * np.sin(2 * np.pi * 16 * t)
        eng = (
            0.8 * np.sin(2 * np.pi * 64 * t)
            + 0.45 * np.sin(2 * np.pi * 128 * t)
            + 0.25 * np.sin(2 * np.pi * 192 * t)
        )
        exh = periodic_noise(sec, 45, 520, slope=-0.6) * 0.55
        return norm((eng * 0.55 + exh) * chug, 0.65)

    def turbine_loop():
        # 2.0초 정수 주기 반복: 1.5Hz(3회) 날개 회전 공기 가름
        sec = 2.0
        t = t_axis(sec)
        swoosh = 0.42 + 0.58 * (0.5 - 0.5 * np.cos(2 * np.pi * 1.5 * t)) ** 1.6
        air = periodic_noise(sec, 110, 1400, slope=-0.85)
        whir = 0.12 * np.sin(2 * np.pi * 110 * t)
        return norm((air + whir) * swoosh, 0.58)

    def heat_wave():
        sec = 3.0
        t = t_axis(sec)
        shimmer = 0.7 + 0.3 * np.sin(2 * np.pi * 1.0 * t)
        drone = periodic_noise(sec, 70, 550, slope=-0.7) * shimmer
        cicada = bandpass(periodic_noise(sec, 3600, 5400), 3600, 5400) * (
            0.12 * (0.5 + 0.5 * np.sin(2 * np.pi * 6 * t))
        )
        env = np.minimum(1, t * 2.5) * np.minimum(1, (sec - t) * 2.5)
        return norm((drone * 0.75 + cicada) * env, 0.55)

    def tune_fail():
        buf = np.zeros(int(SR * 0.55))
        place(buf, fade(sweep(420, 260, 0.32, 4.5) * 0.7, 4), 0.02)
        buzz = bandpass(RNG.uniform(-1, 1, int(SR * 0.28)), 400, 3200) * env_exp(int(SR * 0.28), 8)
        place(buf, fade(buzz * 0.5, 4), 0.14)
        return norm(buf, 0.65)

    def page_turn():
        sec = 0.28
        t = t_axis(sec)
        n = bandpass(RNG.uniform(-1, 1, len(t)), 900, 5200)
        env = np.sin(np.pi * t / sec) ** 1.4 * (0.6 + 0.4 * np.sin(2 * np.pi * 7 * t))
        return norm(fade(n * env, 6), 0.5)

    def end_good():
        buf = np.zeros(int(SR * 3.4))
        for i, freq in enumerate((261.63, 392.0, 523.25, 587.33, 659.25, 987.77)):
            place(buf, fade(bell(freq, 2.6, 1.35), 14), 0.14 * i)
        bass = tone(130.81, 3.0, 0.9, ((1, 0.5), (2, 0.2)))
        place(buf, fade(bass, 80), 0.05)
        return norm(buf, 0.68)

    def end_silence():
        buf = np.zeros(int(SR * 3.2))
        room = periodic_noise(3.2, 35, 180, slope=-1.0) * 0.22
        buf += fade(room, 120)
        for base in (0.35, 1.65):
            lub = sweep(78, 36, 0.18, 12)
            dub = sweep(64, 32, 0.22, 11) * 0.78
            place(buf, fade(lub, 5), base)
            place(buf, fade(dub, 5), base + 0.24)
        return norm(buf, 0.72)

    return {
        "Dawn": dawn,
        "Meow": meow,
        "VentFan": vent_fan,
        "Pump": pump,
        "Fire": fire,
        "Sizzle": sizzle,
        "Bowl": bowl,
        "Soil": soil,
        "Grow": grow,
        "Hammock": hammock,
        "Repair": repair,
        "Bulkhead": bulkhead,
        "PowerDown": power_down,
        "PowerUp": power_up,
        "Revive": revive,
        "Impact": impact,
        "ArScan": ar_scan,
        "DieselLoop": diesel_loop,
        "TurbineLoop": turbine_loop,
        "HeatWave": heat_wave,
        "TuneFail": tune_fail,
        "PageTurn": page_turn,
        "EndGood": end_good,
        "EndSilence": end_silence,
    }
