"""ABYSSAL 효과음/음악 합성기. 외부 샘플 없이 numpy로만 생성한다.
사용법: python3 tools/make_audio.py  (numpy, scipy, ffmpeg 필요)"""
import subprocess, wave, os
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
def save(name, x, peak=.85):
    x = x / np.abs(x).max() * peak
    n = min(len(x), 400); x[-n:] *= np.linspace(1, 0, n)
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

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True); sfx(); music(); boss_music()
