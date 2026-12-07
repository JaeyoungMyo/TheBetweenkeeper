# 던전 진행 바 배경 프롬프트 (던전 1 ~ 10, 개정 2026-12-07)

화면 아래쪽 던전 진행 바의 **배경 띠**만 그림으로 만든다. 글자 (던전 이름, 전투 단계, 쓰러짐 · 바닥 수), 칸 막대 (빈 칸 · 채움) 는 **코드가 그린다**. 그림에는 글자와 막대를 넣지 않는다.

이 문서를 보고 그림 10장을 같은 규격으로 만든다. 규격이 맞지 않으면 쓰지 않는다. 이전 그림 (1x 680px 기준) 은 이 규격으로 대체한다.

## 1. 규격 (모든 던전 공통)

| 항목 | 값 |
|---|---|
| 파일 | `art/dungeon_bar/bg_dungeon_01.png` ~ `bg_dungeon_10.png` |
| 그림 크기 | **1360 x 128 PNG** (고정) |
| 배경 | **배경 없이 (투명 배경) PNG**. 판 바깥은 알파 0. 배경 색, 바닥 그림자, 배경 장면 없음 |
| 화면 표시 | 가로 1280, 세로 120 (코드가 그 크기로 늘려 그린다. 장식 배율은 코드가 맞춘다) |

### 영역 (그림 픽셀 좌표)

| 영역 | x 범위 | y 범위 | 내용 |
|---|---|---|---|
| 장식 전체 (투명하지 않은 부분) | 180 ~ 1180 (폭 **1000 고정**) | 0 ~ 128 | 좌우 장식과 위아래 테두리. 던전마다 모양은 다르지만 전체 폭은 같다 |
| 가운데 판 (글자 자리) | 400 ~ 960 (폭 560) | 24 ~ 104 (높이 80) | 어두운 면. 글자와 막대가 여기에 올라간다. 장식이 들어오면 안 된다 |
| 글자 줄 위 영역 | 380 ~ 980 | 0 ~ 24 | 판 위쪽 테두리 (얇게). 장식 금지. 글자와 겹치는 잎, 덩굴, 꽃을 두지 않는다 |
| 막대 아래 영역 | 380 ~ 980 | 100 ~ 128 | 판 아래 테두리. 장식 금지 |

- 장식은 **좌우 끝 (x 180 ~ 400, x 960 ~ 1180)** 에만 둔다. 판 위아래 테두리 띠 (얇은 선) 는 가운데까지 이어도 된다.
- 판 안쪽은 **단색에 가까운 어두운 면** (질감은 아주 약하게). 밝은 물체, 흰 선, 큰 무늬 금지. 흰 글자가 읽혀야 한다.
- 판 안에 자체 칸 막대 (트랙 선) 를 그리지 않는다. 막대는 코드가 y 약 72 ~ 88 에 그린다.

## 2. 공통 스타일

- 2D 플랫 일러스트, 굵은 검은 외곽선, 밝은 하이라이트 (게임 UI 톤).
- 장식은 좌우가 완전히 대칭일 필요는 없지만 **무게가 비슷하게** 맞는다 (한쪽만 크게 쏠리지 않게).
- 던전마다 **강조색 하나** 를 정한다 (아래 3절). 코드가 막대 색으로 쓰므로, 그림의 판 안에는 강조색을 넓게 칠하지 않는다 (테두리 선에만 쓴다).
- 배경 장면 (하늘, 풍경, 땅) 은 넣지 않는다. 띠 모양 장식만 있다.

공통 negative (모든 던전에 붙인다):
text, letters, numbers, logo, watermark, signature, background scene, sky, ground, ground shadow, drop shadow, photo, realistic, 3d render, blurry, busy center panel, bright center, white border, frame outside the banner, skull, blood

## 3. 던전별 느낌 (장식 모양은 같은 폭 1000 안에서 정한다)

| 던전 | 이름 | 강조색 (막대) | 판 색 | 장식 (좌 · 우) | 느낌 |
|---|---|---|---|---|---|
| 1 | 마을 앞 | 연두 `#8BC34A` | 흙 갈색 | 나무 울타리, 작은 나무 간판 | 밝고 소박하다. 장식은 가장 적다 |
| 2 | 초원 길 | 노랑 `#FFD54F` | 짙은 올리브 | 풀잎과 작은 꽃 (좌), 돌 몇 개 (우) | 가볍고 밝다 |
| 3 | 어두운 숲 | 초록 `#7CB342` | 짙은 녹색 | 큰 나무 (좌), 빨간 버섯 (우). 덩굴은 위 테두리에만 | 어둡지만 읽히게 |
| 4 | 오래된 광산 | 호박 `#FFB300` | 갈색 회색 | 나무 갱도 지지대 (좌), 금 광석 (좌 하단), 등불 (우) | 따뜻한 호박 빛 |
| 5 | 고대 유적 | 하늘 `#4FC3F7` | 푸른 회색 | 돌기둥과 빛나는 푸른 석문 (좌), 무너진 돌 (우) | 오래된 유적 느낌 |
| 6 | 얼음 동굴 | 하늘색 `#81D4FA` | 맑은 청색 | 얼음 결정 무리 (양쪽), 위쪽 서리 테두리 | 차갑고 맑다 |
| 7 | 황야 협곡 | 주황 `#FF8A65` | 붉은 갈색 | 붉은 바위 첨탑 (양쪽), 마른 풀 | 거칠고 건조하다 |
| 8 | 용암 골짜기 | 주황 `#FF7043` | 검은 돌 | 화산과 용암 줄기 (좌), 불꽃 결정 (우). 판 테두리는 주황 금 | 뜨겁고 위험하다 |
| 9 | 마왕성 입구 | 보라 `#B388FF` | 검정 보라 | 검은 쇠 성문 틀 (좌), 붉은 가시 장식 (우), 보라 안개 가장자리 | 어둡고 무겁다 |
| 10 | 마왕성 | 금보라 `#D1A3FF` | 짙은 보라 | 마법 탑과 발광 구슬 (양쪽), 보라 결정, 금색 테두리 | 가장 화려하다 |

