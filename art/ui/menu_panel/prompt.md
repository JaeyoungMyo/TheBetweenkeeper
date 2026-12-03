# 메인 메뉴 패널 배경 프롬프트

메뉴 버튼 (`art/ui/menu_button/`) 과 로고 (`art/ui/title_logo.png`) 와 같은 색감 (보라 · 금색 · 검은 외곽선) 으로 맞춘다. 버튼 묶음 뒤에 깔리는 큰 패널이다.

## 이미지 생성용 프롬프트 (영문)

```
game UI panel background, large rounded rectangle, deep purple glossy inner area with a subtle
dark-to-purple vertical gradient, thin gold inner border and a thicker dark outline, small gold corner
ornaments (fleur-de-lis or diamond motif) at the four corners, soft inner glow, flat calm center,
clean vector-like style, transparent outside the rounded corners, no text, no icon, no buttons
```

네거티브 프롬프트 (지원하는 도구에서 사용):
```
text, letters, logo, watermark, photo, realistic, 3d render, busy pattern in center,
people, scenery, bright white, noise
```

## 조건 (게임 쪽 요구사항)

- 형식: PNG, 바깥은 투명 (둥근 모서리 바깥 알파 0)
- 크기: 가로 420 x 세로 360 기준. 9-슬라이스 (모서리 40px 여백) 로 늘린다
- 중앙은 어둡고 평평하게 (버튼이 올라간다). 장식은 네 모서리와 테두리에만
- 금색 테두리 두께는 2~3px 정도로 얇게 (버튼의 금색 테두리와 맞춘다)

## 저장

- 완성 파일: `art/ui/menu_panel/panel.png`
- 원본 (여러 후보) 은 `art/ui/menu_panel/source/` 에 보관
