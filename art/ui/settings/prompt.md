# 설정창 그림 프롬프트 (최종판 v3 기준, 2026-12-05)

설정창 v3 (`scripts/ui/settings_panel.gd`) 화면에 맞춘 그림 목록이다. 지금은 그림 없이 Godot 기본 모양 + 색으로 그리고 있으며, 그림이 생기면 각 컨트롤의 StyleBoxTexture (9-슬라이스) 나 아이콘으로 바꿔 끼운다.
색감은 메인 메뉴 버튼 (`art_source/ui/menu_button/prompt.md`) · 로고와 같다: 금색 · 보라 · 검은 외곽선, 반짝이는 광택. 배경은 모두 투명, 글자 없음.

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

## 적용 기록 (2026-12-06)

- 받은 시트 `source_sheet_v1.png` (1536x1024) 를 잘라 이 폴더의 PNG 로 넣었다. 시트 배경이 투명하지 않아, 검은 외곽선 바깥을 투명하게 지웠다.
- 빛나는 상태 (탭 선택, 키 포커스 · 입력 대기, 체크 포커스, 드롭다운 포커스, 손잡이 포커스) 는 외곽선이 검지 않아 같은 모양의 기본 상태 마스크를 빌려 잘랐다. 바깥 빛 번짐은 잘려 나간다.
- 슬라이더 채운 부분은 손잡이에 가려 있어 왼쪽 끝을 뒤집어 오른쪽 끝을 만들었다 (`slider_fill.png`).
- 체크된 채 포커스 (`checkbox_on_focus.png`) 는 시트에 없어 포커스 상자에 체크 표시를 합성했다.
- 원본 시트 크기는 화면보다 약 2배라 부품별로 0.22~0.55 배로 줄였다.

- 2차: 투명 시트 `source_sheet_v2.png` 로 모든 부품을 다시 잘랐다. 투명 부분 아래 숨은 초록 (0,250,0) 이 가장자리에 번지지 않게 despill 하고, premultiplied alpha 로 줄였다. 바깥 빛 번짐이 살아 있다. 판은 0.6 배 (503x246, 모서리 34px).
- 보충 시트 (2026-12-06 받음, `4a94a6db` 원본) 에서 잘라 넣었다: `dropdown_popup_highlight.png` (펼친 목록 선택 줄, 드롭다운 PopupMenu hover 로 적용), `checkbox_disabled_off/on.png`, `scrollbar_vertical.png`, `lock_icon_disabled.png`. 체크 비활성 · 스크롤바 · 회색 자물쇠는 아직 코드에 연결하지 않았다 (쓸 자리가 없음: 체크 상자는 비활성 상태가 없고, 목록은 짧아 스크롤바가 안 나온다, 제목 자물쇠는 금색 유지).
- 아직 없는 것: 비활성 탭, 탭 포커스 (보충 시트 아래쪽 탭 변형은 아이콘만 다르고 상태가 아니라서 넣지 않았다).

## 다음에 그리면 좋은 것 (시트에 없거나 부족한 것)

1. 투명 배경 PNG 로 부품별 파일 (지금은 배경 제거 때문에 테두리 바깥 빛 번짐이 없어진다)
2. 슬라이더 채운 부분만 따로 (손잡이 없이 양 끝이 둥근 막대)
3. 체크된 채 포커스 상자
4. 드롭다운 목록의 항목 강조 (마우스 올림 · 선택 줄)
5. 세로 스크롤바 (막대 · 손잡이) — 영어 등 글이 길어지면 필요
6. 비활성 체크 상자, 비활성 탭
7. 탭 포커스 (키보드로 탭에 포커스가 있을 때)
8. 키 버튼 마우스 올림 상태 (지금은 포커스 그림을 같이 쓴다)

## 적용 기록 (드롭다운 시트, 2026-12-06 · 2차)

- 받은 시트 두 장 (`e91ec1de` · `bdef9a23`, 둘 다 투명 배경 RGBA) 에서 드롭다운 부품을 잘라 넣었다.
- 본체: `dropdown_bg` (시트 A 왼쪽 위), `dropdown_focus` (시트 B 가운데, 빛 번짐 없는 것), `dropdown_disabled` (시트 A 회색).
- 펼친 목록: `dropdown_popup_bg` (시트 B 가운데 큰 판), `dropdown_popup_highlight` (시트 B 보라 막대), 라디오 `radio_unchecked` · `radio_checked` (시트 B 오른쪽 원).
- 화살표는 본체 그림 안에 들어 있어 `dropdown_arrow.png` 는 참고용으로만 두었다.
- 스크롤바 (`scrollbar_vertical.png`) 는 잘라 두었지만 목록이 짧아 아직 연결하지 않았다.
- 남은 것: 팝업 아래쪽 테두리가 두 줄로 보이는 부분 (원본 그림의 문제), 선택 줄 오른쪽 끝의 뾰족한 모양.

## 앞으로 만들 그림의 공통 조건 (사용자 요청, 2026-12-11)
- 그라데이션, 반짝임, 광택, 빛 번짐 효과는 거의 쓰지 않는다. 단색 또는 단순한 두세 가지 색으로 평평하게 그린다.
- 바깥 빛 번짐과 그림자는 넣지 않는다.
- 배경 없이 (투명 배경) PNG. 가장자리에 반투명 픽셀을 남기지 않는다.
- 이음새 (위·가운데·아래가 만나는 줄) 의 색은 같게 맞춘다.
