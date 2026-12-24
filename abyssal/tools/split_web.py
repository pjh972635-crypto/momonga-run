"""웹 빌드의 큰 파일을 조각으로 나눈다. 받다가 끊겨도 그 조각만 다시 받으면 된다.
실행: 웹으로 내보낸 뒤 python3 tools/split_web.py ../abyssal-web"""
import hashlib
import json
import pathlib
import sys

SIZE = 2 * 1024 * 1024
MARK = "/*PARTS*/{}"

root = pathlib.Path(sys.argv[1])
page = root / "index.html"
html = page.read_text(encoding="utf-8")
assert MARK in html, "조각 목록을 적을 자리가 없다"
folder = root / "parts"
folder.mkdir(exist_ok=True)
for old in folder.glob("*.wasm"):
    old.unlink()
listing = {}
for name in ("index.wasm", "index.pck"):
    data = (root / name).read_bytes()
    listing[name] = []
    for start in range(0, len(data), SIZE):
        chunk = data[start:start + SIZE]
        # 이름이 내용으로 정해지므로 새 버전과 옛 버전의 조각이 섞이지 않는다.
        # 확장자가 wasm이면 GitHub Pages가 압축해서 보낸다.
        part = "parts/%s.wasm" % hashlib.sha256(chunk).hexdigest()[:16]
        (root / part).write_bytes(chunk)
        listing[name].append([part, len(chunk)])
    (root / name).unlink()
page.write_text(html.replace(MARK, json.dumps(listing, separators=(",", ":"))), encoding="utf-8")
print({name: len(parts) for name, parts in listing.items()})
