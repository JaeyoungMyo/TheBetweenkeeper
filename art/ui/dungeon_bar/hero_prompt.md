# 던전 진행 바 용사 (걷기 · 쓰러짐) 프롬프트 (2026-12-10)

던전 진행 바 (`scripts/ui_dungeon/dungeon_progress_bar.gd`) 의 칸 막대 위를 걷는 작은 용사 그림이다. 지금은 코드로 그린 임시 모양 (`_draw_hero`) 이라, 이 그림이 들어오면 그 함수 대신 스프라이트를 쓰도록 코드를 바꾼다.

- 전투 중에는 걷고 (걷기 프레임 4장을 번갈아 보임), 요청 중 · 정비 · 수면 · 마을에서는 서 있고 (걷기 1번 프레임), 긴급 요청에 실패하면 1.2초 동안 쓰러진 모양 (쓰러짐 1장)을 보인다.
- 게임에서의 크기: 키 약 22px (칸 막대 위). 원본은 키 64px 기준으로 만들고 게임이 줄인다.
- 용사 복장과 얼굴은 `art/main_bg` · 화면의 용사 (`art/storage/` 의 플레이어 그림) 와 맞춘다. 있으면 그 그림을 참고 이미지로 같이 준다.

## 공통 조건 (모든 그림)

- **배경 없이 (투명 배경) PNG** 로 만든다. 배경 색 · 바닥 그림자 · 배경 장면을 넣지 않는다.
- 글자 · 숫자 · 칸 막대 · 장식 테두리를 넣지 않는다.
- 캐릭터는 **옆모습 (오른쪽을 본다)**, 정면 직교 2D. 원근 · 등각 3D 금지.
- 그림체: 귀여운 판타지 2D, 굵은 검은 외곽선, 픽셀 아트 느낌 (게임 화면과 같은 결).
- 모든 프레임은 **같은 캔버스 크기 (64 x 64)**, 발끝이 같은 높이 (캔버스 아래에서 4px 위) 에 있어야 걸을 때 흔들리지 않는다.

## 1. 걷기 시트 (4프레임, 가로 한 줄)

시트 크기 256 x 64, 프레임 순서: 왼발 앞 → 모음 → 오른발 앞 → 모음.

```
cute fantasy 2D adventurer hero, side view facing right, walking cycle sprite sheet, 4 frames in one horizontal row,
each frame 64x64, same size and same ground line, left leg forward, legs together, right leg forward, legs together,
small chunky proportions, thick black outline, pixel-art feel, simple brown tunic and green cap, short sword on the back,
flat 2D, no 3D, no perspective, no isometric,
transparent background PNG, no background, no shadow on the ground, no text, no numbers, no bars, no scenery
```

## 2. 쓰러짐 (1프레임)

긴급 요청에 실패해 쓰러진 모습. 옆으로 누워 발을 뻗은 자세, 가슴이 살짝 들썩인 느낌 (죽은 것처럼 그리지 않는다, 게임 오버 아님).

크기 64 x 64, 발끝 · 머리 방향은 1번과 같다 (오른쪽을 본다).

```
cute fantasy 2D adventurer hero lying down on its side, face right, dizzy stars circling above head, knocked out but not dead,
same 64x64 canvas and same ground line as the walking frames, thick black outline, pixel-art feel,
flat 2D, no 3D, no perspective,
transparent background PNG, no background, no shadow on the ground, no text, no numbers, no bars, no scenery
```

## 파일 이름 (넣을 자리)

| 그림 | 파일 |
|---|---|
| 걷기 시트 (256 x 64) | `art/ui/dungeon_bar/hero_walk_sheet.png` |
| 쓰러짐 (64 x 64) | `art/ui/dungeon_bar/hero_faint.png` |

넣은 뒤에는 코드 (`_draw_hero`) 를 그림으로 바꾸는 작업이 한 번 필요하다. 알려 주면 그 작업을 한다.
