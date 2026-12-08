# 보자기 창 그림 프롬프트 (보자기 창 9단계, 2026-12-08)

E 로 여는 보자기 창 (`scripts/ui/inventory_window.gd`) 에 쓸 그림 목록이다. 지금은 코드로 그린 임시 모양 (StyleBoxFlat · ColorRect · `cobweb.gd` 선) 으로 동작하며 (INV-07), 그림이 생기면 StyleBoxTexture (9-슬라이스) · TextureRect 로 바꿔 끼운다.

## 공통 조건 (모든 그림)

- **배경 없이 (투명 배경) PNG** 로 만든다. 배경 색 · 바닥 그림자 · 배경 장면을 넣지 않는다.
- 글자 · 숫자 · 단축키 표시를 넣지 않는다 (글자는 게임이 쓴다).
- 그림체는 맵 그림 (선반 시트 `StorageFacility.SHEET`, 전달구역 `art/floor/delivery_zone/`) 과 같은 귀여운 판타지 2D, 굵은 검은 외곽선, 따뜻한 나무 갈색 · 보라 마법 색.
- 9-슬라이스로 늘려 쓰는 판은 모서리 장식이 모서리 안 (적힌 px) 에만 있고 가운데는 비어 있어야 한다.

## 이미 있는 그림 (새로 만들 필요 없음)

- 선반 그림: 맵의 6칸 선반 시트 조각을 키워 쓴다 (`StorageFacility.SHEET` 의 `PIECE_RECTS[3]`).
- 포탈 (전달 영역): `art/floor/delivery_zone/open.png` · `closed.png` 를 그대로 쓴다.
- 아이템 아이콘: `art/items/items_sheet.png` 등 기존 시트.

## 새로 필요한 그림

| # | 파일 | 크기 (9-슬라이스 모서리) | 쓰는 곳 | 지금 모양 |
|---|------|------|---------|-----------|
| 1 | `bag_panel.png` | 264x400 (28px) | 왼쪽 위 보자기 판 | 짙은 갈색 반투명 사각형 |
| 2 | `bag_title_icon.png` | 32x32 | 보자기 판 제목 왼쪽 (선택) | 없음 |
| 3 | `slot_normal.png` · `slot_selected.png` · `slot_blocked.png` · `slot_hover.png` | 52x52 (10px) | 보자기 칸. selected = Ctrl + 클릭으로 고름, blocked = 놓을 수 없음 | 갈색 / 금색 / 빨강 사각형 |
| 4 | `shelf_panel.png` | 416x384 (28px) | 오른쪽 선반 창 판 (선반 그림 뒤) | 짙은 갈색 반투명 사각형 |
| 5 | `zone_panel.png` | 416x384 (28px) | 오른쪽 전달 창 판 (포탈 뒤) | 짙은 보라 반투명 사각형 |
| 6 | `cobweb.png` | 200x48 (가로로 늘림, 12px) | 못 쓰는 선반 단 위에 덮는 거미줄 | 선으로 그린 거미줄 + 어두운 막 |
| 7 | `drop_glow.png` | 64x64 (16px) | 끌고 있을 때 놓을 수 있는 곳 테두리 빛 | 색 바꾸기 (modulate) |
| 8 | `drop_blocked.png` | 64x64 (16px) | 놓을 수 없는 선반 단 위 빨간 막 | 반투명 빨간 사각형 |
| 9 | `warp_swirl.png` | 128x128 | 포탈로 빨려 들어갈 때 아이템 뒤 소용돌이 (회전시켜 씀) | 없음 (아이템만 돈다) |
| 10 | `spit_puff.png` | 64x64 | 포탈이 아이템을 뱉을 때 입구의 "퉤" 연기 | 없음 (포탈 움찔만) |
| 11 | `land_dust.png` | 64x32 | 뱉은 아이템이 맵에 떨어질 때 먼지 | 없음 |
| 12 | `drag_count_badge.png` | 24x24 | 여러 개 끌 때 아이콘 위 개수 동그라미 | 없음 |

## 1. 보자기 판

```
game UI inventory panel shaped like a cloth bundle (bojagi), soft fabric with simple traditional pattern
at the edges, warm brown and deep purple, black outline, knot ornament at the top corners only,
flat empty center for item slots, cute fantasy 2D style,
transparent background PNG, no background, no shadow, no text
```

## 2. 보자기 제목 아이콘 (선택)

```
small icon of a tied cloth bundle (bojagi) with a knot on top, purple fabric, black outline,
cute fantasy 2D style, transparent background PNG, no background, no shadow, no text
```

## 3. 보자기 칸 (일반 · 고름 · 막힘 · 마우스 올림)

```
game UI inventory slot, small rounded square, dark wooden brown inset, thin lighter rim, black outline,
empty center, cute fantasy 2D style, transparent background PNG, no background, no shadow, no text
```
- 고름: `same slot with bright gold rim and soft golden inner glow`
- 막힘: `same slot tinted dark red with a faint red rim`
- 마우스 올림: `same slot slightly brighter rim, no glow`

## 4. 선반 창 판

```
game UI window panel, large rounded rectangle, dark wooden plank texture with low opacity look,
thin warm brown border, black outline, small metal corner brackets in the corners only,
flat empty center, cute fantasy 2D style, transparent background PNG, no background, no shadow, no text
```

## 5. 전달 창 판

```
game UI window panel, large rounded rectangle, deep purple magical glass, thin violet glowing border,
black outline, tiny star sparkles in the corners only, flat empty center for a portal,
cute fantasy 2D style, transparent background PNG, no background, no shadow, no text
```

## 6. 거미줄

```
dusty spider web stretched across a wide narrow shelf slot, grey white strands, slightly dark misty film
between strands, horizontally tileable middle, cute fantasy 2D style,
transparent background PNG, no background, no shadow, no text
```

## 7. 놓을 수 있는 곳 빛

```
soft glowing rounded rectangle outline, warm gold light, empty transparent center,
transparent background PNG, no background, no shadow, no text
```

## 8. 놓을 수 없는 곳 막

```
soft rounded rectangle, translucent dark red film with a thin red rim, small faint cross pattern,
transparent background PNG, no background, no shadow, no text
```

## 9. 워프 소용돌이

```
magic warp swirl, spiral of violet and cyan light streaks with small sparkles, bright center fading outward,
circular, seamless when rotated, transparent background PNG, no background, no shadow, no text
```

## 10. 퉤 연기

```
small cartoon puff of purple smoke with a few sparkles, burst shape pointing outward, comic "spit" effect,
transparent background PNG, no background, no shadow, no text
```

## 11. 떨어질 때 먼지

```
small cartoon dust cloud puffs spreading left and right on landing, light grey brown,
transparent background PNG, no background, no shadow, no text
```

## 12. 개수 동그라미

```
small round badge, warm gold circle with dark brown rim, black outline, empty center for a number,
transparent background PNG, no background, no shadow, no text
```

## 바꿔 끼우는 곳 (구현 메모)

- 1 · 4 · 5: `inventory_window.gd` 의 `_style()` 대신 StyleBoxTexture.
- 3: `item_slot.gd` 의 `_style` (COLOR_NORMAL · SELECTED · BLOCKED). 선반 · 포탈 위 칸은 `bare` 라 칸 그림을 쓰지 않는다.
- 6: `cobweb.gd` 의 `_draw` 대신 TextureRect.
- 7 · 8: `begin_drag_highlight` 와 선반 단 "Tint".
- 9 · 10 · 11: `_play_suck` · `_play_spit` 트윈에 같이 붙인다.
