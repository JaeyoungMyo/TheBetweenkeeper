# 전달 영역 바닥 프롬프트 (열림 · 닫힘)

> 위치 안내 (ART-R04): 이 파일은 `art_source/` 로 옮겼다. 아래 `art/…` 경로는 게임 출력 기준 (원래 위치) 이다. 원본 `source/` 는 `art_source/` 아래 같은 상대 경로에 있다.

전달 영역은 창고 방 왼쪽 아래의 고정 칸이다 (게임 좌표 `Rect2(250, 410, 110, 110)`, `dungeon_ui.gd` `DELIVERY_SHELF`).
마을 판매 중이거나 긴급 요청 중에만 **열리고**, 그 밖에는 **닫혀서** 들어갈 수 없다 (기획서 11.1).

## 화풍 기준: 메인 화면 배경 (`art/main_bg/main_bg.png`)

기존 인게임 타일 (Kenney 16px) 화풍은 따르지 않는다. 메인 화면 배경에 맞춘다.

- 세밀한 현대식 픽셀 아트 (HD pixel art). 외곽선이 또렷하고 명암 단계가 많다.
- 바닥: 짙은 갈색 나무 마루 (가로로 긴 판자, 판자 사이 어두운 틈).
- 강조 색: 보라 천 (테이블보 · 깃발 · 러그) 에 금색 테두리와 금색 백합 문장 (fleur-de-lis), 놋쇠 · 금 장식.
- 빛: 랜턴과 창문에서 오는 따뜻한 주황 빛, 가장자리는 어둡고 아늑하다.
- 시점: 위에서 거의 내려다본다 (바닥 무늬가 정사각에 가깝게 보이도록).

전달 영역은 이 방 바닥 위에 깔린 **보라색 납품 러그 (전달 깔개)** 로 표현한다. 배경의 보라 러그 · 테이블보와 같은 계열이다.

## 1. 열린 상태

```
detailed HD pixel art, top-down view, a square royal purple rug laid on a dark warm brown wooden plank floor
of a cozy fantasy item storage room, ornate gold trim border with small gold fleur-de-lis emblems in the corners,
soft warm golden glow along the inner edge of the border as if inviting items to be placed,
gentle warm lantern light, rich purple, gold and brown palette, crisp clean pixel edges,
the center of the rug plain and calm with only a faint woven texture,
no text, no letters, no characters, no items, no furniture
```

## 2. 닫힌 상태 (같은 러그, 막힘 표시만 더함)

```
detailed HD pixel art, top-down view, the same square royal purple rug with ornate gold trim and fleur-de-lis corners
on a dark warm brown wooden plank floor, but closed: the rug is dimmed and in shadow, colors slightly desaturated,
a velvet rope barrier hangs between four small brass stanchion posts at the corners,
a dark red rope crosses the rug diagonally forming a large X, no glow,
cozy fantasy storage room, crisp clean pixel edges, purple, gold and brown palette,
no text, no letters, no lock icon, no characters, no items, no furniture
```

네거티브 프롬프트 (지원하는 도구에서 사용):
```
text, letters, logo, watermark, strong perspective, isometric side view, 3d render, photo, realistic, blurry,
low-detail 16-bit tiles, characters, items, potions, crates, furniture, walls, busy pattern in the center,
cold blue or grey stone, bright white background
```

## 조건 (게임 쪽 요구사항)

- 형식: PNG, 불투명. 러그 바깥의 나무 마루가 그림 가장자리까지 조금 (약 4~6px) 보이게 한다 (방 바닥에 깔린 느낌).
- 크기: 최종 **110 x 110** (게임 좌표와 1:1). 도구에는 정사각 (예: 440 x 440 이상) 으로 만들고 110 x 110 으로 줄인다.
  - 도트 밀도는 `main_bg.png` (1280 x 720) 와 비슷하게 맞춘다. 줄인 뒤 도트가 뭉개지면 최근접 (nearest) 으로 다시 줄인다.
- 시점: 위에서 내려다보는 정사각 러그. 옆에서 본 원근 · 등각 (isometric) 금지.
- 빈 자리:
  - 위쪽 약 80px 에는 아이템 아이콘 (32px) 이 격자로 놓인다. 러그 가운데는 무늬를 약하게 둔다.
  - 아래쪽 26px 에는 게임이 "전달 영역" 글자 (14pt, 흰 글자 + 어두운 외곽선) 를 쓴다. 이 줄에 밝은 금장식을 몰지 않는다.
  - 닫힘 상태의 "닫힘" 글자도 게임이 가운데에 그린다. 그림에는 글자를 넣지 않는다.
- 두 그림은 러그 크기 · 위치 · 테두리 두께가 같아야 한다 (열림 ↔ 닫힘 전환이 자연스럽게). 열림 그림을 먼저 만들고, 닫힘은 그 그림을 바탕으로 만든다.
- 밝기: 열림이 닫힘보다 확실히 밝아야 한다 (한눈에 "지금 들어갈 수 있다" 가 보이도록).
- 참고: 지금 인게임 방 바닥은 주황 모래 타일 (`art/floor/floor_tile.png`) 이다. 이 그림은 메인 화면처럼 나무 마루 방을 전제로 하므로, 방 바닥도 같은 화풍으로 바꾸는 작업이 따로 필요하다.

## 저장

- 열림: `art/floor/delivery_zone/open.png`
- 닫힘: `art/floor/delivery_zone/closed.png`
- 원본 (여러 후보) 은 `art/floor/delivery_zone/source/` 에 보관

## 적용 상태 (2026-12-03)

- 제공 이미지 (1254 x 1254, 투명 배경) 를 `source/open_provided.png`, `source/closed_provided.png` 로 보관했다.
- 러그 부분을 잘라 **게임 크기의 2배 (러그 = 220 x 220)** 로 줄여 저장했다. 게임은 절반 크기 (110 x 110) 로 보여 준다.
  - `open.png` (275 x 276): 러그 밖으로 퍼지는 보라 기운을 담으려고 러그 둘레에 약 14px (게임 좌표) 여백을 두었다. 전달 영역 가운데에 맞춰 놓는다.
  - `closed.png` (220 x 220): 러그만.
- `dungeon_ui.gd` `_build_zone()` · `_set_zone_floor()` · `_update_guard()` 가 열림 상태에 따라 두 그림을 바꾼다. 이전의 반투명 덮개와 주황 테두리는 뺐고 "닫힘" 글자만 남겼다.
- 이전 타일 `art/floor/delivery_tile.png` 는 더 이상 쓰지 않는다 (파일은 남겨 둠).
