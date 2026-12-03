# 방 바닥 · 벽 프롬프트

창고 방 (`storage_room.gd` `ROOM = Rect2(232, 80, 816, 480)`) 의 바닥과 테두리 벽 그림이다.
지금은 주황 모래 타일 (`art/floor/floor_tile.png`) 을 `STRETCH_TILE` 로 깔고, 벽은 단색 사각형 (`_wall`) 으로만 그린다. 그래서 방이 뻥 뚫린 공간처럼 보인다.

앞으로 쌓인 상자 · 물건 더미를 장애물로 둘 계획이므로, 바닥은 **이동을 가리지 않는 조용한 무늬**, 벽은 **방의 경계가 분명한 그림**이어야 한다.

## 화풍 기준: 메인 화면 배경 (`art/main_bg/main_bg.png`)

- 세밀한 현대식 픽셀 아트 (HD pixel art). 외곽선이 또렷하고 명암 단계가 많다.
- 바닥: 짙은 갈색 나무 마루 (판자 사이 어두운 틈). 색은 따뜻한 갈색 계열.
- 벽: 어두운 석재 또는 나무 판벽 (보라 · 금색 장식 포인트 1~2곳만). 메인 배경의 선반 · 테이블보와 같은 계열.
- 강조 색: 보라 천, 금색 테두리, 놋쇠 장식. 바닥에는 강조 색을 넣지 않는다.
- 빛: 랜턴과 창문에서 오는 따뜻한 주황 빛, 가장자리는 어둡고 아늑하다.
- 시점: 위에서 거의 내려다본다 (벽은 정면에서 보이는 두께만큼).

## 1. 바닥 (타일, 이음매 없이 반복)

```
detailed HD pixel art, top-down view, seamless tileable wooden plank floor of a cozy fantasy storage room,
dark warm brown planks running horizontally with subtle grain, thin darker seams between planks,
a few small scratches and faint wear marks, warm lantern light, muted brown palette,
low contrast and calm so that items and crates stand out on top of it,
crisp clean pixel edges, no rugs, no borders, no text, no characters, no furniture, no items
```

조건:
- 정사각 타일 **64 x 64** (도구에는 256 x 256 으로 만들고 줄인다). 가로 판자 패턴이 이음매 없이 이어져야 한다 (가장자리 맞춤 확인).
- 대비를 낮게 둔다. 상자 · 아이템 (밝은 색) 이 바닥 위에서 잘 보여야 한다.
- 전달 영역의 보라 러그 (`art/floor/delivery_zone/`) 는 이 바닥 위에 따로 그려진다. 바닥 그림에는 러그를 넣지 않는다.

## 2. 벽 (방 테두리, 위 · 아래 · 좌 · 우)

```
detailed HD pixel art, front-facing dark stone and wood wall segment for a cozy fantasy storage room,
weathered grey-brown stone blocks with a wooden top cap, a thin ornate gold trim line along the top edge,
a single small purple banner accent every few blocks, soft warm lantern glow from above,
crisp clean pixel edges, dark outline, muted purple, gold and brown palette,
no text, no letters, no windows, no doors, no characters, no items
```

조건:
- 가로 벽 (위 · 아래) 은 **타일 한 칸 32 x 32** 로 가로 반복 가능하게, 세로 벽 (좌 · 우) 은 같은 그림을 90도 돌려 쓴다.
- 벽 두께는 게임에서 `t = 20` 이다. 그림은 벽 두께를 맞춰 **가로 32 x 세로 20** 비율의 띠로 자른다 (도구에서 2배로 만들고 줄인다).
- 벽 모서리는 별도 조각 **20 x 20** (안쪽 모서리 · 바깥쪽 모서리 2장) 으로 만든다.
- 벽 안쪽 가장자리 (바닥과 닿는 줄) 는 바닥보다 어둡게 그림자를 넣어, 방의 경계가 한눈에 보이도록 한다.

