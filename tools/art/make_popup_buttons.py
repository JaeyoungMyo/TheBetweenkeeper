#!/usr/bin/env python3
"""팝업 버튼 파생 (UI-POPUP-01-STEP03-R03). 메인 메뉴 버튼 4장은 읽기만 한다.

buttons_menu: 원본은 밝기가 다른 세 조각이 이어져 있어 경계에 색 띠가 보인다. 조각별 색 차이만 맞춘다.
buttons_danger: 그 결과에서 모양 · 테두리 · 양끝 보석은 두고 안쪽 바탕색만 와인색으로 바꾼다.
"""
import colorsys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "assets/art/ui/main_menu/buttons"
OUT = ROOT / "assets/art/ui/popup/buttons_danger"
OUT_MENU = ROOT / "assets/art/ui/popup/buttons_menu"
# 원본의 조각 경계 (원본 px)
SEAMS = {"normal": (174, 353), "focus": (168, 333), "pressed": (174, 353), "disabled": (162, 344)}
FEATHER = 12
BLEND = 70  # 경계 차이를 양쪽으로 이 폭에 걸쳐 나눠 없앤다
# 양피지 상태의 바탕색 (밝기 결은 원본에서 가져온다). focus 는 원본이 진홍 보라라 색상만 와인 쪽으로 돌린다
BASE = {"normal": (126, 36, 58), "pressed": (94, 24, 44), "disabled": (138, 100, 106)}


def inner_mask(im):
    solid = im.getchannel("A").point(lambda a: 255 if a > 200 else 0)
    pad = Image.new("L", (im.width + 20, im.height + 20), 0)
    pad.paste(solid, (10, 10))
    mask = pad.filter(ImageFilter.MinFilter(13)).crop((10, 10, 10 + im.width, 10 + im.height))
    draw = ImageDraw.Draw(mask)
    cy = im.height // 2
    for cx in (36, im.width - 36):  # 양끝 보석은 그대로
        draw.polygon([(cx - 15, cy), (cx, cy - 15), (cx + 15, cy), (cx, cy + 15)], fill=0)
    return mask.filter(ImageFilter.GaussianBlur(0.6))


def level(im, seams):
    """경계 양옆의 행별 색 차이를 재서 양쪽에 반씩 나눠 주고, 멀어질수록 0 으로 줄인다."""
    out = im.copy()
    src, dst = im.load(), out.load()
    for seam in seams:
        diff = []
        for y in range(im.height):
            side = [[sum(src[x, y][c] for x in xs) / 8 for c in range(3)] for xs in (range(seam - 9, seam - 1), range(seam + 1, seam + 9))]
            diff.append([side[1][c] - side[0][c] for c in range(3)])
        # 세로로 고르게 (결의 잡티가 줄무늬가 되지 않게)
        smooth = [[sum(d[c] for d in diff[max(0, y - 4):y + 5]) / len(diff[max(0, y - 4):y + 5]) for c in range(3)] for y in range(im.height)]
        for x in range(seam - BLEND, seam + BLEND):
            left = x < seam
            t = 1 - (abs(x - seam + 0.5) / BLEND)
            w = 0.5 * t * t * (3 - 2 * t) * (1 if left else -1)
            for y in range(im.height):
                r, g, b, a = dst[x, y]
                if a:
                    dst[x, y] = tuple(max(0, min(255, round(v + smooth[y][c] * w))) for c, v in enumerate((r, g, b))) + (a,)
        # 남는 경계선: 좁은 폭만 가로로 섞는다 (가로 테두리 선은 그대로)
        before = out.copy().load()
        for x in range(seam - FEATHER, seam + FEATHER):
            w = 1 - abs(x - seam + 0.5) / FEATHER
            for y in range(im.height):
                if not dst[x, y][3]:
                    continue
                avg = [sum(before[i, y][c] for i in range(x - 8, x + 9)) / 17 for c in range(3)]
                r, g, b, a = dst[x, y]
                dst[x, y] = tuple(round(v + (avg[c] - v) * w) for c, v in enumerate((r, g, b))) + (a,)
    return out


def lum(p):
    return 0.299 * p[0] + 0.587 * p[1] + 0.114 * p[2]


def tint(im, base):
    mask = inner_mask(im)
    px = [p for p, m in zip(im.getdata(), mask.getdata()) if m > 250]
    mean = sum(lum(p) for p in px) / len(px)
    out = im.copy()
    out.putdata([tuple(min(255, round(c * (1 + (lum(p) / mean - 1) * 0.9))) for c in base) + (p[3],) for p in im.getdata()])
    return Image.composite(out, im, mask)


def shift_focus(im):
    def one(p):
        h, s, v = colorsys.rgb_to_hsv(p[0] / 255, p[1] / 255, p[2] / 255)
        if 0.72 <= h <= 0.95 and s > 0.4:  # 진홍 보라 바탕만 (흰 테 · 금장식 제외)
            r, g, b = colorsys.hsv_to_rgb(0.958, min(1.0, s * 1.02), min(1.0, v * 1.04))
            return (round(r * 255), round(g * 255), round(b * 255), p[3])
        return p
    out = im.copy()
    out.putdata([one(p) for p in im.getdata()])
    return out


OUT.mkdir(parents=True, exist_ok=True)
OUT_MENU.mkdir(parents=True, exist_ok=True)
for name in ("normal", "focus", "pressed", "disabled"):
    im = level(Image.open(SRC / f"{name}.png").convert("RGBA"), SEAMS[name])
    im.save(OUT_MENU / f"{name}.png")
    out = shift_focus(im) if name == "focus" else tint(im, BASE[name])
    out.save(OUT / f"{name}.png")
    print(name, out.size)
