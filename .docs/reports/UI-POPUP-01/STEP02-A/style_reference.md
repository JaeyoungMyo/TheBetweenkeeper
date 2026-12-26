# 코드 기반 스타일 · 글꼴 · 재사용 방법 (기준 935a666 / 0.46.4)

크기는 논리 해상도 1280x720 기준이다. 1920x1080 화면에서는 1.5배가 된다.

## 1. 패널 스타일 (StyleBoxFlat, 그림 파일 없음)

| ID | 위치 | 바탕 | 테두리 | 모서리 / 여백 |
|---|---|---|---|---|
| CODE-01 | settings_panel.gd `_build_panel` | #1c142b | #6b5799, 2 | 14 / - |
| CODE-02 | settings_panel.gd `_build_side` | #1a1226 | #ffdb80, 2 | 14 / - |
| CODE-03 | codex_panel.gd 상세 카드 | #241a33 | #9e7538 (금), 3 | 16 / 18 |
| CODE-04 | codex_panel.gd 아이콘 틀 | #3d2b5c | #e6b859 (금), 3 | 14 / 10 |
| CODE-05 | dungeon_ui.gd `_hud_panel` (InventoryWindow.PANEL_BG) | #2e1f1a (갈색) | 없음 | 4 / 8 |
| CODE-06 | dungeon_ui.gd `_title_box` | 파랑 #3E506A · 빨강 #733B32 · 초록 #4D5C36 | 없음 | 4 / 4 |
| CODE-07 | tutorial_storage.gd 하단 바 | #120d1f, 94% | 위쪽만 #4d406b, 2 | 0 |
| CODE-08 | growth_ui.gd `_panel_style` | #14171f, 95% | #808099, 2 | 12 / 20 |
| CODE-09 | 기본 테마 (STEP01 팝업) | #1a1a1a, 60% | 없음 (포커스 #cccccc, 2) | 3 / 0 |

금테 패널이 필요하면 CODE-03 의 테두리(금 3px, 모서리 16)를 양피지색 바탕에 조합하는 방법이 그림 없이 가능하다.

## 2. 버튼 코드 스타일

| 대상 | 설정 |
|---|---|
| 그림 버튼 (BTN-01~03) | `UiStyle.menu_button`: StyleBoxTexture, 좌우 22 · 상하 12. hover·focus·pressed 는 focus.png. 글자 #fff7e6, 비활성 #d1c7e0 |
| 양피지 버튼 (BTN-04~07) | `main_menu_row.gd`: TextureRect 늘림. 글자 일반 #351923 · 선택 #fff2bd · 비활성 #382b26, 22pt. 포커스 1.03배, 눌림 0.97배 |
| 스킬 버튼 (BTN-08~10) | `skill_panel.gd _button_style`: StyleBoxTexture(마진 0, 내용 여백 14). hover·focus 1.03배, 눌림 0.97배. 글자 금 #ffe6a6 |

## 3. 글꼴

| 항목 | 값 |
|---|---|
| Bold | `res://assets/fonts/Maplestory/Maplestory Bold.ttf`. `FontService` 가 기본 테마 글꼴로 지정 |
| Light | `res://assets/fonts/Maplestory/Maplestory Light.ttf`. `FontService.use_light(control)` 로 지정 |
| 고지 | `assets/fonts/Maplestory/LICENSE_NOTICE.md` (원본 파일은 제출하지 않음) |
| 렌더링 예시 | `captures/step02a_935a666/CAP-06_font_samples.png` |

| 위계 (현재 사용값) | 크기 | 예 |
|---|---|---|
| 화면 제목 | 28~36 | 메뉴 36, 설정 34, 도감 28 |
| 팝업 제목 | 24 | NewGameConfirm |
| 버튼 | 16~23 | 기본 16, 설정 하단 20, 메인 메뉴 22 |
| 본문 | 16~18 | 팝업 16, 도감 설명 18 |
| 보조 설명 | 14~15 | Light 14 (스킬 창, 설정 힌트) |

## 4. 글자색

| 바탕 | 색 |
|---|---|
| 어두운 바탕 | 본문 #fff2d9 (설정) · #faedcc (튜토리얼), 보조 #bfb8d1, 금 #ffdb80, 경고 #ffcc73 |
| 양피지 바탕 | 먹 #3b2119 (스킬 창) · #351923 (메인 메뉴), 긍정 #215333 |

## 5. 벡터 아이콘 (코드로 그림)

| ID | 위치 | 내용 |
|---|---|---|
| VEC-01 | settings_visuals.gd `IconView("info", 색)` | 원 안의 느낌표. 색·크기를 자유롭게 바꿀 수 있어 경고 아이콘 후보 |
| - | 같은 클래스 | gear · monitor · headphones · keyboard · mouse · play · reset · x · check · arrow |

## 6. 재사용 방법

| 방법 | 가능한 것 | 제한 |
|---|---|---|
| 그대로 | BTN-01~09, PNL-03, TTL-02·03 | - |
| 크기 변형 | 9-슬라이스 (실제 마진 있음: BTN-01~03, PNL-03, TTL-03) | 나머지는 마진을 새로 정해야 함 (`stretch_test.png` 는 시험값) |
| 색 변형 | `modulate` (곱하기) | 어둡게·색조 입히기만 가능. 남색을 양피지색으로 바꿀 수 없음 |
| 조합 | CODE 패널 + TTL 제목판 + BTN 버튼 + VEC-01 | 그림 파일 추가 없음 |
