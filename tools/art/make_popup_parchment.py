#!/usr/bin/env python3
"""공통 팝업 양피지 9-슬라이스 파생 (UI-POPUP-01-STEP03, DEC-02).

원본 cut_02.png 는 읽기만 한다. 게시판 양피지의 왼쪽 아래 사분면(리본 없음)을 잘라
좌우 · 상하로 뒤집어 붙이고 40% 로 줄인다. 새로 그리는 화소는 없다.
"""
from pathlib import Path
from PIL import Image, ImageOps

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "assets/art/illustrations/prologue/cut_02.png"
OUT = ROOT / "assets/art/ui/popup/parchment_9slice.png"
QUAD = (489, 656, 837, 882)  # 왼쪽 아래 사분면 (모서리 장식 · 못 · 금선)
SCALE = 0.4

q = Image.open(SRC).convert("RGB").crop(QUAD)
w, h = q.size
out = Image.new("RGB", (w * 2, h * 2))
out.paste(ImageOps.flip(q), (0, 0))
out.paste(ImageOps.mirror(ImageOps.flip(q)), (w, 0))
out.paste(q, (0, h))
out.paste(ImageOps.mirror(q), (w, h))
out = out.resize((round(w * 2 * SCALE), round(h * 2 * SCALE)), Image.LANCZOS)
OUT.parent.mkdir(parents=True, exist_ok=True)
out.save(OUT)
print(OUT.relative_to(ROOT), out.size)
