"""ABYSSAL 효과음/음악 합성기. 외부 샘플 없이 numpy로만 생성한다.
사용법: python3 tools/make_audio.py  (numpy, scipy, ffmpeg 필요)"""
import subprocess, sys, wave, os
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "audio")
rng = np.random.default_rng(7)

def t(d): return np.arange(int(SR * d)) / SR
def noise(d): return rng.uniform(-1, 1, int(SR * d))
def filt(x, lo=None, hi=None):
    if lo and hi: s = butter(2, [lo, hi], "band", fs=SR, output="sos")
    elif lo: s = butter(2, lo, "high", fs=SR, output="sos")
    else: s = butter(2, hi, "low", fs=SR, output="sos")
    return sosfilt(s, x)
def dec(d, k): return np.exp(-t(d) * k)
def sweep(d, a, b, k=1.0):
    f = b + (a - b) * np.exp(-t(d) * k * 5 / d)
    return np.sin(2 * np.pi * np.cumsum(f) / SR)
def bump(d, peak):
    x = t(d) / d
    return np.where(x < peak, x / peak, (1 - x) / (1 - peak)) ** 2
def mix(d, *parts):
    out = np.zeros(int(SR * d))
    for start, sig in parts:
        i = int(start * SR); n = min(len(sig), len(out) - i)
        out[i:i + n] += sig[:n]
    return out
def metal(d, freqs, k): return sum(np.sin(2 * np.pi * f * t(d) + i) * dec(d, k * (1 + i * .35)) for i, f in enumerate(freqs)) / len(freqs)
def verb(x, d=1.0, wet=.25, hi=4000):
    ir = filt(noise(d) * dec(d, 5 / d), hi=hi); ir /= np.sqrt((ir ** 2).sum())
    out = fftconvolve(np.pad(x, (0, len(ir))), ir)[:len(x) + len(ir)]
    return np.pad(x, (0, len(ir))) + out * wet
PHONE = 400  # 휴대폰 스피커가 제대로 내지 못하는 낮은 소리의 경계(Hz)
def loud(x):  # 0.1초 창에서 가장 큰 순간의 크기(dB)
    w = SR // 10
    return 10 * np.log10((np.convolve(x ** 2, np.ones(w) / w, "same") if len(x) > w else np.mean(x ** 2, keepdims=True)).max() + 1e-12)
def carry(x, limit=8.0):
    """낮은 소리에 배음을 얹는다. 귀는 배음만 듣고도 원래의 낮은 음을 떠올린다. 작은 스피커에서 limit dB보다 많이 줄지 않게 한다."""
    s = butter(4, PHONE, "high", fs=SR, output="sos"); x = x / np.abs(x).max()
    env = sosfilt(butter(1, 30, "low", fs=SR, output="sos"), np.abs(x)) + 1e-4
    push = np.tanh(3.5 * x / env.clip(.05)) * env          # 크기는 따라가고 파형만 각지게
    push = filt(sosfilt(s, push + .5 * np.abs(push)), hi=2600)
    for amount in np.arange(0, 4, .1):
        out = x + push * amount
        if loud(out) - loud(sosfilt(s, out)) <= limit: break
    return out
