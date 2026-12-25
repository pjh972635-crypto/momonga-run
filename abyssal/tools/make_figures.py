"""직업 열 명의 얼굴과 색판을 그린다. 실행: python3 tools/make_figures.py (pillow 필요)
색판은 8칸 x 4줄이고 칸마다 위에서 아래로 어두워진다. 칸의 뜻은 tools/figure.gd와 같다."""
import colorsys
import math
import os

from PIL import Image, ImageDraw, ImageFilter

OUT = "assets/characters/figures/"
CELLS = ["skin", "blush", "hair", "hair2", "main", "main2", "sub", "sub2",
         "light", "trim", "trim2", "leather", "leather2", "metal", "metal2", "glow",
         "boot", "black", "cape", "lining", "white", "gem", "fur", "bone",
         "eye", "strap", "sock", "spare1", "spare2", "spare3", "spare4", "spare5"]
GLOW = ("glow", "gem")

COMMON = dict(skin="f6d3bd", blush="eea893", trim="d9ad55", trim2="9a6b34", leather="6e4a34", leather2="4a3128",
              metal="c3cbd8", metal2="6d7587", black="2a2730", white="f1ece4", bone="e3d8bf", light="ece4d6",
              boot="4b3a35", strap="5b3d2e", sock="38323c", fur="d8cbb8", eye="ffffff",
              spare1="888888", spare2="888888", spare3="888888", spare4="888888", spare5="888888")
