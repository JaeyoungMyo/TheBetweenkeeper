# 보자기 · 선반 마우스 창 구현 계획 (초안)

**상태**: 초안 (2026-12-08). `requirements-questions.md` 답변 뒤 확정 · 승인받고 단계별로 구현한다.
**원칙**: 한 단계씩 끝내고 (테스트 통과 + 화면 캡처 확인) 사용자 확인 뒤 다음 단계로 간다. 단계마다 커밋한다.

## 단계

| 단계 | 작업 | 주요 파일 | 확인 |
|---|---|---|---|
| 0 | 요구사항 질문 답변 → `requirements.md` (ID: INV-xx) 확정, 이 계획 승인 | 이 폴더 | 승인 |
| 1 | **창 골격 + 보자기 모드**: `InventoryWindow` (CanvasLayer + Control). E 를 누르면 상황에 따라 모드를 고른다 (`pick_mode(near_shelf, near_zone)` 순수 함수). 왼쪽에 보자기 칸 (손에 드는 개수만큼, 빈 칸 포함) 을 보여 준다. 열린 동안 마우스 허용 (`KeyboardOnly.allow_mouse`), 닫으면 다시 막음. E · ESC 로 닫기 | `scripts/ui/inventory_window.gd` (신규), `scripts/ui/inventory_mode.gd` (신규, 순수), `storage_room.gd` (`toggle_shelf` → 창 열기), `keyboard_only.gd` | 모드 선택 · 열고 닫기 · 마우스 허용/차단 테스트, 캡처 |
| 2 | **드래그 앤 드롭 공통 부품**: 아이템 칸 Control (`_get_drag_data` / `_can_drop_data` / `_drop_data`), 끄는 동안 아이콘 미리보기, 놓을 수 없는 칸 빨간 표시, 툴팁. 보자기 안 순서 바꾸기 (Q5 A 일 때) | `scripts/ui/item_slot.gd` (신규), `ItemManager` 에 `reorder_carried(from, to)` | 순서 바꾸기 단위 테스트, 캡처 |
| 3 | **선반 모드**: 오른쪽에 선반 칸 · 아이템. 보자기 → 선반 칸 = `ItemManager.place_carried` (무게 · 칸 한도 검사), 선반 → 보자기 = `take_out` (보자기 가득 검사). 실패하면 원래 자리 + 이유 메시지. 기존 `shelf_panel` 은 이 창으로 대체하거나 내부 부품으로 재사용 | `inventory_window.gd`, `shelf_panel.gd`, `storage_room.gd` | 넣기 · 꺼내기 · 거부 규칙 테스트 (기존 placement · weight 규칙 재사용), 캡처 |
| 4 | **전달구역 모드**: 오른쪽에 포탈 (열림/닫힘). 보자기 → 포탈 = `dungeon_ui._deliver_item` 와 같은 경로 (`DungeonManager.put_in_delivery`, 판매 · 요청 판정 그대로). 포탈 → 보자기 = 되찾기 (`take_from_delivery`). 닫혀 있으면 거부 | `inventory_window.gd`, `dungeon_ui.gd` (넣기 함수를 공용으로 분리) | 열림/닫힘 · 판매 · 요청 판정 테스트, 캡처 |
| 5 | **창 밖으로 내려놓기 · 여러 개 선택** (Q6 F · G 를 고른 경우) | `inventory_window.gd` | 테스트, 캡처 |
| 6 | **키보드 조작 정리** (Q3 답에 따라): 유지하면 창 안에서도 1~6 · Z · X · Space 가 같은 결과가 나오게 연결. 제거하면 해당 액션 · 키 재지정 목록 · 조작 안내 정리 | `storage_room.gd`, `key_bindings.gd`, `pause_menu.gd` | 기존 키보드 테스트 통과 (`test_behavior_input`, `test_multi_take`, `test_keyboard_only` 갱신) |
| 7 | **튜토리얼 · 문구**: 선반 단계 설명 페이지 · 안내 문구를 마우스 기준으로 | `scripts/storage/tutorial_storage.gd` | `test_tutorial_slice` 통과 |
| 8 | **그림 프롬프트**: 창 틀 · 보자기 · 칸 · 포탈 · 커서. 모두 투명 배경 PNG | `art/ui/inventory/prompt.md` | 파일 확인 |
| 9 | **문서**: 기획서 §3.1 (조작, "키보드 전용" 문구), §11.1 · §11.2 (선반 패널 → 보자기 창), 변경 기록. `current-state` 2번 조작 표, TEST.md 수동 항목, backlog | | |
| 10 | **검증**: 헤드리스 테스트 전체, Xvfb 캡처로 3모드 확인, 필요하면 QA 기록 `aidlc-docs/verification/inventory-mouse-qa.md` | | |

## 위험 · 메모

- **"키보드 전용" 전제가 깨진다**: `keyboard_only.gd` 와 `test_keyboard_only.gd` ("마우스 입력 없음") 의 기대를 바꿔야 한다. 창이 열렸을 때만 허용할지, 게임 중 항상 허용할지 정해야 한다 (기본안: 창이 열렸을 때만).
- **E 의 의미가 넓어진다**: 지금 E 는 선반 앞에서만 동작한다. 아무 데서나 열리면 튜토리얼 단계 판정 (선반 열기 단계) 이 다른 모드에서 넘어가지 않게 해야 한다.
- **전달구역 접근**: 지금은 Z 를 누르는 위치로 판정한다 (`DELIVERY_SHELF` 근처). 같은 범위 판정을 E 에도 쓴다.
- **선반 → 전달구역 직접 이동**: backlog 에서 의도적으로 제외된 기능이다. 모드 2 · 3 은 오른쪽이 하나뿐이므로 이 계획에서도 생기지 않는다.
- **게임 시간**: Q1 이 B (멈춤) 이면 긴급 요청 · 판매 밸런스가 달라진다. 그때는 밸런스 시뮬레이션 (페르소나별 서브에이전트) 을 다시 돌린다.
- **해상도**: 디자인 해상도 1280x720 기준으로 배치하고 창 크기 변경 (설정) 에서 마우스 좌표가 맞는지 확인한다.
- 테스트는 실제 마우스 이벤트 대신 `_can_drop_data` / `_drop_data` 를 직접 호출하는 방식으로 쓴다.
