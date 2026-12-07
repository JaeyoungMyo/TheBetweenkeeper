# 던전 진행 바 배경 프롬프트 (던전 1 ~ 10)

화면 아래쪽 던전 진행 바의 **배경 띠**만 그림으로 만든다. 글자 (던전 이름, 전투 단계, 쓰러짐 · 바닥 수), 진행 칸 (빈 칸 · 채움 막대) 은 **코드가 그린다**. 그림에는 글자와 막대를 넣지 않는다.

이 문서는 그림 생성용 프롬프트다. 그림은 이 문서를 보고 따로 만든다 (코드로 그린 임시 그림은 없다). 던전 번호별로 아래 프롬프트를 쓴다.

## 1. 크기와 자리

| 항목 | 값 |
|---|---|
| 실제 자리 (화면 1280x720 기준) | 가로 680 · 세로 64, 위치 (300, 648) |
| 그림 크기 (2배, 저장 기준) | **1360 x 128 PNG** (모든 던전 동일. 코드 자리와 맞추기 위해 고정) |
| 그림 방식 | 투명 배경 PNG (그림 바깥은 완전 투명) |

영역 나눔 (그림 픽셀, 가로 기준):

| 영역 | x 범위 | 내용 |
|---|---|---|
| 왼쪽 장식 | 0 ~ 250 | 테두리 장식, 세움 (던전마다 다름) |
| 가운데 판 | 250 ~ 1110 | 어두운 판 (글자 자리). 불투명도 약 85%, 아래 쪽 막대 줄 (y 88 ~ 116) 은 조금 더 어둡게 |
| 오른쪽 장식 | 1110 ~ 1360 | 테두리 장식, 세움 (던전마다 다름) |

- 가운데 판은 **위 y 8 ~ 120 사이** 에 둥근 모서리의 판으로 그린다. 판 밖 (장식 쪽) 은 장식이 넘어가도 된다.
- 글자는 판 위 왼쪽 (던전 이름), 가운데 (전투 단계), 오른쪽 (쓰러짐 · 바닥) 에 코드가 올린다. 그림에 이 자리를 가리는 큰 물건을 두지 않는다.
- 막대는 판 아래쪽 (y 88 ~ 116) 에 코드가 그린다. 막대 밑이 어두워야 밝은 막대가 보인다.

## 1-1. 수정 (2026-12-08): 실제 진행 바 크기와 맞지 않음

위 1절의 영역 나눔은 **글자가 들어갈 자리를 빼고** 정했다. 실제 진행 바 (680x64) 에서는 제목 (왼쪽), 단계 (가운데), 쓰러짐 · 바닥 (오른쪽) 글자가 가로 전체를 쓰므로, 판은 가로 약 600px (1x) 이상이어야 한다. 그러면 2배 그림에서 판 바깥 장식은 양쪽 40px (1x) 씩만 남는다. 장식이 이 폭에 들어가지 않으면 글자와 겹친다.

따라서 둘 중 하나를 고른다.
- **(권장) 진행 바를 키운다**: 가로 1200px 이상, 세로 96px 이상으로 바꾸고, 그림도 그 크기 (또는 2배) 로 다시 그린다. 장식 폭은 위 3절 표를 그대로 쓴다.
- 진행 바는 그대로 두고 장식을 40px 안쪽으로 줄인다: 장식이 거의 없어져 던전별 차이가 판 색과 막대 색 정도만 남는다.

## 2. 공통 스타일

- 2D 플랫 픽셀풍 일러스트, 굵은 외곽선, 밝은 하이라이트 (게임 UI 톤).
- 가운데 판은 테두리가 있고 안쪽은 어둡고 살짝 질감 있는 면 (돌, 나무, 얼음, 용암, 마법 금속 중 하나).
- 장식은 좌우 대칭이 아니어도 되지만 무게가 비슷하게 맞는다.
- 던전마다 **판의 강조색 하나** 를 정한다. 막대 색은 이 강조색을 코드가 쓴다.
- 배경 장면 (하늘, 풍경 전체) 은 넣지 않는다. 띠 모양 장식만 있다.
- 배경 없이 (투명 배경) PNG 로 만든다. 판 바깥에 배경 색, 바닥 그림자, 배경 장면을 넣지 않는다.

공통 negative: text, letters, numbers, logo, watermark, signature, background scene, sky, ground shadow, photo, realistic, 3d render, blurry, busy center, bright center, white border, frame outside the banner

## 3. 던전별 사이즈와 느낌

장식 크기 (좌우 장식이 차지하는 폭) 는 던전이 깊을수록 커지고, 판 테두리 장식의 밀도도 같이 늘어난다. 판 크기는 모두 같다.

