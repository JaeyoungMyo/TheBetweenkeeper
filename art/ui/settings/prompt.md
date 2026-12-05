# 설정창 그림 프롬프트 (최종판 v3 기준, 2026-12-05)

설정창 v3 (`scripts/ui/settings_panel.gd`) 화면에 맞춘 그림 목록이다. 지금은 그림 없이 Godot 기본 모양 + 색으로 그리고 있으며, 그림이 생기면 각 컨트롤의 StyleBoxTexture (9-슬라이스) 나 아이콘으로 바꿔 끼운다.
색감은 메인 메뉴 버튼 (`art/ui/menu_button/prompt.md`) · 로고와 같다: 금색 · 보라 · 검은 외곽선, 반짝이는 광택. 배경은 모두 투명, 글자 없음.

## 이미 있는 그림 (새로 만들 필요 없음)

- 하단 버튼 (기본값으로 · 취소 · 적용), 닫기 확인 버튼 (적용 후 닫기 · 버리고 닫기 · 돌아가기): `art/ui/menu_button/normal · focus · disabled.png` 를 그대로 쓴다. "적용" 은 금색 글자로만 구분한다.

## 새로 필요한 그림

| # | 파일 | 크기 (9-슬라이스 모서리) | 쓰는 곳 | 지금 모양 |
|---|------|------|---------|-----------|
| 1 | `settings_panel_bg.png` | 1176x540 (32px) | 탭 내용 판 (TabContainer panel) | 짙은 회색 사각형 |
| 2 | `tab_normal.png` · `tab_selected.png` · `tab_hover.png` | 120x40 (14px, 위 모서리만 둥글게) | 탭 4개 (그래픽 · 사운드 · 키보드 · 언어) | 기본 탭 |
| 3 | `key_cap_normal.png` · `key_cap_focus.png` · `key_cap_waiting.png` | 260x30 (10px) | 키보드 탭 키 버튼. waiting = 키 입력 대기 | 회색 / 흰 테두리 / 호박색 (#BF7A1F, 테두리 #FFD966) |
| 4 | `checkbox_off.png` · `checkbox_on.png` · `checkbox_focus.png` | 32x32 | 전체 화면 · 수직 동기화 체크 | 기본 체크 상자 |
| 5 | `dropdown_bg.png` · `dropdown_focus.png` · `dropdown_disabled.png` | 180x36 (10px) | 창 크기 · 최대 FPS · 표시 언어 (OptionButton). disabled = 전체 화면일 때 창 크기 | 기본 드롭다운 |
| 6 | `dropdown_arrow.png` | 16x16 | 드롭다운 오른쪽 화살표 | 기본 화살표 |
| 7 | `dropdown_popup_bg.png` | 200x120 (10px) | 드롭다운을 펼친 목록 판 | 기본 팝업 |
| 8 | `slider_track.png` · `slider_fill.png` · `slider_grabber.png` · `slider_grabber_focus.png` | 420x12 (6px) · 420x12 (6px) · 28x28 · 28x28 | 전체 · 배경음 · 효과음 음량 | 회색 막대 + 흰 원 |
| 9 | `dirty_dot.png` | 16x16 | "● 적용하지 않은 변경 있음" 앞 점 | 글자 ● (주황) |
| 10 | `icon_graphics.png` · `icon_sound.png` · `icon_keyboard.png` · `icon_language.png` | 24x24 | 탭 제목 왼쪽 아이콘 (선택) | 없음 |
| 11 | `lock_icon.png` | 16x16 | "바꿀 수 없는 키" 제목 옆 (선택) | 없음 |

## 1. 탭 내용 판

```
game UI panel background, large rounded rectangle, dark deep purple translucent glass,
thin gold inner border, thick black outline, subtle small corner ornaments, flat empty center for content,
clean vector-like style, transparent background, no text, no icon
```

## 2. 탭 (일반 · 선택 · 마우스 올림)

```
game UI tab button, rounded top corners only, flat bottom edge, dark purple with thin gold border,
black outline, flat empty center, transparent background, no text
```
- 선택: `same tab but brighter purple, warm gold glowing top edge, soft golden glow, connects seamlessly to the panel below`
- 마우스 올림: `same tab slightly lighter purple, thin gold border, no glow`

## 3. 키 버튼 (일반 · 포커스 · 입력 대기)

```
game UI keyboard key cap, wide rounded rectangle, dark slate purple, thin gold rim, black outline,
slight 3d bevel, flat empty center for a key name, transparent background, no text
```
- 포커스: `same key cap with bright gold outline and soft gold glow`
- 입력 대기: `same key cap glowing warm amber orange, bright yellow-gold outline, pulsing glow`

## 4. 체크 상자 (꺼짐 · 켜짐 · 포커스)

```
game UI checkbox, small rounded square, dark purple inside, gold border, black outline, empty,
transparent background
```
- 켜짐: `same checkbox with a bold bright gold check mark`
- 포커스: `same checkbox with soft gold glow around the border`

## 5 · 6 · 7. 드롭다운 (본체 · 화살표 · 펼친 목록)

```
game UI dropdown field, rounded rectangle, dark purple with thin gold border, black outline,
flat empty area on the left for text, small space on the right for an arrow, transparent background, no text
```
- 포커스: `same dropdown field with bright gold outline and soft glow`
- 비활성: `same dropdown field desaturated grey-purple, dim border, no glow`
- 화살표: `small downward chevron arrow, gold with black outline, transparent background`
- 펼친 목록: `game UI dropdown list panel, rounded rectangle, dark purple glass, gold thin border, black outline, empty, transparent background`

## 8. 음량 슬라이더 (막대 · 채운 부분 · 손잡이)

```
game UI slider track, thin horizontal rounded bar, dark purple groove with thin gold edges, black outline,
transparent background, no text
```
- 채운 부분: `same thin bar filled with glowing violet-to-gold gradient`
- 손잡이: `game UI slider knob, small round violet crystal gem set in a gold ring, black outline, transparent background`
- 손잡이 포커스: `same knob with bright gold glow`

## 9. 적용하지 않은 변경 점

```
small glowing amber orange dot with gold rim, black outline, transparent background
```

## 10. 탭 아이콘 (선택)

```
small flat game icon, gold and purple palette, black outline, transparent background, single object:
(graphics) a monitor with a sparkle / (sound) a speaker with sound waves / (keyboard) a key cap / (language) a speech bubble with a globe
```

## 11. 자물쇠 아이콘 (선택)

```
small flat padlock icon, muted gold and grey-purple, black outline, transparent background
```

네거티브 프롬프트 (모든 그림 공통):
```
text, letters, logo, watermark, photo, realistic, 3d render, busy pattern in center, people, background scenery
```
