# 보자기 창 · 마우스 조작 QA 기록

**작성일**: 2026-12-08
**대상**: `aidlc-docs/construction/inventory-mouse/` (requirements INV · KEY · TUT, plan 1 ~ 12단계)
**방법**: 헤드리스 자동 테스트 전체 실행, Xvfb (1536x864, opengl3) 실제 화면 캡처, 캡처 스크립트로 드래그 · 포탈 결과 값 확인

---

## 1. 요약

| 구분 | 결과 |
|---|---|
| 자동 테스트 (`godot --headless --path . -s res://tests/run_tests.gd`) | **247 개, 실패 0** (PBT seed 20261124, 보자기 창 대칭 · 맵 흐림 · 진행 바 테마 틀 테스트 포함) |
| 화면 캡처 (보자기 · 선반 · 전달 모드, 드래그 중, 포탈 연출 중) | 7 장 확인, 겹침 · 잘림 없음 (아래 3절의 이미 있던 배너 겹침 제외) |
| 포탈 판정 실측 | 요청에 있는 갑옷은 빨려 들어감 (`sucked`), 요청에 없는 달걀은 맵으로 뱉음 (`spat`, 바닥 좌표로 이동), 메시지 "요청에 없는 아이템이라 돌려보냈어요" |
| 밸런스 (10단계) | 3 패르소나 모두 10 / 10 클리어 (4절) |

## 2. 요구 사항별 확인

| ID | 내용 | 결과 | 근거 |
|---|---|---|---|
| INV-01 · 08 | 옆 열 제거, 맵 전체 크기, 창은 맵 위 | 통과 | `test_layout_without_side_columns`, 캡처 m_base · m_bag |
| INV-02 | 긴급 요청 · 판매 창은 오른쪽 위 오버레이, 창과 안 겹침 | 통과 | `test_layout_without_side_columns`, 캡처 m_shelf (요청 창 x 1048 부터 · 오른쪽 판 x 652 ~ 1036) |
| INV-03 · 04 · 05 | 왼쪽 보자기, 칸 수 = 손에 드는 개수, 주운 순서, 이름 툴팁 | 통과 | `test_bag_slots_show_carried_icons_in_pick_order` |
| INV-06 · 09 | 맵 선반 그림 6칸, 못 쓰는 칸 거미줄, 단 위 차곡차곡 | 통과 | `test_shelf_shows_six_rows_with_cobwebs`, 캡처 m_shelf |
| INV-07 | 임시 그림 + 프롬프트 (투명 배경 PNG) | 통과 | `art_source/ui/inventory/prompt.md` |
| INV-10 | E · ESC 닫기 (ESC 는 메뉴를 열지 않음) | 통과 | `test_e_opens_bag_mode_away_from_shelf_and_closes`, `test_esc_closes_window_without_pause_menu`, `test_only_e_closes_shelf` |
| INV-11 · 13 | 모드 판정, 자동 전환 | 통과 | `test_pick_mode_rules`, `test_bag_mode_switches_to_shelf_when_arriving`, `test_zone_mode_on_delivery_zone` |
| INV-12 · 14 | 보자기 모드 이동 · 줍기, 선반 · 전달 모드 이동 잠금 | 통과 | `test_bag_mode_can_pick_up`, `test_e_at_shelf_opens_shelf_mode_and_locks` |
| INV-15 | 창이 열려도 시간 · 효과 시간 흐름 | 통과 | `test_scroll_timer_runs_while_window_open` |
| INV-16 | 마우스는 창이 열려 있을 때만 | 통과 | 기존 `keyboard_only` 테스트 + 창 테스트 |
| INV-20 · 21 | 보자기 ↔ 선반 칸, 칸 ↔ 칸 | 통과 | `test_drag_bag_items_into_shelf_slot`, `test_drag_shelf_items_to_bag_until_full`, `test_move_items_between_shelf_slots` |
| INV-22 | 보자기 ↔ 포탈, 닫힌 포탈 거부 | 통과 | `test_drag_bag_items_into_portal`, `test_take_back_from_portal_until_bag_full`, `test_closed_portal_rejects` |
| INV-23 | 맵에 놓으면 발 아래, 보자기 모드에서만 | 통과 | `test_drop_on_map_puts_items_at_feet`, `test_map_drop_only_in_bag_mode`, 캡처 dropped |
| INV-24 | Ctrl + 클릭 여러 개, 끄는 그림에 전부 | 통과 | `test_ctrl_click_selects_many_and_drags_all`, `test_drag_preview_shows_every_item`, 캡처 drag (금색 고름 칸 · 아이콘 2개 끌기) |
| INV-25 | 일부만 들어감 + 이유, 못 넣는 칸 빨강 | 통과 | `test_partial_drop_shows_reason_and_blocked_slots_turn_red`, `test_drop_into_nearly_full_slot_moves_what_fits` |
| INV-26 | 선반 → 포탈 직접 이동 없음 | 통과 | 두 쪽이 한 창에 함께 나오지 않음 (모드 판정) |
| INV-28 | 보자기 · 선반 판 가운데 기준 대칭, 선반 · 전달 모드 맵 흐림 | 통과 | `test_panels_are_symmetric_and_shelf_zone_blur_the_map`, 캡처 (보자기 모드 흐림 없음 · 선반 · 전달 모드 흐림) |
| INV-27 | 필요한 것은 빨려 들어감, 아닌 것은 뱉음 | 통과 | `test_unwanted_item_is_spat_onto_the_map`, 캡처 m_zone_fx (회전하며 빨려 드는 갑옷 · 날아가는 달걀) |
| INV-30 ~ 34 | 무게 제거, 칸 6개, 정리 규칙, 정돈 제거 | 통과 | `test_six_of_any_kind_fit_in_one_slot`, `test_seventh_rejected_as_slot_full`, `test_items_have_no_weight`, `test_scroll_effects.gd` |
| KEY-10 ~ 15 | WASD · Space · E · Shift · 1, 옛 키 무반응, 설정 · 안내 갱신, 옛 키 배치 리셋 | 통과 | `test_behavior_input.gd` 6개, `test_key_bindings.gd`, `test_old_key_layout_resets_to_new_defaults`, `test_english_covers_settings_texts` |
| TUT-10 | 튜토리얼 흐름 유지, 문구 · 판정 새 조작 | 통과 | `test_tutorial_slice.gd` 7개 (옛 키 문구 없음, 맵 드랍 · 포탈 단계) |

