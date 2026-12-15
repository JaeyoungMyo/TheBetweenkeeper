# 액티브 스킬 아이콘 프롬프트

> 위치 안내 (ART-R04): 이 파일은 `art_source/` 로 옮겼다. 아래 `art/…` 경로는 게임 출력 기준 (원래 위치) 이다. 원본 `source/` 는 `art_source/` 아래 같은 상대 경로에 있다.

오른쪽 아래 스킬 칸 4개 (대시 · 같은 아이템 찾기 · 자동 줍기 · 자동 정리) 의 그림을 만든다.

관련 코드: `scripts/ui/active_skill_slot.gd` (칸 하나, 아이콘 41 px 고정), `scripts/ui/active_skill_bar.gd` (칸 4개 배치), `scripts/ui/skill_icon.gd` (지금은 코드로 그린 도형).

## 1. 공통 조건

| 항목 | 조건 |
|---|---|
| 형식 | PNG, **배경 없이 (투명 배경)** |
| 크기 | 128 x 128 px 에 그린다. 게임에서는 41 px 로 줄여 보인다 |
| 배치 | 그림 가운데 약 80% 영역에 맞춘다 (가장자리 여백 조금) |
| 색 | 금색 · 보라 · 검은 외곽선. 메인 메뉴 버튼 · 설정창과 같은 팔레트 |
| 외곽선 | 굵은 검은 외곽선 1 개, 안쪽 금색 하이라이트 |
| 금지 | 글자, 숫자, 바탕 원 · 테두리 원, 검은 판 · 사각형 배경, 그림자 바닥, 배경 장면, 사람 얼굴 |

공통 네거티브 프롬프트:
```
text, letters, numbers, logo, watermark, background, background circle, square panel, frame ring, border box, shadow on ground, photo, realistic, 3d render, blurry, busy background, gradient background
```

## 2. 스타일 문구 (모든 프롬프트 앞에 붙인다)

```
game UI icon, flat vector-like pixel-friendly style, bold black outline, warm gold highlights, violet purple accents, single centered object, transparent background PNG, no text, no background, no circle behind it,
```

## 3. 스킬 아이콘 (4개)

| 파일 | 스킬 (단축키) | 그릴 것 | 프롬프트 (스타일 문구 뒤에 붙인다) |
|---|---|---|---|
| `icon_dash.png` | 대시 (Shift) | 빠르게 달리는 부츠 · 뒤로 남는 바람 선 | `swift dash boot with speed lines trailing behind, gold and violet` |
| `icon_find_same.png` | 같은 아이템 찾기 (1) | 돋보기 · 반짝이는 같은 물건 | `magnifying glass over two matching gem items, a sparkle on the match, gold and violet` |
| `icon_pickup_skill.png` | 자동 줍기 (2) | 끌어당기는 자석 손 · 떨어지는 물건 | `open hand drawing small items toward it with a gold glow, gold and violet` |
| `icon_shelf_sort.png` | 자동 정리 (3) | 선반 칸에 가지런히 쌓이는 상자 | `small shelf with neatly stacked boxes and a gold sparkle, gold and violet` |

## 4. 저장

- 저장 위치: `art/ui/skill_screen/` (대시 · 같이 찾기 · 자동 줍기) 와 `art/ui/magic_icon/` (자동 정리) 에 두는 것은 이미 있는 그림을 쓴 목업 기준이다. 새 그림은 `art/ui/active_skill/` 에 두고 코드 경로를 바꾼다.
- 파일 이름은 위 표와 같게 한다.
- 그림을 받으면 `skill_icon.gd` 대신 PNG 를 불러오도록 `active_skill_slot.gd` 를 고친다 (칸 크기 41 px 고정).
