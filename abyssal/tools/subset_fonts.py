"""한글 글꼴에서 완성형 2,350자와 게임 안의 모든 글자만 남긴다.
쓰임: python3 tools/subset_fonts.py  (fonttools 필요)
OFL 글꼴을 고친 것이므로 글꼴 이름도 바꾼다."""
import glob, os
from fontTools import subset
from fontTools.ttLib import TTFont

os.chdir(os.path.join(os.path.dirname(__file__), ".."))
keep = set(range(0x20, 0x17F)) | set(range(0x2010, 0x2040)) | {0x2190, 0x2191, 0x2192, 0x2193, 0x25CF, 0x25CB, 0x25A0, 0x25A1, 0x25C6, 0x25C7, 0x2605, 0x2606, 0x00D7, 0x221E, 0x2713}
for lead in range(0xB0, 0xC9):
    for trail in range(0xA1, 0xFF):
        try:
            keep.add(ord(bytes([lead, trail]).decode("euc-kr")))
        except UnicodeDecodeError:
            pass
keep |= set(range(0x3131, 0x3190))
for pattern in ["scripts/**/*.gd", "resources/**/*.tres", "scenes/**/*.tscn", "scenes/**/*.gd", "project.godot"]:
    for path in glob.glob(pattern, recursive=True):
        keep |= {ord(c) for c in open(path, encoding="utf-8").read()}
for source, name in [("NotoSansKR_500Medium", "Abyssal Sans KR"), ("NanumMyeongjo_800ExtraBold", "Abyssal Serif KR")]:
    font = TTFont(f"tools/source/fonts/{source}.ttf")
    options = subset.Options(layout_features=["kern", "liga", "mark", "ccmp"], hinting=False, name_IDs=["*"], notdef_outline=True)
    tool = subset.Subsetter(options)
    tool.populate(unicodes=keep)
    tool.subset(font)
    for record in font["name"].names:
        if record.nameID in (1, 3, 4, 6, 16):
            record.string = name if record.nameID != 6 else name.replace(" ", "")
    font.save(f"assets/fonts/{source}.ttf")
    print(source, len(font.getBestCmap()), os.path.getsize(f"assets/fonts/{source}.ttf") // 1024, "KB")