PLANS = {
    "knight": dict(hair="7b4f36", hair2="9c6b48", main="4a6190", main2="33456d", sub="8b2f36", sub2="5f1f29", cape="a03238",
                   lining="5b1c26", light="dfe3ea", boot="aeb7c6", glow="ffd98a", gem="7fc4ff"),
    "mage": dict(hair="b7a3dc", hair2="d3c4ef", main="4b3a80", main2="33275c", sub="eee6f2", sub2="b8a9d0", cape="3e3070",
                 lining="7a5cc0", boot="3a2d5e", sock="2f2748", glow="b88cff", gem="a678ff", leather="4a3a5e"),
    "rogue": dict(hair="2e2a33", hair2="4a4250", main="37323a", main2="26222a", sub="a5303a", sub2="6d1f2b", cape="3a2f35",
                  lining="7a2430", boot="3a2c28", glow="ff5a5a", gem="d8414c", leather="6a4433", leather2="432b24", metal="d4dae4"),
    "ranger": dict(hair="e6c47e", hair2="f5dfa6", main="4c7040", main2="33502f", sub="8a5f3c", sub2="5e3f2a", cape="456b3a",
                   lining="2f4a2b", boot="6b4630", sock="43342e", glow="b8f080", gem="7fe0a0", light="d9cfa8"),
    "cleric": dict(hair="e9e0dc", hair2="ffffff", main="f3ebdf", main2="d3c4b0", sub="e2cfa6", sub2="b99a63", cape="efe6d8",
                   lining="cbb68f", boot="ece2d2", sock="d9cbb8", glow="ffe49a", gem="8fe6c8", light="ffffff"),
    "berserker": dict(hair="b5333a", hair2="d8534e", main="54402f", main2="3a2c24", sub="9c2f33", sub2="661f27", cape="8a2b30",
                      lining="54202a", boot="4b382e", fur="e2d6c6", glow="ff5a3a", gem="e8483a", skin="e9b896", blush="d08a6e",
                      metal="b9bfca", light="cdbfae"),
    "abyssal": dict(hair="2c2f3c", hair2="47505f", main="28454f", main2="1b2f3a", sub="2f7f7c", sub2="1f5a5c", cape="1f5a60",
                    lining="2f9a90", boot="2c3440", sock="2b2f3c", glow="4ff5cf", gem="5cf0d4", skin="f3d6c6", light="8fe0d0"),
    "shade": dict(hair="37314a", hair2="544a70", main="35314a", main2="242133", sub="54458c", sub2="3a2f66", cape="3d3568",
                  lining="6a4fc0", boot="2f2b3c", glow="a06bff", gem="9a62ff", metal="a5a8bd", metal2="565468", trim="9d93b8", trim2="5f5678"),
    "warlock": dict(hair="2b2a36", hair2="47455a", main="333138", main2="232228", sub="56642e", sub2="39451f", cape="2d2b34",
                    lining="4d6a22", boot="33303a", glow="a8f03c", gem="9ae838", trim="b39a5a", trim2="6f5c34", skin="efd0bd"),
    "chainer": dict(hair="c3c0d6", hair2="e2e0f0", main="3b343c", main2="27232a", sub="a22f3a", sub2="6b1f2a", cape="8f2a35",
                    lining="541a24", boot="8f2f38", sock="3a2f38", glow="ff6a5a", gem="ef4a4a", metal="98a0b0", metal2="555a68"),
}
# 염색 외형: (옷감의 빛깔, 채도, 밝기), 테의 빛깔 배율. 머리와 살빛은 그대로 둔다.
DYES = {
    "knight_black": ((258, .16, .62), (.62, .6, .66)), "knight_white": ((44, .16, 1.55), (1.08, 1.0, .9)), "knight_void": ((272, .5, .78), (.72, .62, 1.0)),
    "mage_ember": ((12, .62, 1.05), (1.05, .85, .7)), "mage_star": ((222, .55, 1.15), (.95, 1.0, 1.2)), "mage_abyss": ((176, .55, .95), (.75, 1.0, .95)),
    "rogue_blood": ((354, .5, 1.0), (.85, .7, .7)), "rogue_frost": ((204, .3, 1.9), (1.0, 1.1, 1.2)), "rogue_gold": ((40, .45, 1.35), (1.1, 1.0, .8)),
    "ranger_autumn": ((24, .55, 1.15), (1.05, .9, .75)), "ranger_night": ((234, .36, .85), (.8, .85, 1.05)), "ranger_reef": ((180, .5, 1.1), (.85, 1.05, 1.0)),
    "cleric_dawn": ((346, .22, .96), (1.05, .95, .8)), "cleric_judge": ((232, .24, .45), (.85, .85, 1.0)), "cleric_glacier": ((206, .22, .98), (.9, 1.05, 1.2)),
    "berserker_ash": ((20, .06, .95), (.75, .75, .78)), "berserker_storm": ((212, .42, 1.15), (.9, 1.0, 1.2)), "berserker_inferno": ((10, .68, 1.2), (.8, .65, .6)),
    "abyssal_coral": ((8, .48, 1.45), (1.05, .9, .8)), "abyssal_ink": ((258, .4, .9), (.85, .75, 1.1)), "abyssal_pearl": ((176, .14, 2.4), (1.1, 1.1, 1.1)),
    "shade_crimson": ((350, .55, 1.0), (.8, .6, .65)), "shade_jade": ((158, .45, 1.0), (.75, .95, .85)), "shade_silver": ((224, .14, 2.1), (1.15, 1.15, 1.2)),
    "warlock_plague": ((92, .4, 1.1), (1.0, 1.05, .8)), "warlock_bone": ((38, .18, 2.6), (.8, .75, .65)), "warlock_night": ((236, .42, 1.0), (1.0, 1.0, 1.2)),
    "chainer_deep": ((196, .46, 1.1), (.85, 1.0, 1.0)), "chainer_rust": ((14, .55, 1.15), (.95, .7, .55)), "chainer_warden": ((226, .28, 1.05), (1.1, 1.0, .75)),
}
FABRIC = ("main", "main2", "sub", "sub2", "cape", "lining", "sock")
TRIM = ("trim", "trim2", "metal", "metal2", "boot")


def rgb(text):
    return tuple(int(text[i:i + 2], 16) / 255 for i in (0, 2, 4))


