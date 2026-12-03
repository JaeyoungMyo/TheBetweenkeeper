# 메인 메뉴 버튼 프롬프트

로고 (`art/ui/title_logo.png`) 와 같은 색감 (금색 · 보라 · 검은 외곽선, 반짝이는 광택) 으로 맞춘다.

## 1. 기본 상태 (일반 버튼)

```
game UI button background, rounded rectangle, glossy deep purple gradient with a thin gold inner border,
thick black outline, subtle sparkle highlight on the top edge, flat empty center for text,
clean vector-like style, transparent background, no text, no icon, wide horizontal button shape
```

## 2. 선택 상태 (키보드로 고른 버튼)

```
game UI button background, same design as a rounded purple button but brighter: warm gold glowing border,
soft golden glow around the edge, slightly lighter purple gradient, black outline,
transparent background, no text, no icon, wide horizontal button shape
```

## 3. 비활성 상태 (예: 이어하기 - 저장 없음)

```
game UI button background, desaturated grey-purple rounded rectangle, dim thin border, no glow,
no sparkle, flat dark center, transparent background, no text, no icon, wide horizontal button shape
```

네거티브 프롬프트 (지원하는 도구에서 사용):
```
text, letters, logo, watermark, photo, realistic, 3d render, busy pattern in center, people, background scenery
```

## 조건 (게임 쪽 요구사항)

- 형식: PNG, 배경 투명 (알파 채널 있음)
- 크기: 가로 280 x 세로 48 기준. 큰 해상도로 만들고 9-슬라이스 (모서리 16px 여백) 로 늘린다
- 중앙은 비워 둔다 (글자는 게임에서 그린다)
- 3종은 같은 모양에 색만 다르게 한다 (크기와 모서리 위치가 같아야 전환이 자연스럽다)

## 저장

- 일반: `art/ui/menu_button/normal.png`
- 선택: `art/ui/menu_button/focus.png`
- 비활성: `art/ui/menu_button/disabled.png`
- 원본 (여러 후보) 은 `art/ui/menu_button/source/` 에 보관
