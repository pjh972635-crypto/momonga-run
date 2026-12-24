"""먹빛 여백의 사람들이 입는 옷. 원래 색표에서 색을 빼고 먹, 한지, 낙관의 붉은색만 남긴다.
쓰는 법: python3 tools/ink_outfits.py <원본 텍스처 폴더>  (tex_Rogue_1.png처럼 모델 이름이 든 PNG)"""
import sys
import numpy as np
from PIL import Image

for model in ("Rogue", "Mage", "Knight"):
    rgb = np.asarray(Image.open(f"{sys.argv[1]}/tex_{model}_1.png").convert("RGB").resize((256, 256), Image.NEAREST), float) / 255
    top, low = rgb.max(2), rgb.min(2)
    sat = (top - low) / np.maximum(top, 1e-4)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    hue = np.where(top == r, ((g - b) / np.maximum(top - low, 1e-4)) % 6, np.where(top == g, (b - r) / np.maximum(top - low, 1e-4) + 2, (r - g) / np.maximum(top - low, 1e-4) + 4)) * 60
    grey = rgb @ np.array([.3, .59, .11])
    ink = np.stack([grey * .78 + .03, grey * .77 + .03, grey * .78 + .045], 2)
    skin = (hue > 8) & (hue < 38) & (sat > .18) & (sat < .62) & (top > .72)
    paper = np.stack([.82 * (.55 + .5 * top), .76 * (.55 + .5 * top), .67 * (.55 + .5 * top)], 2)
    gold = (hue > 36) & (hue < 60) & (sat > .5) & (top > .6)
    seal = np.stack([.62 * top + .06, .13 * top + .03, .1 * top + .03], 2)
    out = np.where(skin[..., None], paper, np.where(gold[..., None], seal, ink))
    Image.fromarray((out.clip(0, 1) * 255).astype("uint8")).save(f"assets/characters/outfits/ink_{model.lower()}.png", optimize=True)
    print(model, skin.mean(), gold.mean())
