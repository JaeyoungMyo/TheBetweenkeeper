# 조사용 목업 생성 (제품 아님). 실제 캡처 위에 현행 · 후보 배치를 겹쳐 그린다. 좌표는 디자인 1280x720 기준, 이미지는 x1.2
from PIL import Image, ImageDraw, ImageFont
import os
S = 1.2
SHOTS = "shots"
OUT = "mock"
SLOT_W, SLOT_H, GAP = 44, 56, 4
ORDER = ["dash", "find_same", "auto_pick", "auto_sort", "time_stop"]
KEYS = {"dash": "Shift", "find_same": "1", "auto_pick": "2", "auto_sort": "3", "time_stop": "4"}
# 현행 칸 위치 (C_all 기준 가로 한 줄, 우측 정렬). 캡처에서 아이콘을 잘라 쓴다
def row_right(ids, y, right=1268):
    x = right - len(ids) * SLOT_W - max(0, len(ids) - 1) * GAP
    out = []
    for i in ids:
        out.append((i, x, y))
        x += SLOT_W + GAP
    return out

def layout_current(learned):
    ids = [i for i in ORDER if i in learned]
    return row_right(ids, 654)

def layout_B(learned):
    # 3+2: 아래 줄 (우측 정렬 2칸) 먼저, 나머지는 위 줄 (우측 정렬 3칸)
    ids = [i for i in ORDER if i in learned]
    bottom = ids[:2]; top = ids[2:5]
    out = row_right(top, 594) if top else []
    out += row_right(bottom, 654)
    return out

def layout_C(learned):
    # 대시 분리 (맨 오른쪽 1칸), 마법 4종 그룹 (대시 왼쪽, 16px 띄움, 그룹 우측 끝 1208)
    out = []
    if "dash" in learned:
        out.append(("dash", 1224, 594))  # 대시만 한 줄 위 (2줄 구조)
    magic = [i for i in ORDER if i != "dash" and i in learned]
    if magic:
        group_right = 1208
        out += row_right(magic, 654, right=group_right)
    return out

def crop_icon_sources(shot):
    im = Image.open(os.path.join(SHOTS, shot)).convert("RGB")
    src = {}
    # C_all 현행 위치에서 각 칸을 잘라 둔다 (아이콘 · 단축키 포함)
    base = {"dash": 1032, "find_same": 1080, "auto_pick": 1128, "auto_sort": 1176, "time_stop": 1224}
    for k, x in base.items():
        box = (round(x * S), round(654 * S), round((x + SLOT_W) * S), round((654 + SLOT_H) * S))
        src[k] = im.crop(box)
    return src

def panel(shot, learned, layout_fn, title, src, mask_old=True):
    base = Image.open(os.path.join(SHOTS, shot)).convert("RGBA")
    d = ImageDraw.Draw(base, "RGBA")
    if mask_old:
        # 현행 칸 영역을 반투명으로 가린다 (후보 비교용)
        d.rectangle([round(1024 * S), round(646 * S), round(1272 * S), round(716 * S)], fill=(20, 20, 20, 170))
    for sid, x, y in layout_fn(learned):
        icon = src[sid]
        base.paste(icon, (round(x * S), round(y * S)))
        d.rectangle([round(x * S), round(y * S), round((x + SLOT_W) * S), round((y + SLOT_H) * S)], outline=(255, 90, 90, 255), width=2)
    # 주석: 칸 좌표 (디자인 px)
    try:
        font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 22)
    except Exception:
        font = ImageFont.load_default()
    d.rectangle([0, 0, 760, 40], fill=(0, 0, 0, 200))
    d.text((10, 8), title, fill=(255, 220, 120, 255), font=font)
    return base.convert("RGB")

def sheet(shot, learned, tag):
    src = crop_icon_sources("storage_C_all.png")
    # 현행 (= A, 가로 한 줄 우측 정렬)
    p0 = panel(shot, learned, layout_current, f"[{tag}] 현행 = 후보 A (5종 한 줄)", src, mask_old=False)
    p1 = panel(shot, learned, layout_B, f"[{tag}] 후보 B (3+2 두 줄)", src)
    p2 = panel(shot, learned, layout_C, f"[{tag}] 후보 C (대시 분리 + 마법 4종 그룹)", src)
    # 하단 영역만 잘라 세로로 쌓는다 (디자인 y 520~720, x 760~1280)
    box = (round(760 * S), round(520 * S), round(1280 * S), round(720 * S))
    crops = [p.crop(box) for p in (p0, p1, p2)]
    w, h = crops[0].size
    labels = ["현행 = 후보 A (5종 한 줄)", "후보 B (3+2 두 줄)", "후보 C (대시 분리 + 마법 4종 그룹)"]
    font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 16)
    canvas = Image.new("RGB", (w, (h + 26) * 3), (255, 255, 255))
    dd = ImageDraw.Draw(canvas)
    for i, c in enumerate(crops):
        y0 = i * (h + 26)
        dd.rectangle([0, y0, w, y0 + 24], fill=(40, 40, 40))
        dd.text((8, y0 + 4), f"[{tag}] " + labels[i], fill=(255, 220, 120), font=font)
        canvas.paste(c, (0, y0 + 26))
    canvas.save(os.path.join(OUT, f"sheet_{tag}.png"))
    print("saved", tag, canvas.size)

sheet("storage_A_dash_only.png", {"dash"}, "A_dash_only")
sheet("storage_B_mid.png", {"dash", "find_same", "auto_pick"}, "B_mid")
sheet("storage_C_all.png", set(ORDER), "C_all")
