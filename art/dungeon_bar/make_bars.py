# 던전 진행 바 배경 10장 생성기 (절차적 그림). 실행: python3 art/dungeon_bar/make_bars.py art/dungeon_bar/bg_dungeon_{:02d}.png
# 던전 진행 바 배경 10장 (1360x128, 투명 배경). 절차적으로 그린다.
import math, random, sys
from PIL import Image, ImageDraw, ImageFilter, ImageOps

W, H = 1360, 128
OUT = sys.argv[1]
PLATE_X0, PLATE_X1 = 250, 1110

# no, 장식폭, 장식높이 비율, 판색, 테두리색, 강조색, 테마
DUNGEONS = [
    (1, 180, 0.60, (58, 42, 28), (150, 110, 60), (139, 195, 74), "village"),
    (2, 190, 0.60, (52, 60, 30), (200, 180, 80), (255, 213, 79), "meadow"),
    (3, 210, 0.75, (24, 42, 24), (90, 150, 60), (124, 179, 66), "forest"),
    (4, 220, 0.75, (48, 40, 36), (170, 120, 60), (255, 179, 0), "mine"),
    (5, 240, 0.80, (40, 52, 66), (120, 150, 180), (79, 195, 247), "ruin"),
    (6, 250, 0.90, (30, 60, 100), (160, 220, 255), (129, 212, 250), "ice"),
    (7, 260, 0.90, (90, 50, 36), (200, 120, 80), (255, 138, 101), "wasteland"),
    (8, 280, 0.95, (22, 18, 18), (255, 112, 67), (255, 112, 67), "volcano"),
    (9, 300, 1.00, (14, 10, 22), (120, 90, 170), (179, 136, 255), "demon_gate"),
    (10, 320, 1.00, (34, 18, 60), (255, 215, 120), (209, 163, 255), "demon_tower"),
]


def rgba(c, a=255):
    return (c[0], c[1], c[2], a)