## 3. 발견 사항

| # | 등급 | 내용 | 처리 |
|---|---|---|---|
| 1 | 낮음 | "긴급 요청 발생!" 배너 (y 44) 와 알림 줄 (y 64) 이 잠깐 겹친다 (캡처 m_zone_fx). 이번 업데이트 전부터 있던 배치 | 그대로 둠. 배너 2초 뒤 사라짐 |
| 2 | 정보 | 실제 마우스 · 창 크기 변경에서의 드래그 좌표는 자동 테스트로 보장하지 않는다 (캡처는 가짜 마우스 이벤트) | TEST.md B-2 · B-10 수동 항목, backlog |
| 4 | 정보 | 대칭 배치라 보자기 모드에서도 보자기 판 (244 ~ 628, 156 ~ 540) 이 맵 가운데 왼쪽을 가린다. 전달 영역 위쪽 일부와 그 근처 플레이어가 판 뒤에 가려질 수 있다 | 사용자 확인 필요 (보자기 모드만 판을 반투명하게 하는 등) |
| 3 | 정보 | 창 · 칸 · 거미줄 · 포탈 연출은 임시 그림 | `art_source/ui/inventory/prompt.md`, backlog |

## 4. 밸런스 (10단계)

패르소나마다 서브에이전트 1개 (초보 · 일반 · 숙련), 각 10캠페인, 실제 Godot 헤드리스로 게임 코드를 호출했다. 조건: 무게 없음 (칸당 6개), 시간 정지 없음, 새 조작 (Space 줍기 · E 창 · 끌어 놓기 · Ctrl + 클릭), 큰 맵, 포탈 뱉기. 상세 문서는 `aidlc-docs/balance/2026-12-08/`.

| 패르소나 | 클리어 | 총 환생 중앙값 (범위) | 플레이 시간 중앙값 (범위) | 기준선 |
|---|---|---|---|---|
| 초보 | 10 / 10 | 9.0 (6 ~ 13) | 3.50 시간 (1.66 ~ 5.77) | 12-04: 10 / 10, 10.5 (6 ~ 15), 4.43 시간 |
| 일반 (수면 중 정리함, 가정) | 10 / 10 | 3 (3 ~ 4) | 1.52 시간 (1.24 ~ 1.86) | 기록 없음 |
| 일반 (수면 중 정리 안 함) | 10 / 10 | 4.5 (2 ~ 5) | 2.03 시간 (1.23 ~ 2.73) | 기록 없음 |
| 숙련 | 10 / 10 | 2 (1 ~ 3) | 74 분 (52 ~ 92) | 약 2 (12-02 Godot 2.5) |

**해석**
- 초보는 기준선보다 조금 쉬워졌다 (환생 −1.5). 조작은 느려졌지만 (E 창 · 보자기 2칸 왕복) 칸당 6개로 보관 한도가 늘어 바닥 게임오버가 늦게 온다. 칸당 4개로 돌리면 기준선과 같은 10.5 → 결과를 바꾼 주된 요인은 보관 한도.
- 가장 민감한 가정은 판매할 물건을 보자기로 가져오는 시간 (선반 → 포탈 직접 이동 없음). 실제 플레이로 맞춰야 한다.
- 시간 정지 제거의 영향은 작다 (긴급 요청 수 자체가 적음, 아래 1).
- 숙련 / 초보 비율 약 0.2, 일반 / 초보 약 0.3. "숙련은 쉬워도 된다" 결정 (2026-12-01) 범위 안.

**시뮬레이션이 찾은 코드 쪽 문제 (이번 변경과 별개, 사용자 결정 필요)**
1. 요청 제한 시간 판정 (`quest_fits`): 남은 전투 시간보다 제한 시간이 길면 요청을 버린다. 던전 10 은 제한 시간 51초 > 최대 여유 48초라 요청이 0건. 요청 시간 스킬 · 증강을 찍을수록 요청이 줄어든다. 전투 하나에 1건이라 `quest_count` 4 ~ 7 은 실제 최대 3건.
2. 주문서가 요청 줄 · 판매 목록에 들어가지만 줍는 즉시 발동해 담을 수 없어 채울 수 없다 (초보 측정에서 요청 131건 중 18건).
3. `DungeonRules.INTAKE_ORDER` 두 번째가 `scroll` 이라 던전 1 입고의 약 1/3 이 주문서 (SCR-01 의 1% 보다 훨씬 많음).
4. `quest_spec` 주석은 "6초씩", 코드는 2초. `MagicService.frozen` 은 이제 쓰이지 않는 남은 코드.
