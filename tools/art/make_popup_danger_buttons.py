#!/usr/bin/env python3
"""팝업 위험 버튼 파생 (UI-POPUP-01-STEP03-R03). 메인 메뉴 버튼 4장은 읽기만 한다.

모양 · 테두리 · 양끝 보석은 원본 화소 그대로 두고 안쪽 바탕색만 와인색으로 바꾼다.
"""
import colorsys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "assets/art/ui/main_menu/buttons"
OUT = ROOT / "assets/art/ui/popup/buttons_danger"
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
for name in ("normal", "focus", "pressed", "disabled"):
    im = Image.open(SRC / f"{name}.png").convert("RGBA")
    out = shift_focus(im) if name == "focus" else tint(im, BASE[name])
    out.save(OUT / f"{name}.png")
    print((OUT / f"{name}.png").relative_to(ROOT), out.size)
