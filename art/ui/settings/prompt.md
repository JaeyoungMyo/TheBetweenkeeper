# 설정창 그림 프롬프트 (SET-10)

지금 설정창은 그림 없이 어두운 반투명 배경과 기본 탭으로 그린다. 아래 그림이 생기면 `scripts/ui/settings_panel.gd` 에서 StyleBoxTexture (9-슬라이스) 로 바꿔 끼운다.
색감은 메인 메뉴 버튼 (`art/ui/menu_button/prompt.md`) · 로고와 같게 (금색 · 보라 · 검은 외곽선, 반짝이는 광택).

| 파일 (제안) | 크기 | 용도 |
|-------------|------|------|
| `settings_panel_bg.png` | 960x600, 모서리 32px 9-슬라이스 | 설정창 본문 판 |
| `tab_normal.png` · `tab_selected.png` | 160x44, 모서리 14px | 탭 (그래픽 · 사운드 · 키보드 · 언어) |
| `key_cap.png` · `key_cap_waiting.png` | 200x36, 모서리 10px | 키 재지정 버튼 (기본 · 키 입력 대기) |
| `slider_track.png` · `slider_grabber.png` | 360x12 · 28x28 | 음량 슬라이더 |
| `checkbox_off.png` · `checkbox_on.png` | 28x28 | 전체 화면 · VSync 체크 |
| `icon_graphics.png` · `icon_sound.png` · `icon_keyboard.png` · `icon_language.png` | 32x32 | 탭 아이콘 (선택) |

## 1. 설정창 본문 판

```
game UI panel background, large rounded rectangle, dark deep purple translucent glass,
thin gold inner border, thick black outline, subtle corner ornaments, flat empty center for content,
clean vector-like style, transparent background, no text, no icon
```

## 2. 탭 (일반 · 선택)

```
game UI tab button, rounded top corners only, dark purple with thin gold border, black outline,
flat empty center, transparent background, no text
```
선택 상태: `same tab but brighter purple, warm gold glowing top edge, soft golden glow`

## 3. 키 버튼 (기본 · 입력 대기)

```
game UI keyboard key cap, small rounded rectangle, dark slate purple, thin gold rim, black outline,
slight 3d bevel, flat empty center for a key name, transparent background, no text
```
입력 대기 상태: `same key cap glowing amber, pulsing gold outline`

## 4. 음량 슬라이더

```
game UI slider track, thin horizontal rounded bar, dark purple groove with gold edges, black outline,
transparent background, no text
```
```
game UI slider knob, small round gem, glowing violet crystal set in gold ring, black outline,
transparent background
```

## 5. 체크박스 (꺼짐 · 켜짐)

```
game UI checkbox, small rounded square, dark purple with gold border, black outline, empty,
transparent background
```
켜짐: `same checkbox with a bright gold check mark`

## 6. 탭 아이콘 (선택)

```
small flat game icon, gold and purple palette, black outline, transparent background, single object:
(graphics) a monitor with sparkle / (sound) a speaker with waves / (keyboard) a key cap / (language) a speech bubble with a globe
```

네거티브 프롬프트:
```
text, letters, logo, watermark, photo, realistic, 3d render, busy pattern in center, people, background scenery
```