- 판 색은 위 표를 따른다. 같은 계열 (흙, 숲, 석조, 얼음, 화산, 마왕성) 은 서로 구분되는 명도 차이를 둔다.
- 1~10 중 어느 두 던전도 장식 모양이 똑같으면 안 된다.

## 4. 던전별 프롬프트

공통 조건 (모든 던전에 붙인다):

> game UI progress bar banner, horizontal wide strip, 2D flat style, bold black outline, transparent background PNG (no background color, no ground shadow, no background scene), no text, no letters, no numbers, ornaments only at the far left and far right ends, dark nearly flat center panel, empty center, 1360x128

### 던전 1 · 마을 앞
> [공통 조건], small wooden fence posts and a little wooden signboard at both ends, soft green grass and brown wood tones, warm daylight, simple and light decoration, center panel brown wood plank (flat, no drawn texture stripes)

### 던전 2 · 초원 길
> [공통 조건], grass blades and small wildflowers at the left end, a few grey stones at the right end, bright yellow-green edge highlights, center panel dark olive

### 던전 3 · 어두운 숲
> [공통 조건], a large twisted tree at the left end, a red spotted mushroom at the right end, ivy only along the top edge outside the panel, dark green center panel

### 던전 4 · 오래된 광산
> [공통 조건], wooden mine support beams at both ends, gold ore crystal chunks at the lower left, a hanging lantern at the right end, brown and grey center panel, warm amber edge accents

### 던전 5 · 고대 유적
> [공통 조건], two carved stone pillars and a glowing blue stone door arch at the left end, broken stone blocks at the right end, blue-grey center panel

### 던전 6 · 얼음 동굴
> [공통 조건], clusters of pale blue ice crystals at both ends, frost along the top edge only, clear blue center panel

### 던전 7 · 황야 협곡
> [공통 조건], red sandstone rock spires at both ends, dry grass tufts at the lower corners, rust-red and brown center panel

### 던전 8 · 용암 골짜기
> [공통 조건], a volcano with glowing orange lava flow at the left end, glowing fire crystals at the right end, black stone center panel with an orange gold border line

### 던전 9 · 마왕성 입구
> [공통 조건], a heavy black iron gate frame at the left end, red thorn decoration at the right end, purple mist at the far edges, very dark center panel with a thin purple top line

### 던전 10 · 마왕성
> [공통 조건], a purple magic tower and a glowing magic orb on a gold stand at both ends, purple magic crystals, gold trim border, dark purple center panel with a bright gold edge line

## 5. 확인 (저장 전)

1. 크기: 1360 x 128, PNG, 투명 배경 (판 바깥 알파 0).
2. 장식 폭: 투명하지 않은 부분의 가로 폭이 **1000 ± 10 px** 이어야 한다 (던전마다 같아야 한다). 세로는 128 이하.
3. 가운데 판 (x 400 ~ 960, y 24 ~ 104) 에 장식, 밝은 물체, 흰 선이 없다.
4. 글자 줄 위 (y 0 ~ 24, x 380 ~ 980) 와 막대 아래 (y 100 ~ 128, x 380 ~ 980) 에 장식이 없다.
5. 글자, 숫자, 로고, 워터마크가 없다.
6. 10장을 나란히 놓았을 때 장식 폭이 같아 보이고, 판 색과 장식 모양이 서로 구분된다.

확인은 코드에서도 한다: 던전 1 ~ 10 을 화면 캡처로 찍어 장식 폭이 925 ~ 945 px 안인지 본다 (1280 기준).

## 6. 코드 연결

- 던전 번호로 그림 파일을 고른다 (`DungeonTable.bar_background_path`).
- 장식 폭 맞춤은 코드가 한다 (`scripts/ui_dungeon/dungeon_progress_bar.gd` 의 `ART_WIDTH`). 그림마다 가로 폭을 따로 맞출 필요는 없다.
- 막대 색은 위 3절의 강조색을 쓴다. 현재 코드는 단계별 색 (전투 주황, 정비 파랑, 수면 보라 등) 을 쓰므로, 강조색을 쓰기로 하면 코드를 함께 바꾼다.
