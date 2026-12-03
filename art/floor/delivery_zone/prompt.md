# 전달 영역 바닥 프롬프트 (열림 · 닫힘)

전달 영역은 창고 방 왼쪽 아래의 고정 칸이다 (게임 좌표 `Rect2(250, 410, 110, 110)`, `dungeon_ui.gd` `DELIVERY_SHELF`).
마을 판매 중이거나 긴급 요청 중에만 **열리고**, 그 밖에는 **닫혀서** 들어갈 수 없다 (기획서 11.1).

방 바닥은 따뜻한 모래 · 주황 타일 (`art/floor/floor_tile.png`, 주 색 `#eaa56c` · `#cf8254` · `#fec99c`) 이고,
지금 전달 영역은 푸른 회색 돌 타일 (`art/floor/delivery_tile.png`, `#8b9bb4` · `#c0cbdc` · `#52607c`) 을 깔고,
닫힘은 반투명 덮개 + 주황 테두리 + "닫힘" 글자로 코드에서 그린다.
두 그림은 Kenney Tiny Dungeon (16px, CC0) 화풍이다. 새 그림도 이 화풍에 맞춘다.

## 1. 열린 상태

```
pixel art top-down floor tile area, square delivery zone for a fantasy item storage room,
smooth blue-grey stone slabs framed by a warm golden-brown wooden border,
a faint welcoming soft gold glow along the inner edge, small corner brackets like a drop-off mat,
flat even lighting seen from directly above, 16-bit retro dungeon tileset style, limited palette,
crisp hard pixel edges, no anti-aliasing, the center area plain and calm so small item icons stay readable,
no text, no letters, no characters, no items, no shadows from outside objects
```

## 2. 닫힌 상태 (열린 상태와 같은 바닥, 막힘 표시만 더함)

```
pixel art top-down floor tile area, the same square blue-grey stone delivery zone with a wooden border,
but closed: the stone is dimmed and slightly desaturated, a thick orange-and-dark-brown striped
barrier tape border runs around the edge, two diagonal rope or chain lines cross the area forming a large X,
small wooden post at each corner, flat lighting from directly above, 16-bit retro dungeon tileset style,
limited palette, crisp hard pixel edges, no anti-aliasing, no text, no letters, no lock icon, no characters, no items
```

네거티브 프롬프트 (지원하는 도구에서 사용):
```
text, letters, logo, watermark, perspective, isometric, 3d render, photo, realistic, blurry, gradient banding,
anti-aliased edges, characters, items, furniture, walls, busy pattern in the center, drop shadow outside the square
```

## 조건 (게임 쪽 요구사항)

- 형식: PNG. 열림은 불투명. 닫힘은 불투명 한 장 (열림 그림에 막힘 표시를 더한 완성본) 으로 만든다.
- 크기: 최종 **110 x 110** (게임 좌표와 1:1). 도트는 **55 x 55 칸을 2배 최근접 (nearest) 확대**한 것으로 한다.
  - 방 바닥 타일도 16px 을 2배로 보여 주므로 도트 한 칸 = 화면 2px 로 맞춰야 화풍이 섞이지 않는다.
  - 도구가 큰 그림을 내주면 55 x 55 로 줄인 뒤 (최근접) 다시 2배로 늘려 저장한다.
- 정면 위 (top-down) 시점. 원근 · 등각 (isometric) 금지.
- 빈 자리:
  - 위쪽 약 80px (도트 40칸) 은 아이템 아이콘 (16px 을 2배 = 32px) 이 격자로 놓인다. 무늬를 단순하게 둔다.
  - 아래쪽 26px (도트 13칸) 에는 게임이 "전달 영역" 글자 (14pt, 흰 글자 + 어두운 외곽선) 를 쓴다. 밝은 무늬를 피한다.
  - 닫힘 상태의 "닫힘" 글자도 게임이 가운데에 그린다. 그림에는 글자를 넣지 않는다.
- 두 그림은 테두리 위치와 두께가 같아야 한다 (열림 ↔ 닫힘 전환이 자연스럽게).
- 색: 방 바닥 (주황 모래) 과 확실히 구분되게 차가운 색 (푸른 회색) 을 기본으로 한다. 열림은 밝고 따뜻한 강조 (금색), 닫힘은 어둡게 + 주황 경고 줄무늬.
- 밝기: 열림이 닫힘보다 확실히 밝아야 한다 (한눈에 "지금 들어갈 수 있다" 가 보이도록).

## 저장

- 열림: `art/floor/delivery_zone/open.png`
- 닫힘: `art/floor/delivery_zone/closed.png`
- 원본 (여러 후보) 은 `art/floor/delivery_zone/source/` 에 보관
- 외부 에셋을 쓰면 라이선스 파일을 같은 폴더에 둔다.

## 게임 연결 (그림이 들어온 뒤 할 일, 아직 안 함)

- `dungeon_ui.gd` `_build_zone()`: 지금은 `delivery_tile.png` 를 타일로 깔고, 닫힘은 `Panel` 덮개로 그린다.
  그림이 들어오면 `open.png` / `closed.png` 한 장짜리 `TextureRect` (TEXTURE_FILTER_NEAREST) 로 바꾸고,
  `_update_guard()` 에서 열림 상태에 따라 텍스처를 바꾼다. 덮개 `Panel` 의 배경 · 테두리는 빼고 "닫힘" 글자만 남긴다.