| 던전 | 이름 | 장식 폭 (좌 · 우) | 장식 높이 | 강조색 (막대) | 느낌 |
|---|---|---|---|---|---|
| 1 | 마을 앞 | 각 180 | 낮음 (판 높이의 60%) | 연두 `#8BC34A` | 밝은 낮, 나무 울타리와 작은 나무 간판. 장식은 적게, 흙색 판. 가장 소박하다 |
| 2 | 초원 길 | 각 190 | 낮음 (60%) | 노랑 `#FFD54F` | 들판, 풀잎 가장자리, 작은 꽃과 돌담 한두 개. 밝고 가볍다 |
| 3 | 어두운 숲 | 각 210 | 중간 (75%) | 초록 `#7CB342` | 큰 나무 한 그루 (왼쪽), 버섯 (오른쪽), 덩굴이 판 위를 감싼다. 짙은 녹색 판 |
| 4 | 오래된 광산 | 각 220 | 중간 (75%) | 호박 `#FFB300` | 나무 지지대 갱도 틀, 레일 조각, 금색 광석 점. 갈색 · 회색 판 |
| 5 | 고대 유적 | 각 240 | 중간 (80%) | 하늘 `#4FC3F7` | 돌기둥과 푸른 빛이 나는 석조 문 (왼쪽), 무너진 돌 (오른쪽). 푸른 회색 판 |
| 6 | 얼음 동굴 | 각 250 | 높음 (90%) | 하늘색 `#81D4FA` | 파란 얼음 결정 무리 (양쪽), 위쪽 서리 테두리. 맑은 청색 판 |
| 7 | 황야 협곡 | 각 260 | 높음 (90%) | 주황 `#FF8A65` | 붉은 바위 절벽, 마른 풀, 모래 바람 줄. 흙과 붉은 갈색 판. 거칠고 건조하다 |
| 8 | 용암 골짜기 | 각 280 | 높음 (95%) | 주황 `#FF7043` | 화산 봉우리와 흘러내리는 용암 줄기. 검은 바위 판에 주황 금 테두리 |
| 9 | 마왕성 입구 | 각 300 | 아주 높음 (100%) | 보라 `#B388FF` | 검은 쇠 성문 틀 (왼쪽), 붉은 가시 장식 (오른쪽), 보라 안개 가장자리. 어둡고 무겁다. 해골 · 피 묘사는 넣지 않는다 |
| 10 | 마왕성 | 각 320 | 아주 높음 (100%) | 금보라 `#D1A3FF` | 마법 탑과 발광 구슬 (양쪽), 보라 마법 결정, 금색 테두리. 가장 화려하고 밝은 장식 |

- 장식 폭은 **각 쪽 최대 폭** 이다. 장식이 판 안쪽으로 조금 들어가도 되지만 가운데 글자 자리 (250 ~ 1110) 는 넘지 않는다.
- 판 색: 1~2 는 흙 · 나무 톤, 3~4 는 짙은 녹색 · 갈색, 5~6 은 푸른 회색 · 청색, 7~8 은 붉은 갈색 · 검정 (용암 주황), 9~10 은 검정 · 짙은 보라.

## 4. 던전별 프롬프트

공통 조건 (모든 던전에 붙인다):

> game UI progress bar banner, horizontal wide strip, 2D flat pixel-friendly style, bold black outline, transparent background PNG, no background color, no ground shadow, no background scene, no text, no letters, no numbers, dark center panel for readable text, decorative ornaments only on left and right ends, empty center

### 던전 1 · 마을 앞
> [공통 조건], small wooden fence posts and a little wooden signboard at both ends, soft green and brown wood tones, warm daylight feel, very simple, light decoration, center panel brown wood plank

### 던전 2 · 초원 길
> [공통 조건], grass blades and small wildflowers along both ends, a low stone wall piece on the right, bright yellow-green palette, light and airy, center panel dark olive

### 던전 3 · 어두운 숲
> [공통 조건], a large twisted tree on the left and a red spotted mushroom on the right, ivy and vines wrapping over the top edge, dark green center panel, moody but readable

### 던전 4 · 오래된 광산
> [공통 조건], wooden mine support beams at both ends, a small rail track piece, gold ore crystal chunks on the left, brown and grey center panel, warm amber accents

### 던전 5 · 고대 유적
> [공통 조건], two carved stone pillars on the left, a glowing blue stone door arch on the left, broken stone blocks on the right, blue-grey center panel, ancient ruin feel

### 던전 6 · 얼음 동굴
> [공통 조건], clusters of pale blue ice crystals at both ends, frost and snow along the top edge, light blue center panel, cold bright feel

### 던전 7 · 황야 협곡
> [공통 조건], red sandstone rock spires at both ends, dry grass tufts, a swirl of dust wind lines at the bottom edge, rust-red and sand brown center panel, rough and dry

### 던전 8 · 용암 골짜기
> [공통 조건], a volcano peak with glowing orange lava flow on the left, glowing crystal rocks with fire on the right, black stone center panel with orange gold border, hot and dangerous

### 던전 9 · 마왕성 입구
> [공통 조건], a heavy black iron gate frame on the left, red thorn decoration on the right, purple mist along the edges, very dark center panel with thin purple glow line, ominous and heavy. No skulls, no blood

### 던전 10 · 마왕성
> [공통 조건], a purple magic tower and a glowing magic orb on a gold stand at both ends, purple magic crystals, gold trim border, the most ornate banner, dark purple center panel with a bright gold edge

## 5. 저장과 적용

- 파일 이름: `art/dungeon_bar/bg_dungeon_01.png` ~ `bg_dungeon_10.png` (1360 x 128, 투명 배경).
- 적용 전 확인: 투명 배경 (판 바깥 알파 0), 가운데 판에 글자 (흰색) 가 읽히는지, 20 px 로 줄여도 던전마다 구분되는지, 1x (680 x 64) 로 줄였을 때 장식이 판을 가리지 않는지.
- 코드 연결 (나중에): 던전 번호로 배경 그림을 고르고, 막대 색을 위 표의 강조색으로 칠한다. 글자와 막대는 코드가 그린다.
