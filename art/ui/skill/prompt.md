> 폴더 정리 (CODEX-01-R03): 아래 옛 경로 `art/ui/skill_screen/`, `art/ui/skill_book/` 은 `art/ui/skill/` 아래 용도별 폴더로 옮겼다. icons/ (스킬 그림) · states/ (상태 · 노드 · pip) · panels/ (판 · 제목 · 구분선) · buttons/ · source/ (원본 후보). 본문 내용은 그대로 둔다.

# 스킬 화면 이미지 프롬프트

스킬 화면 (메인 메뉴 → 스킬) 에 필요한 이미지 목록과 각 프롬프트. 공통 색감은 메인 로고 (`art/ui/title_logo.png`) 와 메뉴 버튼 (`art/ui/menu_button/`) 과 맞춘다 (보라 · 금색 · 검은 외곽선, 반짝이는 광택).

공통 네거티브 프롬프트 (지원하는 도구에서 사용):
```
text, letters, watermark, photo, realistic, 3d render, busy background, people, bright white
```

공통 조건: PNG, 배경 투명, 같은 외곽선 두께와 광택 방향 (왼쪽 위 빛).

---

## 1. 스킬 노드 프레임 (3가지 상태, 200 x 100 기준, 9-슬라이스 모서리 16px)

상태: 잠김 (locked), 열림 (open, 찍을 수 있음), 찍음 (learned, 레벨이 1 이상)

```
game UI skill node frame, rounded rectangle card, {STATE} look, thin gold border, dark outline,
glossy top edge, empty flat center for icon and text, transparent background, no text, no icon
```
- locked: `{STATE}` = dim grey-purple, no glow, muted border
- open: `{STATE}` = blue-violet with a soft bright blue border
- learned: `{STATE}` = gold-purple with a warm gold glow

저장: `art/ui/skill/node_locked.png`, `node_open.png`, `node_learned.png`

## 2. 선택 테두리 (키보드로 고른 노드를 감싸는 링)

```
game UI selection ring, thick bright white-gold rounded outline, soft outer glow,
transparent center and outside, no fill, no text
```
저장: `art/ui/skill/select_ring.png`

## 3. 레벨 표시 점 (채움 / 빈칸, 작은 원 2종)

```
small game UI pip, filled glowing gold circle with dark outline, transparent background, 32x32
```
```
small game UI pip, empty dark purple circle with thin grey outline, transparent background, 32x32
```
저장: `art/ui/skill/pip_on.png`, `pip_off.png`

## 4. 스킬 아이콘 (18종, 각 128 x 128)

현재 아이콘은 코드로 그린다 (`scripts/ui/skill_icon.gd`). 그림으로 바꿀 때 아래 아이콘을 같은 스타일로 만든다. 그림이 없는 스킬은 트리 · 상세 카드에서 코드 아이콘을 쓴다 (지금 자동 줍기 3종).

| id | 이름 | 그림 키워드 |
| --- | --- | --- |
| speed | 이동 속도 | 날개 달린 신발 또는 세 줄 화살표 |
| dash | 대시 | 빠르게 달리는 발자국과 먼지 |
| find_same | 같은 아이템 찾기 | 돋보기와 반짝이는 물건 |
| quest_mark | 요청 물건 표시 | 노란 표식이 달린 상자 |
| fail_limit | 쓰러짐 피해 줄이기 | 방패 |
| time_bonus | 요청 제한시간 + | 모래시계 |
| floor_skill | 게임오버 완화 | 쌓인 상자 탑 위의 방벽 |
| reroll_free | 리롤 무료 | 순환 화살표와 카드 |
| bag_skill | 가방 확장 | 큰 가방 |
| shelf_skill | 선반 추가 | 선반 세 칸 |
| slot_skill | 선반 칸 추가 | 3x2 칸 격자 |
| sell_auto | 판매 자동화 | 금화와 저울 |
| sleep_time | 수면 시간 + | 초승달과 쿠션 |
| sp_gain | 획득 SP 증가 (루트) | 빛나는 금색 구슬 |
| pickup_skill | 줍기 범위 | 퍼져 나가는 동그란 물결과 가운데 손 |
| auto_pick | 자동 줍기 | 금색 말굽 자석과 끌려오는 작은 물건들 |
| auto_pick_cd | 자동 줍기 쿨타임 | 작은 자석이 붙은 빠르게 도는 모래시계 |
| auto_pick_count | 자동 줍기 개수 | 겹쳐 쌓인 작은 상자들과 + 표시 |

```
game UI skill icon, {KEYWORD}, flat pixel-friendly vector style, gold and purple palette,
dark outline, glossy highlight, transparent background, centered, no text
```
배경 없이 (투명 배경) PNG 로 만든다. 배경 색 · 바닥 그림자 · 배경 장면은 넣지 않는다.

저장: `art/ui/skill/icons/icon_{id}.png` (스킬 그림은 `SkillPanel.icon_path` 가 정하는 `skill/icons/nodeNN.png` 를 쓴다. 신규 스킬 아이콘은 설백 제작분만 추가)

## 5. 상세 패널 배경 (오른쪽 큰 패널, 420 x 520, 9-슬라이스 40px)

```
large game UI info panel background, deep purple glossy inner area, thin gold inner border,
dark outline, small gold corner ornaments, flat calm center for text, transparent outside corners,
no text
```
저장: `art/ui/skill/detail_panel.png`

## 6. 열 제목 장식 (3묶음 제목 밑줄, 200 x 24)

```
thin decorative divider line for a game UI section title, gold ornament at both ends,
small purple diamond in the middle, transparent background, no text
```
저장: `art/ui/skill/column_divider.png`

## 7. 연결선 (선행 관계 선, 세로 · 가로 2종) — 선택 사항

현재 화면은 선으로 잇지 않는다 (기획서 11.5). 나중에 그리기로 할 때만 만든다.

```
thin glowing gold line segment, vertical and horizontal versions, soft glow, transparent background
```
저장: `art/ui/skill/line_v.png`, `line_h.png`

## 8. 뒤로 · 초기화 버튼

메인 메뉴 버튼 (`art/ui/menu_button/`) 과 같은 이미지를 재사용한다. 새로 만들지 않는다.

---

저장 원칙: 원본 여러 후보는 `art/ui/skill/source/` 에 보관하고, 게임에 쓰는 파일은 위 이름으로 둔다.