def save(name, x, peak=.85):
    x = carry(x); x = x / np.abs(x).max() * peak
    n = min(len(x), 400); x[-n:] *= np.linspace(1, 0, n)
    x[:66] *= np.linspace(0, 1, 66)  # 1.5ms. 파형 중간에서 시작하면 딱 소리가 난다
    with wave.open(f"{OUT}/{name}.wav", "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())

def sfx():
    save("swing", filt(noise(.22), 900, 5200) * bump(.22, .35), .5)
    save("swing_heavy", filt(noise(.34), 350, 2600) * bump(.34, .45) + .3 * sweep(.34, 220, 90) * bump(.34, .5), .65)
    save("hit", mix(.22, (0, sweep(.18, 260, 70, 2) * dec(.18, 22)), (0, .8 * filt(noise(.09), 700, 5000) * dec(.09, 55)), (0, .25 * metal(.2, [1730, 2610, 3900], 28))))
    save("hit_heavy", mix(.45, (0, 1.2 * sweep(.4, 210, 42, 2) * dec(.4, 10)), (0, filt(noise(.16), 300, 4200) * dec(.16, 30)), (.01, .3 * metal(.35, [980, 1510, 2740], 14))))
    save("block", mix(.5, (0, metal(.5, [620, 1090, 1770, 2930], 13)), (0, .8 * filt(noise(.05), 1200, 8000) * dec(.05, 70)), (0, .6 * sweep(.15, 180, 80) * dec(.15, 25))))
    save("parry", verb(mix(.9, (0, metal(.9, [1320, 1980, 2640, 3960, 5280], 5)), (0, filt(noise(.05), 2500, 12000) * dec(.05, 60)), (0, .7 * sweep(.25, 160, 50) * dec(.25, 14))), .8, .3, 9000))
    save("guard_up", mix(.14, (0, metal(.14, [480, 910], 40)), (0, .6 * filt(noise(.06), 500, 3000) * dec(.06, 50))), .5)
    save("guard_break", verb(mix(.7, (0, metal(.6, [310, 470, 890, 1310], 8)), (0, filt(noise(.35), 200, 5000) * dec(.35, 12)), (0, sweep(.4, 140, 40) * dec(.4, 8))), .6, .25))
    save("dodge", filt(noise(.26), 300, 1900) * bump(.26, .25), .6)
    save("step", mix(.12, (0, sweep(.1, 120, 60) * dec(.1, 40)), (0, .5 * filt(noise(.05), 600, 2500) * dec(.05, 80))), .6)
    save("player_hurt", mix(.35, (0, sweep(.3, 190, 60, 2) * dec(.3, 12)), (0, .7 * filt(noise(.2), 200, 1800) * dec(.2, 18))))
    save("player_death", verb(mix(1.6, (0, sweep(1.5, 130, 28) * dec(1.5, 2.5)), (0, .5 * filt(noise(.6), 100, 900) * dec(.6, 6)), (.1, .4 * metal(1.4, [98, 147, 233], 2))), 1.5, .4, 1500))
    save("bones", mix(.6, *[(rng.uniform(0, .3) * (i > 0), rng.uniform(.4, 1) * metal(.08, [rng.uniform(700, 1500), rng.uniform(1800, 3200)], 60)) for i in range(13)], (0, .6 * filt(noise(.12), 400, 3000) * dec(.12, 30))))
    save("arrow", mix(.3, (0, .9 * sweep(.08, 420, 110) * dec(.08, 45)), (.01, filt(noise(.26), 1500, 6000) * bump(.26, .15))), .6)
    save("arrow_wall", mix(.15, (0, sweep(.1, 520, 180) * dec(.1, 50)), (0, filt(noise(.05), 1500, 6000) * dec(.05, 90))), .6)
    save("bow_draw", filt(noise(.4), 250, 900) * np.linspace(.2, 1, int(SR * .4)) * (.6 + .4 * np.sign(np.sin(2 * np.pi * 38 * t(.4)))), .4)
    save("cast", verb(sum(np.sin(2 * np.pi * f * t(.9) * (1 + .12 * t(.9))) for f in (174, 261, 349, 523)) * bump(.9, .6), .8, .4), .6)
    save("explosion", verb(mix(.8, (0, 1.3 * sweep(.7, 150, 32, 1.5) * dec(.7, 6)), (0, filt(noise(.6), 80, 2400) * dec(.6, 9))), .7, .3, 2500))
    save("summon", verb(sweep(1.0, 60, 190, .4) * bump(1.0, .7) + .5 * filt(noise(1.0), 150, 900) * bump(1.0, .75), 1.0, .5, 2000), .7)
    save("gate", verb(mix(.8, (0, .7 * filt(noise(.35), 150, 2200) * dec(.35, 4)), (.3, metal(.45, [190, 330, 710, 1240], 9)), (.3, 1.2 * sweep(.3, 110, 40) * dec(.3, 12))), .7, .3))
    save("heal", verb(mix(.6, *[(i * .06, np.sin(2 * np.pi * f * t(.35)) * dec(.35, 9)) for i, f in enumerate((523, 659, 784, 1047))]), .5, .3), .5)
    save("clear", verb(mix(2.0, *[(i * .16, (np.sin(2 * np.pi * f * t(1.5)) + .4 * np.sin(4 * np.pi * f * t(1.5))) * dec(1.5, 2.6)) for i, f in enumerate((146.8, 220, 293.7, 349.2, 440))]), 1.5, .45), .7)
    save("ui_click", mix(.1, (0, metal(.1, [880, 1320], 45))), .5)
    save("roar", verb(mix(1.5, (0, np.tanh(3 * sum(np.sin(2 * np.pi * np.cumsum(f * (1 + .25 * bump(1.4, .3)) * (1 + .03 * noise(1.4))) / SR) for f in (55, 82, 110, 139))) * bump(1.4, .25)), (0, .9 * filt(noise(1.4), 150, 1400) * bump(1.4, .2))), 1.4, .45, 2500))
    save("warcry", verb(mix(.9, (0, np.tanh(2 * sum(np.sin(2 * np.pi * np.cumsum(f * (1 + .2 * bump(.8, .3))) / SR) for f in (147, 220, 294))) * bump(.8, .2)), (0, .5 * filt(noise(.6), 300, 2200) * bump(.6, .2))), .8, .35, 3500), .75)
    save("level_up", verb(mix(1.4, *[(i * .09, (np.sin(2 * np.pi * f * t(1)) + .3 * np.sin(4 * np.pi * f * t(1))) * dec(1, 4)) for i, f in enumerate((293.7, 370, 440, 587.3, 880))]), 1.2, .4), .7)
    save("pickup", verb(mix(.5, (0, metal(.4, [988, 1976, 2960], 12)), (.07, metal(.4, [1319, 2638, 3951], 11))), .5, .3), .6)
    save("chest", verb(mix(1.0, (0, filt(noise(.3), 200, 1600) * bump(.3, .6)), (.22, sweep(.2, 160, 70) * dec(.2, 20)), *[(.3 + i * .05, .5 * metal(.4, [f, f * 2], 10)) for i, f in enumerate((784, 988, 1175, 1568))]), .7, .3), .75)
    save("zap", mix(.3, (0, filt(noise(.3) * (rng.uniform(0, 1, int(SR * .3)) > .6), 1800, 9000) * dec(.3, 14)), (0, .5 * np.sign(sweep(.2, 1400, 200, 2)) * dec(.2, 22))), .55)
    save("equip", mix(.3, (0, metal(.3, [540, 1130, 2210], 20)), (.05, .8 * filt(noise(.1), 400, 3000) * dec(.1, 35))), .6)
    save("upgrade", verb(mix(.9, *[(i * .2, metal(.5, [830 + 60 * i, 1710, 3120], 10) + .0) for i in range(3)]), .5, .25), .75)
    save("boon_open", verb(sum(np.sin(2 * np.pi * f * t(1.2)) for f in (220, 330, 440, 554)) * bump(1.2, .35), 1.2, .5), .5)
    save("boon_pick", verb(mix(1.0, (0, sweep(.5, 90, 45) * dec(.5, 8)), (0, metal(.9, [440, 660, 880, 1320], 5))), 1.0, .4), .75)
    save("deny", mix(.16, (0, np.sign(np.sin(2 * np.pi * 110 * t(.14))) * dec(.14, 18) * .5)), .4)

def region_sfx():
    """새 지역의 환경과 장치 소리."""
    save("cold_wind", verb(filt(noise(2.2), 280, 1500) * bump(2.2, .6) * (1 + .5 * np.sin(2 * np.pi * 2.3 * t(2.2))) + .15 * sweep(2.2, 880, 620) * bump(2.2, .5), 1.2, .4, 5000), .6)
    save("ice_break", verb(mix(.8, *[(rng.uniform(0, .16) * (i > 0), rng.uniform(.3, 1) * metal(.3, [rng.uniform(1900, 3600), rng.uniform(4200, 7400)], 24)) for i in range(11)], (0, filt(noise(.18), 1400, 9000) * dec(.18, 26)), (0, .7 * sweep(.2, 210, 70) * dec(.2, 18))), .5, .25, 9000), .7)
    save("water_rush", verb(filt(noise(1.8), 160, 1300) * bump(1.8, .45) * (1 + .35 * np.sin(2 * np.pi * 5.1 * t(1.8))), 1.0, .4, 2500), .65)
    save("water_burst", verb(mix(.9, (0, filt(noise(.7), 250, 3200) * dec(.7, 7)), (0, 1.1 * sweep(.4, 190, 55, 1.6) * dec(.4, 9)), *[(.08 + .05 * i, .3 * sweep(.09, rng.uniform(500, 900), rng.uniform(1100, 1900)) * bump(.09, .4)) for i in range(7)]), .7, .3, 3500), .75)
    save("warp", verb(mix(.9, (0, sweep(.55, 180, 1500, .6) * bump(.55, .8)), (.3, sweep(.5, 1300, 90, 2) * dec(.5, 7)), (0, .4 * filt(noise(.6), 900, 5000) * bump(.6, .6))), .9, .45, 6000), .6)
    save("gravity", verb(mix(1.6, (0, np.sin(2 * np.pi * np.cumsum(38 + 26 * bump(1.5, .7) + 6 * np.sin(2 * np.pi * 7 * t(1.5))) / SR) * bump(1.5, .6)), (0, .35 * filt(noise(1.5), 60, 500) * bump(1.5, .7))), 1.4, .5, 1200), .8)
    save("secret", verb(mix(2.0, (0, .8 * filt(noise(.7), 90, 700) * bump(.7, .5)), *[(.35 + i * .13, metal(1.1, [f, f * 2.01], 4)) for i, f in enumerate((370, 440, 554, 740, 880))]), 1.4, .45), .7)
    save("achievement", verb(mix(1.6, *[(i * .1, (np.sin(2 * np.pi * f * t(1.1)) + .35 * np.sin(6 * np.pi * f * t(1.1))) * dec(1.1, 3.4)) for i, f in enumerate((440, 554, 659, 880, 1109))]), 1.2, .4), .65)

def new_sfx():
    """황무지, 생체수림, 태초의 심연에서 쓰는 소리."""
    save("fire", verb(mix(1.1, (0, filt(noise(1.0), 220, 2600) * bump(1.0, .25) * (1 + .5 * np.sin(2 * np.pi * 13 * t(1.0)))), (0, .5 * sweep(.5, 130, 60) * dec(.5, 6)), *[(rng.uniform(.1, .8), .5 * filt(noise(.03), 2500) * dec(.03, 120)) for _ in range(9)]), .5, .22, 4500), .62)
    save("lava", verb(mix(1.4, (0, filt(noise(1.3), 50, 420) * bump(1.3, .5)), *[(i * .17 + rng.uniform(0, .06), .8 * sweep(.2, rng.uniform(70, 110), rng.uniform(170, 260)) * bump(.2, .6)) for i in range(7)]), .8, .3, 1600), .72)
    save("heat", verb(mix(1.6, (0, .5 * sweep(1.4, 300, 1250, .8) * bump(1.4, .8)), (0, .7 * filt(noise(1.4), 1800, 7000) * bump(1.4, .75)), (0, .35 * sweep(1.4, 75, 95) * bump(1.4, .7))), 1.0, .35, 6000), .6)
    save("beam", verb(mix(1.7, (0, sum(np.sin(2 * np.pi * f * t(1.5) + 1.6 * np.sin(2 * np.pi * 31 * t(1.5))) / (i + 1) for i, f in enumerate((92, 138, 277, 553))) * bump(1.5, .2)), (0, .5 * sweep(.35, 2200, 260, 2) * dec(.35, 9)), (0, .3 * filt(noise(1.5), 1500, 6000) * bump(1.5, .25))), .7, .28, 5000), .68)
    save("vine", verb(mix(.7, *[(i * .035, rng.uniform(.4, 1) * filt(noise(.09), rng.uniform(300, 700), rng.uniform(1400, 3200)) * dec(.09, 40)) for i in range(9)], (0, .6 * sweep(.3, 260, 110) * bump(.3, .3)), (.18, filt(noise(.25), 500, 3600) * dec(.25, 14))), .4, .2, 4000), .68)
    save("splat", verb(mix(.6, (0, filt(noise(.3), 120, 1500) * dec(.3, 13)), (0, sweep(.22, 240, 60, 1.5) * dec(.22, 13)), *[(.05 + .04 * i, .4 * sweep(.07, rng.uniform(260, 480), rng.uniform(500, 900)) * bump(.07, .4)) for i in range(5)]), .35, .18, 2600), .72)
    save("burrow", verb(mix(1.2, (0, filt(noise(1.1), 45, 380) * bump(1.1, .3) * (1 + .7 * np.sin(2 * np.pi * 17 * t(1.1)))), (0, .8 * sweep(.7, 90, 34) * dec(.7, 4)), *[(rng.uniform(.1, .9), .35 * filt(noise(.05), 900, 3000) * dec(.05, 70)) for _ in range(8)]), .7, .25, 1800), .8)

def loopify(x, n):
    """n 이후의 잔향을 앞에 겹쳐 이음매 없는 루프로 만든다."""
    head = x[:n].copy(); tail = x[n:2 * n]; head[:len(tail)] += tail
    return head
def save_music(name, stereo, peak):
    stereo = stereo / np.abs(stereo).max() * peak
    raw = (stereo.T * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(SR), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", "4", f"{OUT}/{name}.ogg"], input=raw, check=True)
def note(m): return 440 * 2 ** ((m - 69) / 12)
def pad(m, d):
    x = t(d); f = note(m); env = np.minimum(1, x / 1.6) * np.minimum(1, (d - x) / 1.6)
    return sum(np.sin(2 * np.pi * f * h * (1 + s) * x + h) / h ** 1.6 for h in range(1, 6) for s in (-.0025, .0025)) * env

def boss_music():
    beat = 60 / 138; bar = beat * 4; bars = 24; n = int(bar * bars * SR)
    L = np.zeros(2 * n); R = np.zeros(2 * n)
    def add(sig, at, g=.5, vol=1.0):
        s = int(at * SR); e = s + len(sig); L[s:e] += sig * vol * (1 - g) * 2; R[s:e] += sig * vol * g * 2
    kick = sweep(.35, 140, 40, 2) * dec(.35, 10); boom = sweep(1.0, 95, 30, 2) * dec(1.0, 4)
    snap = filt(noise(.22), 600, 5200) * dec(.22, 22) + .6 * sweep(.22, 220, 120) * dec(.22, 20)
    hat = filt(noise(.05), 6500) * dec(.05, 85)
    roots = [38, 38, 41, 39, 38, 36, 34, 37]
    for b in range(bars):
        o = b * bar; root = roots[(b // 1) % 8]; full = b >= 4
        for i, k in enumerate((0, .75, 1.5, 2, 2.75, 3.5) if full else (0, 2)): add(kick, o + k * beat, .5, .9)
        if b % 4 == 0: add(boom, o, .5, .9)
        if full:
            for k in (1, 3): add(snap, o + k * beat, .55, .5)
            for k in range(8): add(hat, o + k * beat / 2, .3 + .4 * (k % 2), .16)
        for i in range(8):  # 스타카토 현악
            for j, m in enumerate((root, root + 12, root + (15 if i % 3 else 13))):
                d = beat / 2 * .8; x = t(d); f = note(m); s = sum(np.sin(2 * np.pi * f * h * (1 + .002 * j) * x) / h for h in range(1, 14))
                add(filt(s, hi=1500 + 70 * b) * dec(d, 9) * np.minimum(1, x / .008), o + i * beat / 2, .35 + .15 * j, .30 if j == 0 else .2)
        for j, m in enumerate((root + 24, root + 27, root + 31)):  # 합창
            p = pad(m, bar + 1.0) * (.10 if full else .16); add(p, o, .3 + .2 * j)
        if b >= 8:
            tune = ((74, 1), (77, .5), (76, .5), (74, 1), (73, 1)) if b % 2 == 0 else ((70, 1), (69, .5), (70, .5), (73, 1), (74, 1))
            at = 0
            for m, length in tune:
                d = beat * length * 1.15; x = t(d); f = note(m + (12 if b >= 16 else 0)); s = sum(np.sin(2 * np.pi * f * h * x + .25 * np.sin(2 * np.pi * 5.5 * x)) / h ** 1.2 for h in range(1, 9))
                add(s * np.minimum(1, x / .03) * dec(d, 1.6), o + at * beat, .6, .17); at += length
    wet = [verb(c, 1.6, .25, 3500)[:2 * n] for c in (L, R)]
    save_music("music_boss", np.tanh(np.stack([loopify(c, n) for c in wet]) * .75), .78)

def music():
    # D 프리지안. 두 곡이 같은 조성이라 전환이 자연스럽다.
    beat = 60 / 112; bar = beat * 4; bars = 16
    n = int(bar * bars * SR)
    chords = [(38, 45, 50, 53), (38, 45, 50, 53), (39, 46, 51, 55), (38, 45, 50, 57)]
    def bed(scale):
        L = np.zeros(2 * n); R = np.zeros(2 * n)
        for i in range(8):
            for j, m in enumerate(chords[(i // 2) % 4]):
                p = pad(m, bar * 2 + 1.6) * scale; s = int(i * 2 * bar * SR); e = s + len(p); g = .35 + .1 * j
                L[s:e] += p * (1 - g); R[s:e] += p * g
        return L, R
    L, R = bed(.30)
    wind = filt(noise(n / SR), 120, 500)
    wind = np.pad(wind * (.6 + .4 * np.sin(2 * np.pi * 3 * np.arange(len(wind)) / n)), (0, 2 * n - len(wind)))
    L += wind * .5; R += np.roll(wind, 9000) * .5
    for i in range(14):  # 물방울 / 먼 종소리
        s = int(rng.uniform(0, n)); f = note(rng.choice([74, 77, 81, 82, 86])); d = metal(1.8, [f, f * 2.01, f * 2.98], 3) * .22
        g = rng.uniform(.2, .8); L[s:s + len(d)] += d * g; R[s:s + len(d)] += d * (1 - g)
    wet = [verb(c, 2.5, .5, 2500)[:2 * n] for c in (L, R)]
    save_music("music_ambient", np.stack([loopify(c, n) for c in wet]), .6)

    L, R = bed(.20)
    def add(sig, at, g=.5, vol=1.0):
        s = int(at * SR); e = s + len(sig); L[s:e] += sig * vol * (1 - g) * 2; R[s:e] += sig * vol * g * 2
    kick = sweep(.4, 130, 38, 2) * dec(.4, 9)
    tom = sweep(.35, 170, 75, 1.5) * dec(.35, 11) + .2 * filt(noise(.35), 200, 900) * dec(.35, 25)
    snap = filt(noise(.2), 700, 5000) * dec(.2, 26) + .6 * sweep(.2, 210, 130) * dec(.2, 22)
    hat = filt(noise(.05), 6000) * dec(.05, 90)
    riff = [38, 38, 50, 38, 39, 38, 48, 45]
    for b in range(bars):
        o = b * bar; root = chords[(b // 4) % 4][0] - 38
        for k in (0, 1.5, 2, 3.5): add(kick, o + k * beat, .5, .95)
        for k in (1, 3): add(snap, o + k * beat, .55, .5)
        for k in range(16): add(hat, o + k * beat / 4, .35 + .3 * (k % 2), .10 + .08 * (k % 4 == 2))
        if b % 4 == 3:
            for i, k in enumerate((2.5, 2.75, 3, 3.25, 3.5, 3.75)): add(tom, o + k * beat, .25 + i * .1, .6)
        for i, m in enumerate(riff):
            d = beat / 2 * .92; f = note(m + root); x = t(d)
            saw = sum(np.sin(2 * np.pi * f * h * x) / h for h in range(1, 12)); add(filt(saw, hi=900 + 60 * b) * dec(d, 5), o + i * beat / 2, .5, .34)
        if b >= 8:
            for i, m in enumerate((74, 75, 74, 69) if b % 2 == 0 else (72, 70, 69, 70)):
                d = beat * 1.1; x = t(d); f = note(m); s = sum(np.sin(2 * np.pi * f * h * x + .3 * np.sin(2 * np.pi * 5 * x)) / h ** 1.3 for h in range(1, 7))
                add(s * np.minimum(1, x / .04) * dec(d, 2.2), o + i * beat, .62, .16)
    wet = [verb(c, 1.4, .22, 3500)[:2 * n] for c in (L, R)]
    save_music("music_combat", np.tanh(np.stack([loopify(c, n) for c in wet]) * .8), .75)

REGIONS = {
    # 근음, 음계, 화음(근음 기준), 빠르기, 음색
    "frost": dict(root=45, scale=(0, 2, 3, 7, 8, 12, 14, 15), chords=((0, 7, 12, 15), (-4, 3, 8, 12), (-2, 5, 10, 14), (0, 7, 14, 15)), bpm=(104, 132), kind="bell"),
    "sunken": dict(root=41, scale=(0, 2, 4, 6, 7, 11, 12, 14), chords=((0, 7, 11, 16), (2, 9, 14, 18), (-1, 6, 11, 14), (0, 7, 12, 14)), bpm=(96, 126), kind="harp"),
    "void": dict(root=37, scale=(0, 1, 4, 6, 7, 10, 12, 13), chords=((0, 6, 12, 13), (1, 7, 13, 18), (-2, 4, 10, 16), (0, 6, 10, 13)), bpm=(118, 144), kind="glass"),
    "ash": dict(root=40, scale=(0, 1, 4, 5, 7, 8, 10, 12), chords=((0, 7, 12, 16), (1, 8, 13, 17), (-2, 5, 10, 13), (0, 4, 7, 12)), bpm=(112, 146), kind="brass"),
    "grove": dict(root=43, scale=(0, 2, 3, 6, 7, 8, 11, 12), chords=((0, 7, 11, 15), (-1, 6, 8, 14), (3, 6, 11, 18), (0, 3, 8, 12)), bpm=(90, 124), kind="marimba"),
    "origin": dict(root=36, scale=(0, 2, 4, 7, 9, 11, 12, 14), chords=((0, 7, 14, 16), (-3, 4, 9, 16), (5, 9, 12, 19), (-5, 2, 11, 14)), bpm=(126, 152), kind="choir"),
    "ink": dict(root=38, scale=(0, 2, 5, 7, 9, 12, 14, 17), chords=((0, 7, 12, 14), (-3, 4, 9, 12), (-5, 2, 7, 14), (0, 5, 7, 12)), bpm=(108, 148), kind="harp"),
    "endless": dict(root=38, scale=(0, 1, 3, 6, 7, 8, 11, 12), chords=((0, 6, 7, 12), (1, 7, 8, 13), (-1, 5, 11, 12), (3, 6, 12, 15)), bpm=(138, 160), kind="glass"),
}

def lead(kind, m, d):
    x = t(d); f = note(m)
    if kind == "bell": return metal(d, [f, f * 2.76, f * 5.4, f * 8.9], 2.4)
    if kind == "brass":  # 나팔처럼 천천히 열리는 소리
        env = np.minimum(1, x / .07) * dec(d, 1.5)
        return filt(sum(np.sin(2 * np.pi * f * h * x * (1 + .0012 * np.sin(2 * np.pi * 5 * x))) / h for h in range(1, 10)), hi=2300) * env * .8
    if kind == "marimba":  # 나무를 두드리는 소리와 축축한 울림
        return (np.sin(2 * np.pi * f * x) * dec(d, 5) + .5 * np.sin(2 * np.pi * f * 3.93 * x) * dec(d, 14) + .25 * np.sin(2 * np.pi * f * .5 * x + 2 * np.sin(2 * np.pi * 3 * x)) * dec(d, 3))
    if kind == "choir":  # 모음처럼 울리는 목소리
        env = np.minimum(1, x / .18) * dec(d, 1.1); v = sum(np.sin(2 * np.pi * f * h * (1 + s) * x + .3 * np.sin(2 * np.pi * 4.7 * x)) * (np.exp(-((f * h - 620) / 260) ** 2) + .8 * np.exp(-((f * h - 1050) / 320) ** 2) + .25 / h) for h in range(1, 9) for s in (-.003, .003))
        return v * env * .6
    if kind == "harp": return sum(np.sin(2 * np.pi * f * h * x) / h ** 1.4 * dec(d, 2.2 + h) for h in range(1, 7))
    return sum(np.sin(2 * np.pi * f * h * x + 1.6 * np.sin(2 * np.pi * f * 1.41 * x) * dec(d, 3)) / h ** 1.5 for h in range(1, 5)) * dec(d, 2.6)

def region_music(name):
    """지역마다 배경, 전투, 보스 세 곡. 음계와 음색이 같아 이어서 들어도 어색하지 않다."""
    p = REGIONS[name]; root = p["root"]
    # 배경: 느린 화음 위에 지역 악기와 환경음
    beat = 60 / 72; bar = beat * 4; bars = 16; n = int(bar * bars * SR); L = np.zeros(2 * n); R = np.zeros(2 * n)
    def add(sig, at, g=.5, vol=1.0):
        s = int(at * SR); e = min(s + len(sig), 2 * n); L[s:e] += sig[:e - s] * vol * (1 - g) * 2; R[s:e] += sig[:e - s] * vol * g * 2
    for i in range(8):
        for j, c in enumerate(p["chords"][i % 4]): add(pad(root + c, bar * 2 + 1.6), i * 2 * bar, .32 + .12 * j, .26)
    if name == "frost":
        w = filt(noise(n / SR), 350, 1700) * (.5 + .5 * np.sin(2 * np.pi * 5 * np.arange(n) / n)) ** 2; amb = .55
    elif name == "sunken":
        w = filt(noise(n / SR), 60, 420) * (.7 + .3 * np.sin(2 * np.pi * 9 * np.arange(n) / n)); amb = .8
    elif name == "ash":  # 메마른 바람과 멀리서 끓는 땅
        w = filt(noise(n / SR), 220, 900) * (.45 + .55 * np.sin(2 * np.pi * 7 * np.arange(n) / n)) ** 2 + .8 * filt(noise(n / SR), 40, 130); amb = .7
    elif name == "grove":  # 숲이 숨 쉰다
        w = filt(noise(n / SR), 90, 620) * np.maximum(np.sin(2 * np.pi * 16 * np.arange(n) / n), 0) ** 1.5; amb = .9
    else:
        w = filt(noise(n / SR), 40, 160) * (.6 + .4 * np.sin(2 * np.pi * 4 * np.arange(n) / n)); amb = 1.1
    add(w, 0, .4, amb); add(np.roll(w, 12000), 0, .6, amb * .6)
    if name == "sunken":  # 거품
        for i in range(40): add(sweep(.12, rng.uniform(300, 700), rng.uniform(900, 1700)) * bump(.12, .4), rng.uniform(0, n / SR - 1), rng.uniform(.15, .85), .1)
    if name == "void":  # 멀어지는 떨림
        for i in range(8): add(sweep(3.0, rng.uniform(300, 900), rng.uniform(80, 200)) * bump(3.0, .3), i * bar * 2 + rng.uniform(0, 2), rng.uniform(.2, .8), .09)
    if name == "ash":  # 불티
        for i in range(60): add(filt(noise(.03), 2200) * dec(.03, 130), rng.uniform(0, n / SR - 1), rng.uniform(.1, .9), .12)
    if name == "grove":  # 맥박과 물방울
        for i in range(bars * 2): add(sweep(.3, 72, 44) * dec(.3, 9), i * bar / 2, .5, .5); add(sweep(.3, 66, 40) * dec(.3, 10), i * bar / 2 + .28, .5, .35)
        for i in range(26): add(sweep(.08, rng.uniform(700, 1100), rng.uniform(1300, 2200)) * bump(.08, .3), rng.uniform(0, n / SR - 1), rng.uniform(.1, .9), .09)
    if name == "origin":  # 별이 스치는 소리
        for i in range(22): add(metal(2.2, [f := rng.uniform(1300, 3400), f * 1.503], 2.6), rng.uniform(0, n / SR - 3), rng.uniform(.1, .9), .035)
    phrase = [0, 3, 5, 4, None, 2, 1, None, 6, 5, 3, None, 4, 2, 0, None]
    for i in range(32):
        k = phrase[(i * (1 if i < 16 else 3)) % 16]
        if k is not None: add(lead(p["kind"], root + 24 + p["scale"][k], 3.0), i * beat * 2 + rng.uniform(0, .04), rng.uniform(.25, .75), .2)
    wet = [verb(c, 3.0, .5, 4500 if name == "frost" else 2600)[:2 * n] for c in (L, R)]
    save_music(f"music_{name}", np.stack([loopify(c, n) for c in wet]), .6)
    # 전투와 보스
    for boss in (False, True):
        beat = 60 / p["bpm"][boss]; bar = beat * 4; bars = 24 if boss else 16; n = int(bar * bars * SR); L = np.zeros(2 * n); R = np.zeros(2 * n)
        kick = sweep(.36, 135, 40, 2) * dec(.36, 10); snap = filt(noise(.2), 700, 5200) * dec(.2, 25) + .6 * sweep(.2, 215, 125) * dec(.2, 21)
        hat = filt(noise(.05), 6500) * dec(.05, 88); tom = sweep(.35, 165, 70, 1.5) * dec(.35, 11); boom = sweep(1.0, 92, 30, 2) * dec(1.0, 4)
        kicks = {"frost": (0, 1.5, 2, 3.25), "sunken": (0, .75, 2, 2.75), "void": (0, .5, 1.75, 2.5, 3.25), "ash": (0, .75, 1.5, 2.25, 3), "grove": (0, 1.25, 2, 3.5), "origin": (0, .5, 1.5, 2, 2.75, 3.5), "ink": (0, 1, 1.5, 2.5, 3.5), "endless": (0, .5, 1, 1.75, 2.25, 3, 3.5)}[name]
        for b in range(bars):
            o = b * bar; chord = p["chords"][(b // 2) % 4]; low = root + chord[0]; full = not boss or b >= 4
            for k in kicks if full else (0, 2): add(kick, o + k * beat, .5, .9)
            if boss and b % 4 == 0: add(boom, o, .5, .9)
            if full:
                for k in (1, 3): add(snap, o + k * beat, .55, .45)
                for k in range(16 if boss else 8): add(hat, o + k * beat / (4 if boss else 2), .3 + .4 * (k % 2), .1 + .05 * (k % 4 == 2))
            if b % 4 == 3:
                for i, k in enumerate((2.5, 2.75, 3, 3.25, 3.5, 3.75)): add(tom, o + k * beat, .25 + i * .1, .6)
            for i in range(8):  # 저음
                m = low + (0, 0, 12, 0, 7, 0, 12, 7)[i]; d = beat / 2 * .9; x = t(d); f = note(m)
                saw = sum(np.sin(2 * np.pi * f * h * x) / h for h in range(1, 12)); add(filt(saw, hi=800 + 55 * b) * dec(d, 5), o + i * beat / 2, .5, .32)
            for j, c in enumerate(chord): add(pad(root + 12 + c, bar + 1.0), o, .3 + .13 * j, .12 if boss else .07)
            if b % 2 == 0 or boss:  # 지역 악기의 반복 선율
                for i in range(8):
                    k = (0, 2, 4, 5, 7, 5, 4, 2)[(i + b) % 8]; add(lead(p["kind"], root + 24 + p["scale"][k], beat * 1.6), o + i * beat / 2, .25 + .5 * (i % 2), .13)
            if b >= bars // 3:
                tune = ((4, 1.5), (5, .5), (3, 1), (2, 1)) if b % 2 == 0 else ((1, 1), (2, 1), (0, 2)); at = 0
                for k, length in tune:
                    d = beat * length * 1.1; x = t(d); f = note(root + 24 + p["scale"][k] + (12 if boss and b >= 16 else 0)); v = sum(np.sin(2 * np.pi * f * h * x + .25 * np.sin(2 * np.pi * 5.3 * x)) / h ** 1.25 for h in range(1, 9))
                    add(v * np.minimum(1, x / .04) * dec(d, 1.5), o + at * beat, .6, .15); at += length
        wet = [verb(c, 1.6, .25, 3600)[:2 * n] for c in (L, R)]
        save_music(f"music_{name}_{'boss' if boss else 'combat'}", np.tanh(np.stack([loopify(c, n) for c in wet]) * .8), .76)

def steed_sfx():
    # 탈것: 발굽, 부르는 휘파람, 코울음
    save("hoof", mix(.2, (0, sweep(.12, 210, 90) * dec(.12, 34)), (0, .8 * filt(noise(.06), 500, 1900) * dec(.06, 70)), (.07, .45 * sweep(.1, 180, 80) * dec(.1, 40))), .6)
    glide = np.concatenate([np.linspace(1500, 2300, int(SR * .16)), np.linspace(2300, 1700, int(SR * .1)), np.linspace(1750, 2600, int(SR * .22))])
    tone = np.sin(2 * np.pi * np.cumsum(glide) / SR)
    save("whistle", verb((tone + .12 * filt(noise(len(tone) / SR), 1500, 4000)[:len(tone)]) * np.interp(np.arange(len(tone)) / SR, [0, .03, .22, .26, .3, .42, .48], [0, 1, .8, .1, .9, .8, 0]), .7, .2), .5)
    puff = filt(noise(.5), 180, 1500) * bump(.5, .15) * (1 + .7 * np.sign(np.sin(2 * np.pi * 26 * t(.5))))
    save("snort", mix(.55, (0, puff), (0, .4 * sweep(.35, 150, 90) * bump(.35, .2))), .6)

def fate_sfx():
    save("card_flip", mix(.2, (0, .9 * filt(noise(.07), 1200, 6500) * bump(.07, .3)), (.05, .55 * filt(noise(.05), 700, 3800) * dec(.05, 60)), (.05, .35 * sweep(.1, 260, 150) * dec(.1, 30))), .45)
    save("heartbeat", mix(.75, *[(at, a * sweep(.2, 92, 46) * dec(.2, 15)) for at, a in ((0, 1.), (.17, .7), (.42, 1.), (.57, .75))]), .8)
    bells = [(i * .055, .8 * metal(.8, [f, f * 2.01, f * 3.02], 5)) for i, f in enumerate((523, 659, 784, 1047, 1319, 1568, 2093))]
    coins = [(.36 + i * .045 + rng.uniform(0, .02), .32 * metal(.35, [f, f * 1.51], 12)) for i, f in enumerate(rng.uniform(1900, 3600, 16))]
    save("jackpot", verb(mix(2.0, (0, .7 * sweep(.35, 120, 60) * dec(.35, 9)), *bells, *coins), 1.2, .35, hi=7000), .8)

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    if len(sys.argv) > 2 or (len(sys.argv) == 2 and sys.argv[1] in REGIONS):  # 이름을 준 지역의 음악만
        for name in sys.argv[1:]: region_music(name)
        sys.exit()
    if sys.argv[1:] == ["steed"]:  # 탈것 소리만
        steed_sfx(); sys.exit()
    if sys.argv[1:] == ["sfx"]:  # 음악은 두고 효과음만
        sfx(); region_sfx(); new_sfx(); steed_sfx(); fate_sfx()
        sys.exit()
    if sys.argv[1:] == ["fate"]:  # 뽑기판 소리만
        fate_sfx()
        sys.exit()
    if sys.argv[1:] == ["new"]:
        new_sfx()
        sys.exit()
    if len(sys.argv) > 1:  # 새 지역 소리만
        region_sfx()
        for name in REGIONS: region_music(name)
        sys.exit()
    sfx(); music(); boss_music(); region_sfx(); new_sfx(); steed_sfx(); fate_sfx()
    for name in REGIONS: region_music(name)
