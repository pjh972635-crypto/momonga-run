"""직업별 옷 색 텍스처를 만든다. 원본 팔레트를 옷감/금속/가죽/피부로 나눠 옷감과 금속만 바꾼다.
실행: python3 tools/make_outfits.py (numpy, pillow 필요)"""
import numpy as np
from PIL import Image

SRC = "assets/characters/"
OUT = SRC + "outfits/"
BASE = {"knight": "Knight_knight_texture", "mage": "Mage_mage_texture", "rogue": "Assassin_texture",
        "ranger": "Rogue_rogue_texture", "cleric": "Cleric_texture", "berserker": "Barbarian_barbarian_texture",
        "abyssal": "Mage_mage_texture", "shade": "Knight_knight_texture",
        "warlock": "Mage_mage_texture", "chainer": "Rogue_rogue_texture"}
# 이름: (옷감 색상, 채도, 밝기), 금속에 곱할 색, 가죽에 곱할 색
SETS = {
    "knight_black": ((45, .62, .85), (.42, .42, .5), (.45, .4, .42)),
    "knight_white": ((214, .55, 1.0), (1.25, 1.2, 1.05), (1.15, 1.0, .8)),
    "knight_void": ((276, .8, .8), (.5, .42, .75), (.5, .4, .65)),
    "mage_ember": ((12, .85, .95), (1.1, .85, .6), (.8, .65, .6)),
    "mage_star": ((222, .75, 1.05), (.9, 1.0, 1.3), (.6, .65, .9)),
    "mage_abyss": ((172, .8, .85), (.6, .95, .95), (.45, .6, .62)),
    "rogue_blood": ((354, .8, .85), (.62, .5, .52), (.5, .36, .38)),
    "rogue_frost": ((200, .45, 1.55), (1.05, 1.2, 1.35), (.7, .8, .95)),
    "rogue_gold": ((42, .7, 1.1), (1.1, .95, .65), (.55, .46, .4)),
    "ranger_autumn": ((24, .8, 1.05), (1.0, .85, .7), (.9, .75, .65)),
    "ranger_night": ((232, .5, .75), (.55, .6, .8), (.5, .48, .58)),
    "ranger_reef": ((178, .75, 1.05), (.7, 1.05, 1.0), (.65, .75, .72)),
    "cleric_dawn": ((344, .42, 1.0), (1.2, 1.05, .8), (1.0, .85, .75)),
    "cleric_judge": ((230, .35, .5), (.6, .62, .75), (.45, .42, .5)),
    "cleric_glacier": ((205, .4, 1.05), (.95, 1.15, 1.35), (.7, .82, .95)),
    "berserker_ash": ((0, .1, .7), (.55, .55, .58), (.5, .48, .48)),
    "berserker_storm": ((210, .75, 1.0), (.8, .95, 1.25), (.65, .65, .8)),
    "berserker_inferno": ((8, .95, 1.1), (.6, .48, .45), (.6, .4, .36)),
    "abyssal": ((190, .72, .72), (.7, 1.15, 1.05), (.55, .72, .75)),
    "abyssal_coral": ((8, .62, .95), (1.2, .95, .85), (.75, .6, .6)),
    "abyssal_pearl": ((176, .22, 1.35), (1.15, 1.2, 1.2), (.85, .9, .95)),
    "abyssal_ink": ((258, .7, .5), (.75, .6, 1.1), (.4, .38, .52)),
    "shade": ((268, .6, .42), (.5, .45, .68), (.42, .36, .46)),
    "shade_crimson": ((350, .9, .6), (.55, .42, .45), (.5, .32, .34)),
    "shade_silver": ((222, .22, .85), (1.15, 1.18, 1.3), (.6, .6, .7)),
    "shade_jade": ((158, .75, .55), (.55, .75, .66), (.42, .5, .44)),
    "warlock": ((348, .78, .5), (1.05, 1.0, .82), (.55, .42, .4)),
    "warlock_plague": ((92, .7, .55), (1.0, 1.05, .8), (.5, .5, .38)),
    "warlock_bone": ((38, .28, 1.05), (.75, .7, .62), (.8, .72, .62)),
    "warlock_night": ((236, .65, .42), (1.05, 1.05, 1.2), (.4, .4, .55)),
    "chainer": ((24, .62, .6), (.8, .74, .72), (.72, .56, .48)),
    "chainer_rust": ((10, .85, .72), (.95, .66, .52), (.62, .42, .36)),
    "chainer_deep": ((196, .7, .72), (.8, .98, 1.0), (.5, .6, .62)),
    "chainer_warden": ((226, .4, .42), (1.12, 1.0, .7), (.42, .4, .5)),
}


def to_hsv(rgb):
    hi, lo = rgb.max(-1), rgb.min(-1)
    span = np.maximum(hi - lo, 1e-6)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    hue = np.where(hi == r, (g - b) / span % 6, np.where(hi == g, (b - r) / span + 2, (r - g) / span + 4)) * 60
    return hue, np.where(hi > 0, (hi - lo) / np.maximum(hi, 1e-6), 0), hi


def from_hsv(hue, sat, val):
    k = lambda n: (n + hue / 60) % 6
    return np.stack([val - val * sat * np.clip(np.minimum(k(n), 4 - k(n)), 0, 1) for n in (5, 3, 1)], -1)


def ivory(rgb):
    """성직자의 흰옷은 밝은 지역에서 형태가 날아가므로 아주 밝은 곳만 상아색으로 누른다."""
    mix = np.clip((rgb.min(-1) * 255 - 150) / 80, 0, 1)[..., None]
    return rgb * (1 - mix) + rgb * np.array([.83, .81, .77]) * mix


for name, (cloth, metal, leather) in SETS.items():
    owner = name.split("_")[0]
    rgb = np.asarray(Image.open(SRC + BASE[owner] + ".png").convert("RGB")).astype(float) / 255
    hue, sat, val = to_hsv(rgb)
    warm = (hue > 8) & (hue < 42)
    # 살색과 머리카락은 밝고 따뜻한 색이라 그대로 둔다.
    skin = warm & (val > .78) & (sat < .62)
    hide = warm & ~skin & (sat > .16) & (sat < .78)
    steel = (sat <= .2) & ~skin
    dyed = ~(skin | hide | steel)
    if owner == "cleric":
        # 성직자의 옷은 무채색에 가까운 크림색이다.
        dyed |= (hue > 30) & (hue < 62) & (sat < .3) & (sat > .02) & (val > .5) & ~skin
        steel &= ~dyed
    out = rgb.copy()
    fabric = from_hsv(np.full_like(hue, cloth[0]), np.clip(np.maximum(sat, .55) * cloth[1], 0, 1), np.clip(val * cloth[2], 0, 1))
    out[dyed] = fabric[dyed]
    out[steel] = (rgb * metal)[steel]
    out[hide] = (rgb * leather)[hide]
    if owner == "cleric":
        out = ivory(out)
    picture = Image.fromarray((np.clip(out, 0, 1) * 255).astype("uint8"))
    # 밑줄이 없는 이름은 그 직업의 기본 옷이다.
    where = OUT + name if "_" in name else SRC + name.capitalize() + "_texture"
    picture.resize((256, 256), Image.BOX).save(where + ".png", optimize=True)
print(len(SETS), "outfits")