## 3. 장애물 (쌓인 상자 · 물건 더미)

이동을 불편하게 만드는 장애물이다. 방 바닥 위에 놓이는 독립 그림이고, 벽과 같은 화풍을 쓴다.
게임에서는 그림 아래쪽 절반 (밑면) 만 충돌로 잡는다. 그래서 그림의 밑면 가장자리에 그림자를 넣어 바닥 위에 놓인 느낌을 준다.

### 3-1. 상자 · 궤짝

```
detailed HD pixel art, top-down three-quarter view, a single sturdy wooden storage crate for a cozy fantasy storage room,
dark warm brown planks with iron corner brackets, a brass latch, subtle wear and scratches,
soft drop shadow at the bottom, crisp clean pixel edges, dark outline, muted brown, gold and purple accents,
no text, no letters, no lid open, no items inside, no characters, transparent background
```

- 작은 상자 **32 x 32**, 큰 상자 **48 x 48** (두 장).
- 투명 배경 (PNG, 알파). 그림자는 아래쪽에만.

### 3-2. 쌓인 상자 더미

```
detailed HD pixel art, top-down three-quarter view, a stack of three wooden crates piled on top of each other
in a cozy fantasy storage room, dark warm brown planks, iron corner brackets, one crate slightly tilted,
soft drop shadow beneath the stack, crisp clean pixel edges, dark outline, muted brown, gold and purple accents,
no text, no letters, no characters, transparent background
```

- 상자 2~3칸 쌓인 더미 **64 x 64** (한 장).

### 3-3. 물건 더미 (자루 · 술통 · 짐)

```
detailed HD pixel art, top-down three-quarter view, a messy pile of burlap sacks and a small wooden barrel
in a cozy fantasy storage room, rope ties on the sacks, a few loose bundles of cloth on the side,
soft drop shadow beneath, crisp clean pixel edges, dark outline, muted brown, beige and purple accents,
no text, no letters, no characters, transparent background
```

- 자루 더미 **48 x 48**, 술통 **32 x 32**, 짐 더미 **64 x 48** (각 한 장).

### 3-4. 장애물 조건

- 모두 투명 배경 PNG. 그림 크기는 게임 좌표와 1:1 (위 숫자 그대로). 도구에서는 2배로 만들고 줄인다 (최근접).
- 밝기는 바닥보다 한 단계 진하게 (상자 · 더미가 바닥에서 떠 보이도록).
- 화면에서 같은 쪽을 바라보도록 시점을 맞춘다 (모두 위에서 약간 비스듬히).
- 충돌: 밑면 절반이 막힌다. 그림의 윗부분은 걸어서 지나갈 수 없는 물건이지만 충돌은 밑면만 잡는다 (게임 쪽에서 설정).

## 네거티브 프롬프트 (지원하는 도구에서 사용)

```
text, letters, logo, watermark, strong perspective, isometric side view, 3d render, photo, realistic, blurry,
bright white background, cold blue, busy pattern on the floor, rugs on the floor, characters, items on the floor,
high contrast floor, glowing floor, grass, sand, orange desert tiles
```

## 저장

- 바닥: `art/floor/room/floor.png` (타일 64 x 64, 이음매 확인)
- 장애물: `art/floor/room/obstacle_crate_s.png` (32), `obstacle_crate_l.png` (48), `obstacle_stack.png` (64), `obstacle_sacks.png` (48), `obstacle_barrel.png` (32), `obstacle_bundle.png` (64 x 48)
- 벽: `art/floor/room/wall_h.png` (가로 32 x 20), `art/floor/room/wall_v.png` (세로 20 x 32), `art/floor/room/wall_corner.png` (20 x 20)
- 원본 후보: `art/floor/room/source/`
- 게임 연결 (그림 완성 후): `storage_room.gd` `_build_room` 의 바닥 텍스처를 `floor.png` 로 바꾸고, `_wall` 을 벽 그림 타일로 교체한다.
