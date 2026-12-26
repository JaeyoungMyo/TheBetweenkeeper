# UI-POPUP-01-STEP03-R03 결과

| 항목 | 내용 |
|---|---|
| 착수 SHA | `747cfa93` (R02 최종: 구현 `1300b9ba` + 보고서) |
| 최종 구현 SHA | `59abe89f` (보고 문서 커밋이 뒤따름), `claude/nifty-gates-6euc1o` |
| 게임 버전 | 0.46.7 (올리지 않음) |
| master 병합 · 전체 검증 | 하지 않음 |
| 시안 | reference/ 2장과 R02_before 를 열어 대조함 |

## 1. 사용 에셋

| 용도 | 경로 |
|---|---|
| 일반 · 안전 버튼 4상태 | assets/art/ui/main_menu/buttons/{normal,focus,pressed,disabled}.png (원본 그대로, 비율 유지) |
| 위험 버튼 4상태 (POP-001 확정) | assets/art/ui/popup/buttons_danger/*.png (tools/art/make_popup_danger_buttons.py 파생) |
| 제목판 | skill/panels/title · category (기존) |
| 목재 · 양피지 | environment/floor/room/floor_b02_wood.png · popup/parchment_9slice.png (기존) |
| R01 버튼 12장 | 다른 사용처가 없어 작업 브랜치에서 삭제 |

| 위험색 방식 | 모양 · 금테 · 보석은 원본 화소, 안쪽 바탕만 와인색. focus 는 원본의 진홍 보라를 와인 쪽으로 색상만 이동 |
|---|---|

## 2. 적용값 (1920x1080 화면 px)

| 항목 | 값 | 지시 제안 |
|---|---|---|
| 팝업 폭 | 825 (긴 POP-010 만 960) | 720 / 최대 960 |
| 좌우 안쪽 여백 | 48 | 48 이상 |
| 제목판 | 높이 84, 폭 420~456, 가운데가 목재 윗변 (차이 0) | 420~540 |
| 제목판 → 본문 → 버튼 → 양피지 아래 | 33 · 33 · 33 | 28~36 |
| 글자 | 제목 31.5 (Bold), 본문 24 (Light) | 32 · 24 |
| 버튼 | 333x60, 간격 24 | 60~66, 24 |
| 모서리 | 목재 24, 양피지 13.5 (코드 라운드 · 클리핑) | - |

## 3. 시안과 다른 점

| 차이 | 이유 |
|---|---|
| 버튼 모양이 시안의 금테 · 자주 보석이 아니라 메인 메뉴 버튼 | 지시 §4 우선 |
| "다시 시도"가 빨간색이 아님 | 지시 §4 (안전 동작은 위험색 금지) |
| 팝업 폭 825 (제안 720) | 원본 비율 버튼 2개 + 간격 + 여백이 720 에 들어가지 않음 |
| 본문이 시안보다 가늘고 마침표 없음 | Light 적용, 문구 변경 금지 |
| 일반 버튼에 원본의 색 띠 (focus 에서 잘 보임) | 원본 그림 자체 (메인 메뉴에서도 같음) |
| 글꼴이 시안과 다름 | 기존 게임 글꼴 |

## 4. 변경 파일

| 파일 | 변경 |
|---|---|
| scripts/ui/popup_frame.gd | 둥근 틀, 윗변 제목판, 여백, 본문 Light |
| scripts/ui/popup_style.gd | 버튼 그림 · 글자색 · 크기 |
| scripts/ui_dungeon/dungeon_ui.gd | 안내 겹판의 본문 글꼴, 긴 안내만 넓은 폭 |
| assets/art/ui/popup/ | 버튼 12장 삭제, 위험 파생 4장 추가 |
| tools/art/make_popup_danger_buttons.py · TEST.md | 생성 스크립트 · 수동 확인 항목 |

## 5. 추가 수정 (대표 지적, 위 1~3절의 해당 항목을 대체)

| 지적 | 수정 |
|---|---|
| 버튼 가운데 이음새 · 보라 버튼 색이 부자연스러움 | 원본이 밝기가 다른 세 조각. 경계 색 차이를 맞춘 assets/art/ui/popup/buttons_menu/ 를 팝업에 사용 (원본 · 메인 메뉴는 그대로). 위험 버튼도 여기서 파생 |
| 제목판이 이상함 | skill/panels/title · category 대신 버튼과 같은 그림: 일반 = 보통 버튼, 경고 = 와인색 버튼. 지시 §3 의 TTL-01/02 사용을 대체 |
| 제목판 크기 | 468x84 화면 px (원본 비율, 9개 동일) |
| 생성 스크립트 | tools/art/make_popup_buttons.py |