def shaded(color, cell, t):
    """t 0은 빛, 1은 그늘. 그늘로 갈수록 보랏빛이 돈다."""
    h, s, v = colorsys.rgb_to_hsv(*color)
    if cell in GLOW:
        k = 1.12 - .3 * t
        return tuple(min(1, c * k + .12 * (1 - t)) for c in color)
    if cell in ("hair", "hair2"):
        # 정수리 아래에 밝은 띠가 한 줄 흐른다.
        band = math.exp(-((t - .27) / .075) ** 2) * .3
        k = 1.04 - .5 * t + band
    elif cell in ("metal", "metal2"):
        band = math.exp(-((t - .22) / .09) ** 2) * .16
        k = 1.05 - .52 * t + band
    elif cell in ("skin", "blush"):
        warm = (1 - .02 * t, 1 - .22 * t, 1 - .26 * t)
        return tuple(min(1, c * w * (1.02 - .08 * t)) for c, w in zip(color, warm))
    else:
        k = 1.12 - .6 * t
    out = [c * k for c in color]
    mix = .16 * t
    violet = (.32 * v, .24 * v, .46 * v)
    return tuple(max(0, min(1, c * (1 - mix) + g * mix)) for c, g in zip(out, violet))


def palette(colors, path):
    wide, tall = 8, 32
    pic = Image.new("RGB", (8 * wide, 4 * tall))
    for i, cell in enumerate(CELLS):
        for y in range(tall):
            c = shaded(colors[cell], cell, y / (tall - 1))
            for x in range(wide):
                pic.putpixel((i % 8 * wide + x, i // 8 * tall + y), tuple(round(v * 255) for v in c))
    pic.save(path, optimize=True)


def mute(c, cell):
    """선의 분위기를 지키도록 가장 센 채도만 누른다."""
    if cell in GLOW:
        return c
    h, s, v = colorsys.rgb_to_hsv(*c)
    return colorsys.hsv_to_rgb(h, min(s, .62), v)


os.makedirs(OUT, exist_ok=True)
base = {}
for name, plan in PLANS.items():
    base[name] = {cell: mute(rgb({**COMMON, **plan}[cell]), cell) for cell in CELLS}
    palette(base[name], OUT + name + ".png")
for name, ((hue, sat, val), trim) in DYES.items():
    colors = dict(base[name.split("_")[0]])
    for cell in FABRIC:
        h, s, v = colorsys.rgb_to_hsv(*colors[cell])
        colors[cell] = colorsys.hsv_to_rgb(hue / 360, min(.62, sat * (1.15 if cell in ("sub", "lining") else 1)), min(.94, v * val))
    for cell in TRIM:
        colors[cell] = tuple(min(1, c * k) for c, k in zip(colors[cell], trim))
    palette(colors, OUT + name + ".png")
# 마을 사람: (바탕이 되는 색, 머리, 살빛, 옷 (빛깔, 채도, 밝기)). 주인공과 쌍둥이로 보이지 않게 한다.
FOLK = {
    "captain": ("knight_white", "a9a7ad", "eac3a6", None), "miller": ("knight_black", "8c6a3c", "f0ccb0", (30, .4, 1.0)), "sculptor": ("berserker", "e8d9b0", "f6d3bd", (206, .4, 1.5)),
    "angler": ("ranger", "4a5f6e", "e6b996", (196, .5, 1.2)), "herbalist": ("ranger", "a85a34", "f3cdb4", (74, .4, 1.1)), "hunter": ("rogue", "5a4632", "e6b996", (120, .24, 1.3)),
    "gardener": ("ranger", "c98a94", "f8dcca", (150, .34, 1.9)), "smith": ("ranger", "8f3a2c", "d49a74", (16, .5, 1.0)), "mari": ("ranger", "c79a4e", "eec2a0", (212, .36, 1.35)),
    "fishwife": ("ranger", "2f3a4c", "eec2a0", (222, .34, 1.1)), "florist": ("mage", "b8604a", "f8d8c4", (346, .42, 1.7)), "scholar": ("mage", "5b4334", "f3cdb4", (218, .42, 1.2)),
    "hermit": ("cleric", "d8d6d2", "e2bb9e", (220, .1, .42)), "ringer": ("warlock", "6a5a50", "e6b996", (14, .42, 1.7)), "innkeeper": ("warlock", "3a2620", "b97f5a", (32, .5, 2.2)),
    "child": ("rogue", "d9a24a", "f8dcca", (42, .5, 1.9)), "painter": ("rogue", "1f2026", "f3dccb", (220, .05, 2.6)), "censer": ("shade", "8f9a94", "d9ab8a", (158, .34, 1.2)),
    "ferryman": ("chainer", "4b4f58", "c98e68", (200, .42, 1.2)), "pilgrim": ("warlock", "7a6a5a", "a9714e", (36, .3, 3.0)), "priestess": ("cleric", "b9c6d6", "f3dccb", (208, .28, .9)),
    "tailor": ("cleric", "7a3f56", "f6d3bd", (338, .32, .86)),
}
for name, (dress, hair, skin, cloth) in FOLK.items():
    colors = dict(base[dress.split("_")[0]])
    colors["hair"], colors["skin"] = rgb(hair), rgb(skin)
    colors["hair2"] = tuple(min(1, c * 1.22 + .04) for c in rgb(hair))
    colors["blush"] = tuple(c * k for c, k in zip(rgb(skin), (.96, .8, .74)))
    if cloth:
        for cell in FABRIC:
            h, s, v = colorsys.rgb_to_hsv(*colors[cell])
            turn = 24 if cell in ("sub", "sub2", "lining") else 0
            colors[cell] = colorsys.hsv_to_rgb((cloth[0] + turn) % 360 / 360, cloth[1], min(.9, max(.16, v * cloth[2])))
    palette(colors, OUT + "npc_" + name + ".png")
# 먹으로 그린 분신: 색을 빼고 붉은 테만 남긴다.
for name in ("ink_knight", "ink_mage", "ink_rogue"):
    colors = {}
    for cell, c in base[{"ink_knight": "knight", "ink_mage": "mage", "ink_rogue": "rogue"}[name]].items():
        g = (.3 * c[0] + .59 * c[1] + .11 * c[2]) * .62 + .05
        colors[cell] = (.66, .16, .14) if cell in ("glow", "gem", "trim") else (g, g, g * 1.04)
    palette(colors, OUT + name + ".png")
mask = Image.new("L", (64, 128))
for i, cell in enumerate(CELLS):
    if cell in GLOW:
        for y in range(32):
            for x in range(8):
                mask.putpixel((i % 8 * 8 + x, i // 8 * 32 + y), 255)
mask.save(OUT + "glow_mask.png", optimize=True)

# --- 얼굴 ---
# 한 사람이 한 줄: [눈 | 눈썹 | 입]. 오른눈은 왼눈을 뒤집어 쓴다. 1칸 = 128 x 128.
# 홍채의 위/아래 빛깔, 눈꼬리(+ 처짐, - 치켜뜸), 눈 높이, 눈썹 기울기(+ 순함), 눈썹 굵기, 입 모양, 속눈썹
FACES = {
    "knight": ("27468a", "6a9ae0", -.06, .90, -.10, 1.15, "firm", 0),
    "mage": ("4a2f8e", "a98be8", .02, 1.02, .04, .8, "smile", 1),
    "rogue": ("6a1c2c", "d0504e", -.12, .84, -.12, 1.0, "smirk", 0),
    "ranger": ("1f6b50", "74d49a", -.03, 1.02, .0, .85, "smile", 1),
    "cleric": ("2f7a86", "9ce4dc", .07, 1.0, .12, .7, "soft", 1),
    "berserker": ("6a2418", "d8743a", -.13, .80, -.20, 1.5, "grit", 0),
    "abyssal": ("0f6a68", "6af0d8", .0, 1.02, .04, .8, "soft", 1),
    "shade": ("4420a8", "9a72ff", -.12, .84, -.12, 1.0, "firm", 0),
    "warlock": ("3c6410", "aee648", -.05, .88, -.03, 1.0, "smirk", 0),
    "chainer": ("80203a", "e0687e", -.12, .82, -.10, 1.2, "firm", 0),
}
CELL, UP = 128, 4


def hexa(text, a=255):
    return tuple(int(text[i:i + 2], 16) for i in (0, 2, 4)) + (a,)


def curve(points, n=24):
    """점들을 지나는 매끄러운 곡선."""
    out = []
    pts = [points[0]] + points + [points[-1]]
    for i in range(1, len(pts) - 2):
        for k in range(n):
            t = k / n
            p0, p1, p2, p3 = pts[i - 1:i + 3]
            out.append(tuple(.5 * (2 * p1[a] + (p2[a] - p0[a]) * t + (2 * p0[a] - 5 * p1[a] + 4 * p2[a] - p3[a]) * t * t + (3 * p1[a] - p0[a] - 3 * p2[a] + p3[a]) * t ** 3) for a in (0, 1)))
    return out + [points[-1]]


def eye(plan):
    dark, light, tilt, tall, _, _, _, lashes = plan
    s = CELL * UP
    pic = Image.new("RGBA", (s, s), (60, 36, 44, 0))
    d = ImageDraw.Draw(pic)
    P = lambda x, y: ((.5 + x) * s, (.5 + (y + tilt * x) * tall) * s)
    line = (48, 28, 36, 255)
    # 흰자: 안쪽(-x)이 코 쪽, 바깥쪽(+x)이 귀 쪽
    top = curve([P(-.34, .02), P(-.22, -.24), P(.04, -.33), P(.28, -.22), P(.38, .0)])
    low = curve([P(.38, .0), P(.32, .22), P(.06, .33), P(-.2, .27), P(-.34, .02)])
    d.polygon(top + low, fill=(250, 246, 244, 255))
    white = Image.new("L", (s, s), 0)
    ImageDraw.Draw(white).polygon(top + low, fill=255)
    # 홍채: 위가 짙고 아래가 밝다
    iris = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    di = ImageDraw.Draw(iris)
    a, b = hexa(dark), hexa(light)
    cx, cy, rx, ry = .03, .015, .215, .30
    for i in range(120):
        t = i / 119
        y = cy - ry + 2 * ry * t
        w = rx * math.sqrt(max(0, 1 - ((y - cy) / ry) ** 2))
        k = max(0, (t - .42) / .58) ** 1.5 * .85
        col = tuple(round(a[c] * .82 * (1 - k) + b[c] * k) for c in range(3)) + (255,)
        flat = lambda x, y: ((.5 + x) * s, (.5 + y * tall) * s)
        x0, y0 = flat(cx - w, y)
        x1, y1 = flat(cx + w, y + 2 * ry / 60)
        di.rectangle([x0, y0, x1, max(y0, y1)], fill=col)
    ex = lambda x, y, r, q: [P(x - r, 0)[0], (.5 + (y - q) * tall) * s, P(x + r, 0)[0], (.5 + (y + q) * tall) * s]
    di.ellipse(ex(cx, cy, rx, ry), outline=tuple(round(v * .5) for v in a[:3]) + (255,), width=round(s * .016))
    di.ellipse(ex(cx, cy + .0, .085, .13), fill=(28, 16, 30, 255))
    di.ellipse(ex(cx, cy + .20, .10, .055), fill=tuple(min(255, v + 60) for v in b[:3]) + (150,))
    # 눈꺼풀의 그늘
    shade = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    ds = ImageDraw.Draw(shade)
    ds.polygon(top + [(x, y + s * .085) for x, y in reversed(top)], fill=(50, 30, 70, 110))
    keep = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    both = Image.alpha_composite(iris, shade)
    keep.paste(both, (0, 0), Image.composite(both.getchannel("A"), Image.new("L", (s, s), 0), white))
    pic = Image.alpha_composite(pic, keep)
    d = ImageDraw.Draw(pic)
    d.ellipse(ex(cx - .085, cy - .135, .062, .078), fill=(255, 255, 255, 255))
    d.ellipse(ex(cx + .095, cy + .135, .032, .038), fill=(255, 255, 255, 235))
    # 윗눈꺼풀의 굵은 선: 눈꼬리로 갈수록 굵다
    n = len(top)
    edge = []
    for i, (x, y) in enumerate(top):
        t = i / (n - 1)
        edge.append((x + s * .01 * t, y - s * (.018 + .05 * math.sin(math.pi * min(1, t * .85 + .12))) * (1.15 if lashes else .95)))
    d.polygon(top + edge[::-1], fill=line)
    tip = P(.45, -.05 if lashes else .01)
    d.polygon([top[-1], P(.30, -.20), tip], fill=line)
    if lashes:
        d.polygon([P(.24, -.27), P(.36, -.17), P(.455, -.255)], fill=line)
        d.polygon([P(.33, -.16), P(.385, -.06), P(.485, -.13)], fill=line)
    # 아랫눈꺼풀은 바깥쪽에만 가늘게
    d.line(low[: len(low) // 2], fill=(120, 72, 78, 230), width=round(s * .014), joint="curve")
    # 쌍꺼풀
    d.line([(x, y - s * .105) for x, y in top[n // 4: -n // 8]], fill=(176, 112, 104, 150), width=round(s * .010), joint="curve")
    return pic.resize((CELL, CELL), Image.LANCZOS)


def brow(plan, hair):
    _, _, _, _, tilt, thick, _, _ = plan
    s = CELL * UP
    pic = Image.new("RGBA", (s, s), (60, 36, 44, 0))
    c = tuple(round(v * 255 * .62) for v in hair) + (255,)
    P = lambda x, y: ((.5 + x) * s, (.5 + y - tilt * -x * 1.0) * s)
    top = curve([P(-.36, .02), P(-.05, -.075), P(.38, .02)])
    low = curve([P(.38, .02), P(.0, -.012 + .035 * thick), P(-.34, .07 + .05 * thick)])
    ImageDraw.Draw(pic).polygon(top + low, fill=c)
    return pic.resize((CELL, CELL), Image.LANCZOS)


def mouth(kind):
    s = CELL * UP
    pic = Image.new("RGBA", (s, s), (150, 70, 66, 0))
    d = ImageDraw.Draw(pic)
    ink = (128, 58, 60, 255)
    P = lambda x, y: ((.5 + x) * s, (.5 + y) * s)
    w = round(s * .034)
    if kind == "smile":
        pts = curve([P(-.27, -.07), P(-.12, .05), P(.0, .08), P(.12, .05), P(.27, -.07)])
    elif kind == "soft":
        pts = curve([P(-.17, -.02), P(.0, .05), P(.17, -.02)])
    elif kind == "smirk":
        pts = curve([P(-.22, .05), P(-.02, .055), P(.14, .0), P(.27, -.10)])
    elif kind == "grit":
        d.polygon(curve([P(-.27, .06), P(-.05, -.07), P(.27, -.05), P(.2, .09), P(-.05, .10), P(-.27, .06)]), fill=(250, 246, 240, 255), outline=ink)
        pts = curve([P(-.29, .07), P(-.05, -.07), P(.29, -.07), P(.2, .09), P(-.05, .11), P(-.29, .07)])
    else:
        pts = curve([P(-.20, .03), P(.0, .0), P(.20, .03)])
    d.line(pts, fill=ink, width=w, joint="curve")
    if kind != "grit":
        d.line([P(-.05, .20), P(.05, .20)], fill=(206, 140, 124, 150), width=round(s * .025))
    return pic.resize((CELL, CELL), Image.LANCZOS)


# 열 사람을 다섯 줄 두 칸으로. 한 사람이 가로 세 칸(눈, 눈썹, 입)을 쓴다.
sheet = Image.new("RGBA", (CELL * 8, CELL * 5), (90, 50, 56, 0))
for i, (name, plan) in enumerate(FACES.items()):
    x, y = i % 2 * 4 * CELL, i // 2 * CELL
    for k, part in enumerate([eye(plan), brow(plan, base[name]["hair2" if name in ("cleric", "mage", "ranger", "chainer") else "hair"]), mouth(plan[6])]):
        sheet.paste(part, (x + k * CELL, y))
    # 볼의 붉은 기
    glow = Image.new("RGBA", (CELL, CELL), (240, 130, 120, 0))
    spot = Image.new("L", (CELL, CELL), 0)
    ImageDraw.Draw(spot).ellipse([CELL * .2, CELL * .32, CELL * .8, CELL * .68], fill=90 if plan[7] else 40)
    glow.putalpha(spot.filter(ImageFilter.GaussianBlur(CELL * .09)))
    sheet.paste(glow, (x + 3 * CELL, y))
sheet.save(OUT + "faces.png", optimize=True)
print(len(PLANS) + len(DYES) + 3, "palettes", sheet.size)