def ornament(w, h, theme, accent, seed):
    """왼쪽 장식 한 쪽 (w x H). 오른쪽은 좌우 뒤집어 쓴다."""
    rnd = random.Random(seed)
    lay = Image.new("RGBA", (w, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    base = int(H * h)
    top = H - base
    if theme == "village":
        for x in range(12, w - 40, 26):  # 울타리 기둥
            d.rectangle([x, top + 12, x + 10, H - 10], fill=(120, 82, 44, 255), outline=(40, 24, 10, 255), width=2)
        d.rectangle([20, top + 22, w - 60, top + 34], fill=(150, 100, 56, 255), outline=(40, 24, 10, 255), width=2)
        d.rounded_rectangle([w - 90, top + 4, w - 20, top + 50], 6, fill=(190, 150, 90, 255), outline=(40, 24, 10, 255), width=3)
    elif theme == "meadow":
        for i in range(int(w / 9)):
            x = 8 + i * 9
            hgt = rnd.randint(int(base * 0.4), int(base * 0.9))
            d.polygon([(x, H - 8), (x + 5, H - 8 - hgt), (x + 10, H - 8)], fill=(90, 160, 60, 255))
        for _ in range(7):
            x, y = rnd.randint(20, w - 30), rnd.randint(top + 10, H - 30)
            d.ellipse([x, y, x + 12, y + 12], fill=(255, 235, 90, 255), outline=(60, 60, 20, 255))
        d.polygon([(w - 60, H), (w - 40, H - 40), (w - 10, H - 46), (w, H)], fill=(160, 150, 130, 255))
    elif theme == "forest":
        d.rectangle([w - 80, top + 40, w - 60, H], fill=(96, 62, 34, 255))
        for cx, cy, r in [(60, top + 30, 38), (34, top + 50, 26), (90, top + 52, 26), (60, top + 62, 28)]:
            d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(56, 128, 54, 255), outline=(20, 50, 20, 255), width=2)
        for x in range(120, w - 20, 40):  # 덩굴
            for y in range(0, 26, 2):
                d.point((x + int(4 * math.sin(y / 3.0)), y), fill=(70, 150, 60, 255))
        d.ellipse([w - 60, H - 36, w - 30, H - 6], fill=(214, 48, 48, 255), outline=(60, 10, 10, 255), width=2)
        d.rectangle([w - 52, H - 14, w - 38, H - 4], fill=(240, 240, 230, 255))
    elif theme == "mine":
        for x in range(10, w - 30, 70):  # 갱도 지지대
            d.rectangle([x, top + 4, x + 12, H - 6], fill=(120, 82, 44, 255), outline=(40, 24, 10, 255), width=2)
        d.rectangle([0, top + 6, w - 10, top + 16], fill=(120, 82, 44, 255), outline=(40, 24, 10, 255), width=2)
        for _ in range(9):
            x, y = rnd.randint(20, w - 30), rnd.randint(top + 20, H - 14)
            d.polygon([(x, y), (x + 8, y - 8), (x + 16, y), (x + 8, y + 6)], fill=(255, 200, 40, 255), outline=(120, 80, 0, 255))
    elif theme == "ruin":
        for x in [30, 110, 190]:
            d.rectangle([x, top + 8, x + 26, H - 6], fill=(150, 160, 170, 255), outline=(60, 66, 74, 255), width=2)
            d.rectangle([x - 6, top + 4, x + 32, top + 14], fill=(176, 186, 196, 255), outline=(60, 66, 74, 255), width=2)
        d.rectangle([w - 110, top + 30, w - 20, H], fill=(130, 140, 150, 255), outline=(60, 66, 74, 255), width=2)
        glow = Image.new("RGBA", (w, H), (0, 0, 0, 0))
        ImageDraw.Draw(glow).ellipse([w - 150, top + 6, w - 40, H - 4], fill=(90, 200, 255, 160))
        lay = Image.alpha_composite(lay, glow.filter(ImageFilter.GaussianBlur(8)))
    elif theme == "ice":
        for _ in range(9):
            x = rnd.randint(10, w - 40)
            hh = rnd.randint(int(base * 0.5), base)
            pts = [(x, H - 4), (x + 12, H - 4 - hh), (x + 26, H - 4)]
            d.polygon(pts, fill=(170, 230, 255, 255), outline=(40, 110, 180, 255))
        d.rectangle([0, 0, w, 6], fill=(240, 250, 255, 150))
    elif theme == "wasteland":
        for x, hh in [(20, 80), (90, 120), (170, 60)]:
            d.polygon([(x, H), (x + 22, H - hh), (x + 44, H - hh + 14), (x + 60, H)], fill=(186, 84, 52, 255), outline=(70, 30, 20, 255))
        for i in range(4):
            y = top + 20 + i * 16
            d.line([(w - 140 + i * 10, y), (w - 20, y - 6)], fill=(230, 200, 150, 255), width=3)
        for _ in range(5):
            x, y = rnd.randint(w - 120, w - 30), rnd.randint(top + 10, H - 20)
            d.line([(x, y), (x + 20, y + 4)], fill=(200, 150, 110, 255), width=2)
    elif theme == "volcano":
        d.polygon([(10, H), (w * 0.45, top + 10), (w - 10, H)], fill=(60, 36, 34, 255), outline=(20, 10, 10, 255))
        d.polygon([(w * 0.45 - 16, top + 22), (w * 0.45, top + 10), (w * 0.45 + 16, top + 22)], fill=(255, 120, 40, 255))
        for i in range(5):
            x = w * 0.3 + i * 12
            d.line([(x, top + 26), (x + rnd.randint(-8, 8), H - 6)], fill=(255, 130, 30, 255), width=4)
        for _ in range(6):
            x, y = rnd.randint(w - 110, w - 20), rnd.randint(top + 20, H - 30)
            d.polygon([(x, y), (x + 14, y - 22), (x + 28, y)], fill=(255, 140, 60, 255), outline=(120, 40, 20, 255))
    elif theme == "demon_gate":
        d.rectangle([24, top + 10, w - 70, H - 4], fill=(40, 40, 48, 255), outline=(100, 100, 115, 255), width=3)
        for x in range(40, w - 80, 18):
            d.line([(x, top + 14), (x, H - 8)], fill=(90, 90, 105, 255), width=3)
        for x in range(30, w - 60, 40):
            d.polygon([(x, top + 2), (x + 10, top - 12 + 6), (x + 20, top + 2)], fill=(190, 30, 60, 255))
        haze = Image.new("RGBA", (w, H), (0, 0, 0, 0))
        ImageDraw.Draw(haze).ellipse([-20, 20, w + 10, H + 20], fill=(120, 50, 170, 130))
        lay = Image.alpha_composite(haze.filter(ImageFilter.GaussianBlur(10)), lay)
    elif theme == "demon_tower":
        d.rectangle([30, top + 30, w - 110, H - 4], fill=(70, 40, 110, 255), outline=(255, 215, 120, 255), width=3)
        d.polygon([(40, top + 30), (w * 0.2, top - 6), (w - 120, top + 30)], fill=(90, 50, 140, 255), outline=(255, 215, 120, 255))
        for x in range(50, w - 130, 24):
            d.rectangle([x, top + 46, x + 8, top + 62], fill=(255, 215, 120, 255))
        orb = Image.new("RGBA", (w, H), (0, 0, 0, 0))
        ImageDraw.Draw(orb).ellipse([w - 110, top + 4, w - 30, top + 84], fill=(190, 120, 255, 200))
        lay = Image.alpha_composite(lay, orb.filter(ImageFilter.GaussianBlur(6)))
        d.ellipse([w - 100, top + 14, w - 40, top + 74], fill=(230, 190, 255, 255), outline=(255, 215, 120, 255), width=3)
        for _ in range(7):
            x, y = rnd.randint(10, w - 40), rnd.randint(top + 4, H - 20)
            d.polygon([(x, y), (x + 6, y + 10), (x, y + 20), (x - 6, y + 10)], fill=(200, 150, 255, 255))
    return lay


def make(no, ow, hs, plate, border, accent, theme):
    # 중앙 판
    left = ornament(ow, hs, theme, accent, seed=no)
    right = ImageOps.mirror(left)
    canvas = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    canvas.alpha_composite(left, (0, 0))
    canvas.alpha_composite(right, (W - ow, 0))
    # 판 (가운데)은 장식 밑에 깔아 자리를 지킨다
    # 장식이 판 글자 자리 (250~1110) 를 넘지 않게 가운데 판을 다시 얹는다
    mid = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    md = ImageDraw.Draw(mid)
    md.rounded_rectangle([PLATE_X0, 8, PLATE_X1, H - 8], 12, fill=rgba(plate, 220), outline=rgba(border), width=3)
    md.rectangle([PLATE_X0 + 6, H - 34, PLATE_X1 - 6, H - 14], fill=rgba(tuple(int(c * 0.6) for c in plate), 235))
    md.line([(PLATE_X0 + 12, 9), (PLATE_X1 - 12, 9)], fill=rgba(accent, 200), width=2)
    final = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    final.alpha_composite(canvas)
    final.alpha_composite(mid)
    final.save(OUT.format(no))


for row in DUNGEONS:
    make(*row)
print("done", len(DUNGEONS))
