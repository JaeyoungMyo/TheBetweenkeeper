# 방 바닥 · 벽 · 장애물 프롬프트

> 위치 안내 (ART-R04): 이 파일은 `art_source/` 로 옮겼다. 아래 `art/…` 경로는 게임 출력 기준 (원래 위치) 이다. 원본 `source/` 는 `art_source/` 아래 같은 상대 경로에 있다.

창고 방 (`storage_room.gd` `ROOM = Rect2(232, 80, 816, 480)`) 의 바닥, 테두리 벽, 쌓인 상자 · 물건 더미 그림이다.
지금은 절차로 만든 나무 마루 (`art/floor/room/floor.png`, 128x128) 를 `STRETCH_TILE` 로 깔고, 벽은 `wall_h` · `wall_v` 타일 (`_wall`) 과 모서리 `wall_corner` (`_corner`) 로 그린다. 장애물은 아직 없다.

## 화풍 기준: 메인 화면 배경 (`art/main_bg/main_bg.png`)

- 세밀한 픽셀 아트, 외곽선이 또렷하고 명암 단계가 많다.
- 바닥: 짙은 갈색 나무 마루. 벽: 회갈색 석재 + 나무 띠, 보라 보석 · 금색 띠 포인트.
- 색: 갈색, 회갈색, 보라 (포인트), 금색 (포인트). 따뜻한 랜턴 빛.

## 반드시 지킬 것: 평면 2D (3D · 등각 금지)

1차 생성물에서 벽과 상자가 등각 (아이소메트릭) 3D 로 나왔다. 그래서 아래 조건을 모든 프롬프트에 고정한다.
- **평면 2D 스프라이트**. 입체감은 명암과 외곽선으로만 준다. 3D 렌더처럼 보이면 실패.
- 벽은 **정면에서 본 직교 입면** (정면 한 면). 모서리 조각도 평면 L 자 띠로 만든다. 비스듬한 면, 윗면 입체, 모서리 돌출 금지.
- 상자 · 더미는 **정면 직교** (옆에서 똑바로 본 그림). 윗면은 얇은 띠로만 보이게 하고, 위에서 본 입체 박스 (등각 큐브) 금지.
- 바닥은 **위에서 똑바로 내려다본** 평면 (원근 없음).
- 배경은 순수한 **마젠타 #FF00FF 단색**으로 만든다 (투명 대신, 나중에 색으로 잘라낸다). 그림자는 그림 안쪽 바닥에 짧게 평면으로만.

## 1. 바닥 (타일, 이음매 없이 반복)

```
flat 2D pixel art, straight top-down orthographic view with no perspective, seamless tileable wooden plank floor,
dark warm brown horizontal planks with thin darker seams and faint grain, a few small scratches,
low contrast so items stand out, muted brown palette, crisp pixel edges, no 3D, no isometric, no rugs, no text, no characters
```

- 정사각 타일 **64 x 64** (도구에는 256 x 256 으로 만들고 줄인다). 가장자리 이음매 확인.

## 2. 벽 (방 테두리)

```
flat 2D pixel art, straight front elevation orthographic view, no perspective, no isometric, no 3D depth,
a horizontal wall strip: a wooden top cap band, a row of grey-brown stone blocks, a thin gold trim line,
a small purple gem ornament in the middle, a dark wooden base band at the bottom, dark pixel outline,
flat lighting, magenta #FF00FF background, no text, no characters
```

- 가로 벽 (위 · 아래): **가로 32 x 세로 20** 띠 한 칸 (가로 반복 가능하게), 2배로 만들고 줄인다.
- 세로 벽 (좌 · 우): 같은 띠를 90도 돌린 그림 (사용자 생성물 기준 세로 띠 **20 x 32**).
- 모서리: 안쪽 · 바깥쪽 L 자 조각 **20 x 20** 두 장. 모서리도 정면 평면 그림으로만 (비스듬한 3D 모서리 금지).

## 3. 장애물 (쌓인 상자 · 물건 더미)

게임에서는 그림 아래쪽 절반 (밑면) 만 충돌로 잡는다.

### 3-1. 상자 · 궤짝 (잠금 장식이 있는 나무 궤짝, 뚜껑 둥근 것)

```
flat 2D pixel art, straight front view orthographic, no perspective, no isometric, no 3D cube,
a wooden treasure chest with a domed lid seen from the front, dark brown planks, iron straps and corner bands,
a small gold lock plate with a keyhole, dark pixel outline, flat shading, magenta #FF00FF background, no text
```

- 작은 궤짝 **32 x 32**, 큰 궤짝 **48 x 48** (두 장).

### 3-2. 쌓인 나무 상자 더미

```
flat 2D pixel art, straight front view orthographic, no perspective, no isometric,
a pile of three wooden crates stacked, front faces only, diagonal cross-brace planks on each crate face,
iron corner brackets, dark pixel outline, flat shading, magenta #FF00FF background, no text
```

- 2~3칸 쌓인 더미 **64 x 64** (한 장). 각 상자 앞면만 보이게 (윗면 입체 금지).

### 3-3. 물건 더미 (자루 · 술통 · 짐)

```
flat 2D pixel art, straight front view orthographic, no perspective, no isometric,
burlap sacks tied with rope, a sack pile with one tall sack and one small sack, a wooden barrel with iron hoops
seen from the side, a bundled cloth parcel with purple cloth and rope, dark pixel outline, flat shading,
magenta #FF00FF background, no text, no characters
```

- 자루 더미 **48 x 48**, 술통 **32 x 32**, 짐 더미 **64 x 48** (각 한 장). 술통은 옆에서 본 원통 (윗면 입체 금지).

## 4. 생성 결과 확인 체크리스트

- 벽 · 상자가 등각 큐브처럼 보이면 다시 생성 (등각 · 3D 키워드 유지, 입면 강조).
- 한 장에 여러 개를 모을 때 칸을 나누고 칸마다 마젠타 배경 유지 (칸 사이 간격 8px 이상).
- 바닥과 장애물의 밝기 차이를 확인 (장애물이 바닥보다 한 단계 진해야 함).

## 네거티브 프롬프트 (지원하는 도구에서 사용)

```
isometric, 3d render, perspective, three-quarter view, cube, extruded depth, text, letters, logo, watermark,
photo, realistic, blurry, characters, bright white background, rugs on the floor, glowing floor, sand, grass
```

## 저장

- 바닥: `art/floor/room/floor.png` (128 x 128, 생성 시트에서 잘라 이음매 처리해 적용됨. 판자 높이가 약 18px 가 되도록 크기를 정함)
- 벽: `art/floor/room/wall_h.png` (32 x 20), `art/floor/room/wall_v.png` (20 x 32), `art/floor/room/wall_corner.png` (20 x 20)
- 장애물: `art/floor/room/obstacle_chest_s.png` (32), `obstacle_chest_l.png` (48), `obstacle_stack.png` (64), `obstacle_sacks.png` (48), `obstacle_barrel.png` (32), `obstacle_bundle.png` (64 x 48)
- 1차 생성물 (등각 3D, 참고용): `art/floor/room/source/` 에 보관. 게임에는 쓰지 않는다.
- 원본 생성물 칸을 잘라 개별 파일로 만들 때 마젠타 (#FF00FF) 를 투명으로 바꾼다.
- 게임 연결 (완료 2026-12-03): 바닥은 `floor.png`, 벽은 `wall_h` · `wall_v` · `wall_corner` 로 `storage_room.gd` 에 붙였다. 벽 충돌 사각형은 그대로다. 장애물 그림 (`obstacle_*`) 은 아직 만들지 않았고 충돌도 없다.
