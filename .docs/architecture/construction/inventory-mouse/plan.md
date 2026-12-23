# 보자기 창 · 마우스 조작 구현 계획 (초안 v2)

**상태**: v3 (2026-12-08, 남은 확인 4개 반영). 승인 뒤 단계별로 구현한다.
**요구사항**: `requirements.md` (INV-xx, KEY-1x)
**원칙**: 한 단계씩 끝내고 (테스트 통과 + 화면 캡처 확인) 사용자 확인 뒤 다음 단계로 간다. 단계마다 커밋한다. 테스트는 RED 먼저 쓴다.

## 단계

| 단계 | 작업 | 주요 파일 | 요구 |
|---|---|---|---|
| [x] 1 | **무게 제거 · 칸 6개 규칙**: 칸 한도를 무게 12 → 개수 6 으로. `slot_weights` · 무게 검사 제거, 아이템 무게 값 · 도감 표시 정리. 주문서 "정리" 에 같은 아이템 칸 우선 규칙, "정돈" 제거. 저장 형식 버전 올림 (기존 저장 호환 확인) | `weight_rules.gd`, `slot_rules.gd`, `facility_state.gd`, `placement_rules.gd`, `item_data.gd`, `item_manager.gd` (`floor_to_shelves`), `codex_panel.gd`, `scroll_effects.gd`, `storage_room.gd`, `save_data.gd`, `art/ui/magic_icon/prompt.md` | INV-30~34 |
| [x] 2 | **E 창 골격 + 보자기 모드**: `InventoryWindow` (왼쪽 보자기 칸, 아이콘 + 이름 툴팁). 모드 판정 순수 함수 `pick_mode(at_shelf, on_zone)`. 열린 동안 마우스 허용. 보자기 모드에서는 이동 · 줍기 가능, 선반 앞 · 전달구역 위에 서면 자동 전환. 주문서 효과 시간 정지 (SCR-12) 제거. E 는 이때부터 새 창을 연다 (옛 선반 패널 대신) | `scripts/ui/inventory_window.gd` (신규), `scripts/ui/inventory_mode.gd` (신규), `storage_room.gd`, `keyboard_only.gd` | INV-03~05, 10~16 |
| [x] 3 | **드래그 앤 드롭 공통**: 아이템 칸 Control (`_get_drag_data` / `_can_drop_data` / `_drop_data`), 끄는 동안 미리보기, 못 넣는 칸 빨간 표시, Ctrl + 클릭 여러 개 선택, 들어갈 만큼만 넣고 이유 문구. 보자기 → 오른쪽 맵 = 발 아래 내려놓기 | `scripts/ui/item_slot.gd` (신규), `inventory_window.gd`, `ItemManager` | INV-23~25 |
| [x] 4 | **선반 모드**: 오른쪽에 선반 6칸 (쓸 수 없는 칸은 거미줄). 보자기 ↔ 선반, 선반 칸 ↔ 선반 칸. 이동 잠금 | `inventory_window.gd`, `ItemManager` (`move_between_slots` 신규) | INV-06, 14, 20, 21 |
| [x] 5 | **전달 모드**: 오른쪽에 포탈 (열림 / 닫힘). 보자기 ↔ 포탈. 넣기 경로는 `dungeon_ui` 의 넣기 함수를 공용으로 분리해 판매 · 요청 판정을 그대로 쓴다. 전달구역 판정을 "위에 서 있음" 으로 좁힌다 | `inventory_window.gd`, `dungeon_ui.gd` | INV-11, 14, 22, 26 |
| [x] 6 | **키 배치 변경 · 옛 조작 제거**: WASD 이동, Space 줍기, 1 = 같은 아이템 찾기, Shift 대시 유지. 방향키 이동 · X · Z · Q · 선반 키 (shelf_*, mark_item, slot_1~6) 와 옛 선반 패널 (`shelf_panel.gd`) 제거. 키 재지정 목록 · 조작 안내 갱신 | `player_controller.gd` (`_ensure_actions`), `key_bindings.gd`, `pause_menu.gd`, `ui_text.gd`, `storage_room.gd`, `shelf_panel.gd` | KEY-10~15 |
| [x] 7 | **화면 열 제거**: 왼쪽 아이템 목록 · 오른쪽 선반 패널 자리를 없앤다. 긴급 요청 · 판매 창을 맵 위 구석 오버레이로 옮긴다 | `storage_room.gd` (`_build_ui`), `item_list_panel.gd`, `dungeon_ui.gd` | INV-01, 02 |
| [x] 8 | **튜토리얼**: 흐름은 유지하고 각 단계 문구 · 판정을 새 조작으로 바꾼다 | `tutorial_storage.gd` | TUT-10 |
| [x] 9 | **그림 프롬프트**: 창 틀 · 보자기 · 칸 · 거미줄 · 포탈 (투명 배경 PNG) | `art_source/ui/inventory/prompt.md` | INV-07 |
| [x] 10 | **밸런스 확인**: 무게 제거 · 시간 정지 제거의 영향을 페르소나별 서브에이전트 (초보 · 일반 · 숙련) 시뮬레이션으로 확인 | `aidlc-docs/balance/` | INV-15, 30 |
| [x] 11 | **문서**: 기획서 §3.1 · §3.3 · §4.3 · §11.1 · §11.2 · 변경 기록, `current-state` 2 · 3번, TEST.md 수동 항목, backlog | | |
| [x] 12 | **검증**: 헤드리스 테스트 전체, Xvfb 캡처로 3모드 · 드래그 확인, QA 기록 `aidlc-docs/verification/inventory-mouse-qa.md` | | |

순서 (사용자 결정, 2026-12-08): 새 창을 먼저 만들고 (2 ~ 5) 옛 조작 · 화면 열 제거 (6 · 7) 는 뒤에 한다. 중간에도 게임이 항상 돌아간다. 2 ~ 5 동안은 옛 키 (1~6 넣기, Z 전달 등) 와 마우스가 함께 동작한다.

## 위험 · 메모

- **기존 테스트 대량 수정**: `test_behavior_input`, `test_multi_take`, `test_keyboard_only`, `test_tutorial_slice`, `test_weight_rules`, `test_placement_rules`, `test_storage_*`, `test_dungeon_ui` 가 옛 키 · 무게를 전제로 한다. 단계마다 해당 테스트를 고친다 (기대를 바꾸는 이유를 커밋에 남긴다).
- **저장 호환**: `slot_weights` 를 없애면 저장 형식이 바뀐다. 이전 저장은 읽을 때 변환하거나 버린다 (단계 1 에서 결정).
- **"키보드 전용" 전제**: `keyboard_only.gd` 는 E 창이 열렸을 때만 마우스를 허용하도록 바꾼다.
- **모드 판정 범위**: 선반은 "바로 앞", 전달구역은 "위에 서 있음" 으로 좁혀 겹치지 않게 한다. 맵에서 둘이 가까운 자리가 있는지 캡처로 확인한다.
- **해상도**: 디자인 해상도 1280x720 기준 배치. 설정의 창 크기 변경에서 드래그 좌표가 맞는지 확인한다.
- 드래그 테스트는 실제 마우스 이벤트 대신 `_can_drop_data` / `_drop_data` 를 직접 호출한다.
