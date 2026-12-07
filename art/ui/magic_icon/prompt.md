# 주문서 효과 아이콘 프롬프트

> 2026-12-07 갱신: 실제로 쓰는 그림은 **배지 (원형 테두리) 가 있는 원본**이다 (사용자 제공 그림, `art/ui/magic_icon/icon_*.png`). 코드는 바깥 원형 호 (남은 시간) 만 그린다. 바늘과 회색 처리는 없앴다. 아래 "배경 원 · 테두리 금지" 조건은 배지 없는 그림을 새로 받을 때만 쓴다.

지속 주문서 효과 (시계 아이콘) 의 그림을 만든다. 남은 시간 표시 (바깥 호) 와 색 변화 (30% 아래 주황, 15% 아래 빨강) 는 코드가 처리한다.

관련 코드: `scripts/magic/magic_icon.gd` (시계 아이콘), `scripts/storage/storage_room.gd` (`_update_magic_label`).

## 1. 공통 조건

| 항목 | 조건 |
|---|---|
| 형식 | PNG, 배경 투명 (알파 채널) |
| 크기 | 한 칸 128 x 128 px 에 그린다. 게임에서는 약 20 px 로 줄어 보인다 |
| 배치 | 그림은 가운데 원 안쪽 약 70% 영역에 맞춘다 (가장자리 여백 넉넉히) |
| 색 | 금색 · 보라 · 검은 외곽선. 메인 메뉴 버튼 · 설정창과 같은 팔레트 |
| 외곽선 | 굵은 검은 외곽선 1 개, 안쪽 금색 하이라이트 |
| 금지 (배지 없는 그림을 받을 때) | 글자, 바탕 원 · 테두리 원, 그림자 바닥, 배경 장면, 사람 얼굴 |

공통 네거티브 프롬프트:
```
text, letters, numbers, logo, watermark, background circle, frame ring, clock face, photo, realistic, 3d render, blurry, busy background, gradient background, shadow on ground
```

## 2. 스타일 문구 (모든 프롬프트 앞에 붙인다)

```
game UI icon, flat vector-like pixel-friendly style, bold black outline, warm gold highlights, violet purple accents, single centered object, transparent background, no text, no circle behind it,
```

## 3. 지속 효과 아이콘 (좋은 효과 · 나쁜 효과)

좋은 효과는 금색 계열, 나쁜 효과도 같은 그림 스타일로 그리되 **가시 · 쇠사슬 · 무게** 같은 부정 느낌의 요소를 넣는다.

| 파일 | 효과 (표시 이름) | 좋음 · 나쁨 | 그릴 것 | 프롬프트 (스타일 문구 뒤에 붙인다) |
|---|---|---|---|---|
| `icon_speed_up.png` | 질풍 | 좋음 | 날개 달린 부츠 | `winged boot, swift motion lines behind it, gold and violet` |
| `icon_pickup_range.png` | 날쌘 손 | 좋음 | 펼친 손 · 빛나는 고리 | `open glowing hand with a small gold ring around it, reaching gesture` |
| `icon_bag_light.png` | 가벼운 짐 | 좋음 | 배낭 (위로 뜨는 느낌) | `small backpack floating slightly upward, light sparkles around it` |
| `icon_floor_clear.png` | 정리 | 좋음 | 빗자루 또는 쌓인 상자 | `broom sweeping a small pile of items into a box, gold accents` |
| `icon_sp_gain.png` | 지혜 | 좋음 | 펼친 책 · 별 | `open spellbook with a small gold star floating above` |
| `icon_shelf_sort.png` | 정돈 | 좋음 | 선반과 정렬 막대 | `small wooden shelf with three neat items in a row, gold arrow pointing down` |
| `icon_speed_down.png` | 둔화 | 나쁨 | 달팽이 · 끈끈한 웅덩이 | `slow snail with a violet slime trail, dull tone` |
| `icon_pickup_down.png` | 무거운 손 | 나쁨 | 쇠 닻 · 묵직한 손 | `heavy iron anchor or weighted glove, violet chain links` |

## 4. 나중에 쓸 액티브 스킬 쿨타임 아이콘 (자리만 잡아 둔다)

액티브 스킬 쿨타임도 같은 시계 아이콘 자리에 들어간다. 나중에 스킬이 정해지면 같은 스타일 문구로 한 가지씩 추가한다. 지금은 그리지 않는다.

- 파일 이름 규칙: `icon_skill_<스킬ID>.png`
- 같은 128 x 128 px, 같은 스타일, 가운데 물건 하나.

## 5. 한 장 시트로 뽑는 방법 (선택)

파일을 하나씩 뽑기 번거로우면 한 장에 모아 뽑아도 된다. 뽑은 뒤 칸을 나눠 개별 파일로 저장한다.

```
game UI icon sheet, 4 columns by 2 rows, each cell 128x128 px, equal spacing, transparent background,
flat vector-like style, bold black outline, warm gold highlights, violet purple accents,
row 1: winged boot (swift), open glowing hand (pickup range), small floating backpack (light load), broom sweeping items into a box (tidy up),
row 2: open spellbook with gold star (wisdom), small wooden shelf with three neat items (sort), slow snail with violet slime (slow), heavy iron anchor with violet chain (heavy hand),
each object centered in its cell, no text, no circle behind, no ground shadow, no labels
```

시트 저장 위치: `art/ui/magic_icon/source/` (원본 보관). 칸 순서는 위 표 순서와 같다.

## 6. 저장과 적용

- 완성 파일은 `art/ui/magic_icon/` 에 위 파일 이름으로 저장한다.
- 원본 (배경 포함, 시트) 은 `art/ui/magic_icon/source/` 에 보관한다.
- 적용: `magic_icon.gd` 의 `_draw` 에서 가운데에 그림을 `draw_texture_rect` 로 그린다 (아직 미적용. 그림이 생기면 요청하면 연결한다).
- 적용 전 체크: 투명 배경 확인, 20 px 로 줄였을 때 물건이 알아볼 수 있는지, 좋음 (금색) 과 나쁨 (붉은 계열) 이 구분되는지 (회색으로 바랜 상태도 실루엣이 남는지).
