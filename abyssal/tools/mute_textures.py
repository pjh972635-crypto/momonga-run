"""직업과 염색 색상표의 채도를 한 단계 누른다. 이미 누른 그림에 거듭 쓰지 않도록 3.0.1의 원본에서 다시 만든다."""
import warnings; warnings.simplefilter("ignore")
import colorsys, glob, io, subprocess
from PIL import Image

SOURCE = "0607ba0"
for path in sorted(glob.glob("assets/characters/*_texture.png") + glob.glob("assets/characters/outfits/*.png")):
    if "Skeleton" in path:
        continue
    raw = subprocess.run(["git", "show", f"{SOURCE}:./{path}"], capture_output=True, check=True).stdout
    picture = Image.open(io.BytesIO(raw)).convert("RGBA")
    seen = {}

    def mute(p):
        if p not in seen:
            h, s, v = colorsys.rgb_to_hsv(*(c / 255 for c in p[:3]))
            # 살색처럼 옅은 색은 거의 그대로 두고 짙은 원색일수록 많이 누른다.
            s *= 1.0 - 0.3 * s
            v *= 1.0 - 0.1 * max(0.0, v - 0.75) / 0.25
            seen[p] = tuple(round(c * 255) for c in colorsys.hsv_to_rgb(h, s, v)) + (p[3],)
        return seen[p]

    picture.putdata([mute(p) for p in picture.getdata()])  # 256x256
    picture.save(path, optimize=True)
