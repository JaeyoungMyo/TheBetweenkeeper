# 던전 진행 바 테마 틀 (던전 1 ~ 10, 2026-12-08)

화면 아래 던전 진행 바 (`scripts/ui_dungeon/dungeon_progress_bar.gd`) 의 틀 그림. 던전 번호마다 다른 테마 틀을 쓰고, 틀 가운데 어두운 판 안에 게임이 글자 (던전 N · 단계 · 쓰러짐 / 바닥) 와 전투 칸 막대를 그린다.

- 원본 시트: `source/dungeon_bars_sheet.png` (사용자 제공, 1224x1285, 10줄). 아직 다듬는 중인 그림이다 (하다 만 것).
- 잘라 쓴 그림: `bar_01.png` ~ `bar_10.png` (투명 배경 그대로, 가장자리 여백만 자름). 가운데 판 자리는 코드의 `THEME_INNER` (그림 픽셀 좌표) 에 적었다. 그림을 바꾸면 이 값도 다시 잰다.
- 게임에서는 960x94 자리 (화면 (160, 626)) 에 비율을 유지해 그린다.

## 공통 조건 (모든 그림)

- **배경 없이 (투명 배경) PNG** 로 만든다. 배경 색 · 바닥 그림자 · 배경 장면을 넣지 않는다.
- 글자 · 숫자 · 칸 막대를 넣지 않는다 (게임이 그린다).
- 가로로 긴 틀 (약 1000x105, 가로:세로 약 9.5:1). 가운데는 **비어 있는 어두운 둥근 판** (틀 폭의 약 60%, 높이의 약 60%) 이고, 장식은 왼쪽 · 오른쪽 끝 (각각 폭의 약 20%) 에만 둔다. 판 위로 장식이 넘어오지 않게 한다 (글자 자리).
- 그림체: 귀여운 판타지 2D, 굵은 검은 외곽선, 픽셀 아트 느낌.

## 던전별 테마

| 던전 | 파일 | 테마 | 판 색 |
|---|---|---|---|
| 1 | `bar_01.png` | 풀밭 · 나무 울타리 · 흰 꽃 | 갈색 |
| 2 | `bar_02.png` | 노란 꽃밭 · 울타리 · 바위 | 올리브 |
| 3 | `bar_03.png` | 숲 · 큰 나무 · 덩굴 · 빨간 버섯 | 짙은 초록 |
| 4 | `bar_04.png` | 광산 · 나무 지지대 · 레일 · 금 수정 · 등불 | 짙은 갈색 |
| 5 | `bar_05.png` | 돌 유적 · 기둥 · 푸른 빛 문 | 남색 |
| 6 | `bar_06.png` | 얼음 동굴 · 푸른 수정 · 고드름 | 짙은 파랑 |
| 7 | `bar_07.png` | 사막 협곡 · 붉은 바위 · 뼈 | 적갈색 |
| 8 | `bar_08.png` | 화산 · 용암 · 주황 수정 | 검붉은 갈색 |
| 9 | `bar_09.png` | 어둠의 성 · 가시 · 붉은 비늘 | 짙은 보라 |
| 10 | `bar_10.png` | 마법 탑 · 보라 수정 · 수정구 · 금 장식 | 보라 |

## 프롬프트 (한 장씩)

```
long horizontal game UI progress bar frame, [THEME] decorations only at the left and right ends,
empty dark rounded inner panel in the middle ([PANEL COLOR]), thin glowing rim around the panel,
cute fantasy 2D, pixel-art feel, thick black outline, no text, no numbers,
transparent background PNG, no background, no shadow, no scenery
```
- `[THEME]` 과 `[PANEL COLOR]` 는 위 표에서 바꿔 넣는다.
