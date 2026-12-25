"""길에 까는 잔돌 무늬(이어 붙는 512px). R=돌의 두께, G=돌마다의 밝기."""
import numpy as np
from PIL import Image
S, N = 512, 13
rng = np.random.default_rng(7)
gx, gy = np.meshgrid(np.arange(N), np.arange(N))
pts = np.stack([(gx + rng.uniform(.14, .86, (N, N))) / N, (gy + rng.uniform(.14, .86, (N, N))) / N], -1).reshape(-1, 2)
tone = rng.uniform(0, 1, len(pts))
y, x = np.mgrid[0:S, 0:S] / S
first = np.full((S, S), 9.); second = first.copy(); who = np.zeros((S, S), int)
for i, p in enumerate(pts):
    dx = np.abs(x - p[0]); dy = np.abs(y - p[1])
    d = np.hypot(np.minimum(dx, 1 - dx), np.minimum(dy, 1 - dy))
    near = d < first
    second = np.where(near, first, np.minimum(second, d)); who = np.where(near, i, who); first = np.where(near, d, first)
edge = np.clip((second - first) * N / .5, 0, 1)
# 몇몇은 흙에 묻혀 있다.
edge *= np.where(tone[who] < .16, .25, 1)
Image.fromarray((np.dstack([edge, tone[who], edge * 0]) * 255).astype('uint8')).save('assets/world/cobble.png', optimize=True)
