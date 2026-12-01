# 게임 캐릭터 프롬프트: 뚱냥이 (등짐, 네발)

## 이미지 생성용 프롬프트 (영문, 이미지 AI 에 그대로 붙여넣기)

```
pixel art sprite sheet, chubby cat character, slightly round body, four legs, running on all fours,
wearing a large brown backpack strapped on its back with a bedroll on top, cute chibi proportions,
soft purple and brown palette, clean black outline, transparent background, no ground shadow,
3 columns by 4 rows, each cell the same size, columns = walk cycle frames (left, middle, right),
rows = facing down (toward viewer), facing side (left), facing up (away from viewer), facing side (right),
consistent scale and feet baseline across all frames, no text, no border
```

네거티브 프롬프트 (지원하는 도구에서 사용):
```
blurry, photo, realistic, 3d render, extra legs, two-legged, human, text, watermark, cropped feet, background
```

## 조건 (게임 쪽 요구사항)

- 형식: PNG, 배경 투명 (알파 채널 있음)
- 시트 배치: 3열 x 4행, 셀 크기 모두 동일 (현재 게임은 397x330 기준으로 동작)
- 행 순서: 0 = 아래 (정면), 1 = 옆 (왼쪽을 바라봄), 2 = 3/4 뒤 (미사용), 3 = 위 (뒷모습)
- 열 순서: 걷기 프레임 3장 (왼발 / 가운데 / 오른발)
- 발 기준: 모든 프레임에서 발 바닥 y 와 몸 중심 x 가 같아야 함 (흔들림 방지)
- 옆 방향은 왼쪽을 바라보는 그림 하나만 그리면 됨 (오른쪽은 게임에서 좌우 반전)

## 저장

- 완성 파일을 `art/cat_player/player_sheet.png` 로 저장
- 원본(배경 포함)은 `art/cat_player/source/` 에 보관
