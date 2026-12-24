# 자동 테스트 · 증빙 정적 조사 결과 (R06)

- 방법: 읽기 전용 정적 조사 (테스트 본문 expect · 구현 · 기획서 대조). 테스트 실행 없음. PASS 판정 없음
- 판정: EXCLUDE_AUTO (자동 대체 확인, 실기 대상 제외) · KEEP_AI · KEEP_HUMAN · KEEP_HUMAN_PARTIAL (자동 확인 일부) · MISMATCH (원장 기대와 테스트 · 구현 · 기획 불일치)
- 조사 주체: 그룹 A~G 조사 에이전트 7개 (결과 원본: 작업 폴더). 개별 판정은 본문 근거 요약만 보존. 중요 판정은 본 세션에서 재확인 필요 (아래 '검증 한계')

## 집계

| 그룹 | 판정 | 건수 |
|---|---|---:|
| A | EXCLUDE_AUTO | 16 |
| A | KEEP_AI | 19 |
| A | KEEP_HUMAN | 12 |
| A | MISMATCH | 1 |
| B | EXCLUDE_AUTO | 5 |
| B | KEEP_AI | 12 |
| B | KEEP_HUMAN | 20 |
| B | MISMATCH | 6 |
| C | EXCLUDE_AUTO | 31 |
| C | KEEP_AI | 22 |
| C | KEEP_HUMAN | 2 |
| C | MISMATCH | 5 |
| D | EXCLUDE_AUTO | 6 |
| D | KEEP_AI | 4 |
| D | KEEP_HUMAN | 3 |
| D | MISMATCH | 26 |
| E | EXCLUDE_AUTO | 13 |
| E | KEEP_AI | 16 |
| E | KEEP_HUMAN | 4 |
| E | MISMATCH | 6 |
| F | KEEP_AI | 6 |
| F | KEEP_HUMAN | 13 |
| F | MISMATCH | 3 |
| G | KEEP_HUMAN | 40 |
| G | KEEP_HUMAN_PARTIAL | 30 |
| G | MISMATCH | 3 |

## 전체 판정 목록

| 고유 ID | 그룹 | 판정 | 테스트 파일 · 함수 | 근거 |
|---|---|---|---|---|
| RQA-0144 | A | KEEP_AI | tests/integration/test_augment_v22_qa_fix.gd; tests/integration/test_augment_v22_manual_qa.gd; tests/integration/test_run_end_offer.gd · test_fresh_game_and_legacy_save_keep_their_own_rules; test_offer_reroll_keyboard_free_paid_limit_and_resume; test_cov11_skip_and_focus_leave_nothing_behind_for_the_next_offer | 던전 끝 열림, R 리롤, Esc 넘기기는 expect 로 확인되나 '던전 끝에만 열림' 부정 조건 미확인. 복합 항목이라 분리 필요. |
| RQA-0146 | A | EXCLUDE_AUTO | tests/integration/test_augment_v22_qa_fix.gd · test_fresh_game_and_legacy_save_keep_their_own_rules | finish_battle 으로 클리어 후 증강 패널 visible 과 후보 3장을 직접 확인. 원문 핵심 조건과 일치. |
| RQA-0147 | A | KEEP_AI | tests/integration/test_run_end_offer.gd; tests/integration/test_augment_v22_card_b.gd · test_cov11_game_input_is_blocked_while_the_offer_is_open | tree.paused 만 확인. 타이머 · 입고 · 요청 값이 멈추는지는 assert 없음. |
| RQA-0148 | A | EXCLUDE_AUTO | tests/unit/test_augment_v22_draw.gd · test_draw_three_distinct_same_rarity | 3장, 같은 등급, 중복 없음을 expect 가 직접 검증. |
| RQA-0149 | A | KEEP_AI | tests/integration/test_augment_v22_manual_qa.gd · test_offer_selection_keeps_sp_and_releases_hud | 선택 등록만 확인. 고른 즉시 효과 수치가 반영되는지는 이 테스트에 없고 개별 효과 테스트에 흩어져 있음. |
| RQA-0150 | A | EXCLUDE_AUTO | tests/integration/test_augment_v22_manual_qa.gd · test_offer_selection_keeps_sp_and_releases_hud | 선택 전후 run_sp 불변을 직접 검증. |
| RQA-0151 | A | EXCLUDE_AUTO | tests/unit/test_augment_v22_draw.gd; tests/integration/test_run_end_offer.gd · test_held_cards_are_excluded; test_cov07_shelf_and_slot_augments_apply_to_the_room_and_stop_at_the_maximum | 보유 증강이 후보에서 제외됨을 draw 와 실제 제안 흐름 양쪽에서 expect 로 확인. |
| RQA-0152 | A | EXCLUDE_AUTO | tests/unit/test_augment_v22_draw.gd · test_cov16_blocked_cards_follow_the_owned_skills; test_blocked_cards_are_excluded | A01 대시만 보유, A04 스킬 2종 미만 조건의 blocked 목록이 원문과 일치하고 draw 가 제외함을 확인. |
| RQA-0153 | A | EXCLUDE_AUTO | tests/unit/test_augment_v22_round.gd; tests/integration/test_augment_v22_manual_qa.gd · test_reroll_limit_two_per_round; test_offer_reroll_keyboard_free_paid_limit_and_resume | 회차당 리롤 2회 상한을 단위와 실제 키 입력 양쪽에서 확인. |
| RQA-0154 | A | EXCLUDE_AUTO | tests/integration/test_augment_v22_manual_qa.gd; tests/unit/test_skill_screen_apply.gd · test_offer_reroll_keyboard_free_paid_limit_and_resume; test_reroll_free_applies_at_run_start | reroll_free 레벨 1 에서 첫 리롤이 무료이고 SP 불변. 원문과 일치. |
| RQA-0155 | A | KEEP_AI | tests/integration/test_augment_v22_manual_qa.gd · test_offer_reroll_keyboard_free_paid_limit_and_resume | SP 차감은 확인. '비용이 표시된다' 부분은 버튼 문구 assert 가 없어 화면 확인 필요. |
| RQA-0156 | A | EXCLUDE_AUTO | tests/unit/test_augment_v22_round.gd · test_reroll_prefers_unseen_and_preserves_round_history | 리롤 후 미노출 후보가 우선 나오고 소진 시 재사용되는 규칙을 expect 로 직접 확인. |
| RQA-0157 | A | EXCLUDE_AUTO | tests/unit/test_augment_v22_round.gd; tests/integration/test_run_end_offer.gd · test_reroll_reasons_and_failed_draw_keep_sp_and_use_count; test_imp25_a_reroll_without_sp_is_refused_and_changes_nothing | SP 부족 시 유료 리롤 차단과 상태 불변을 expect 로 확인. |
| RQA-0158 | A | EXCLUDE_AUTO | tests/integration/test_run_end_offer.gd; tests/integration/test_augment_v22_card_b.gd · test_cov11_skip_and_focus_leave_nothing_behind_for_the_next_offer; test_esc_asks_once_more_before_skipping; test_all_card_names_and_descriptions_fit | Esc 1차는 확인만, 2차에 종료되고 이번 기회 종료라는 상태를 확인. 확인 문구도 card_b 에서 확인. |
| RQA-0159 | A | EXCLUDE_AUTO | tests/unit/test_augment_v22_round.gd; tests/unit/test_augment_v22_draw.gd · test_skipping_allows_later_reappearance_but_held_cards_are_excluded; test_held_cards_are_excluded | 보유(고른) 증강은 같은 판의 이후 회차 후보에서 제외됨을 expect 로 확인. |
| RQA-0160 | A | KEEP_AI |  | 최종 던전 클리어 시 증강 선택창 미표시를 검증하는 테스트를 찾지 못함. 최종 던전 분기 조건 조사 필요. |
| RQA-0161 | A | KEEP_AI | tests/integration/test_augment_v22_manual_qa.gd; tests/unit/test_augment_v22_effects.gd · test_catalog_ui_grant_multiple_disable_and_clear (integration/test_augment_v22_manual_qa.gd); test_debug_grant_is_isolated_from_meta_and_saves (unit/test_augment_v22_effects.gd) | 디버그 clear 버튼 기준만 확인. 게임오버 후 새 판 시작 시 증강 0 을 직접 assert 하는 테스트는 없음. |
| RQA-0162 | A | KEEP_HUMAN |  | 카드 간격 · 정렬의 어색함 여부는 시각 평가 항목. |
| RQA-0163 | A | KEEP_HUMAN | tests/integration/test_augment_v22_card_b.gd · test_all_card_names_and_descriptions_fit | 글자가 들어가는지는 확인되나 '읽기 쉽다'는 가독성 평가로 자동 대체 불가. |
| RQA-0164 | A | KEEP_AI | tests/integration/test_augment_v22_card_b.gd · test_all_card_names_and_descriptions_fit | 잘림 없음은 자동 확인. 줄바꿈 상태의 읽기 체감은 화면 확인이 필요해 자동 대체로 보지 않음. |
| RQA-0165 | A | KEEP_HUMAN |  | 등급 색 구분은 시각 항목이며 색 assert 없음. |
| RQA-0166 | A | KEEP_HUMAN | tests/integration/test_augment_v22_card_b.gd · test_all_card_names_and_descriptions_fit | 툴팁 없음만 확인. 호버 · 선택 피드백의 시각 효과는 사람이 확인. |
| RQA-0167 | A | KEEP_HUMAN |  | '한눈에 보인다'는 화면 가독성 항목. |
| RQA-0168 | A | KEEP_AI | tests/integration/test_augment_v22_manual_qa.gd · test_offer_reroll_keyboard_free_paid_limit_and_resume | 잔여 횟수 값은 확인되나 버튼의 '무료 N회 남음' 표시 문구는 assert 없음. |
| RQA-0169 | A | KEEP_AI |  | 보유 증강 확인 UI 의 존재 · 접근성 expect 를 찾지 못함. 화면 확인 필요. |
| RQA-0170 | A | KEEP_HUMAN | tests/integration/test_gameplay_step05.gd · test_cov10_mouse_drag_moves_items_between_bag_and_shelf_at_both_sizes (_resize precondition) | 비율 유지 레이아웃 자체는 scale 확인 정도. 원문 1280x720 비율 레이아웃의 시각 유지는 사람이 확인. |
| RQA-0171 | A | KEEP_HUMAN |  | '자연스러운 흐름'은 체감 평가 항목. |
| RQA-0172 | A | KEEP_HUMAN | tests/integration/test_augment_v22_manual_qa.gd · test_offer_selection_keeps_sp_and_releases_hud | 일부 구성요소만 확인. 실제 첫 던전 완주 · 디버그 미사용 흐름은 사람 실기 항목. |
| RQA-0173 | A | KEEP_HUMAN |  | 실 PC 해상도 · 전체화면 전환 · 디자인 일관성은 실기 항목 (자동 검증 금지 범위). |
| RQA-0174 | A | KEEP_HUMAN | tests/integration/test_run_end_offer.gd; tests/integration/test_augment_v22_card_b.gd · test_cov11_skip_and_focus_leave_nothing_behind_for_the_next_offer; test_all_card_names_and_descriptions_fit | 동작 상태는 자동 확인되나 '금색 확인 문구'의 색 · 안내 가독성은 사람이 확인. |
| RQA-0175 | A | KEEP_HUMAN |  | 1~5점 체감 평가와 선택 주기 기록은 주관 평가 항목. |
| RQA-0009 | A | KEEP_AI | tests/integration/test_gameplay_step05.gd · test_cov10_mouse_drag_moves_items_between_bag_and_shelf_at_both_sizes | project.godot 의 stretch keep 설정은 있으나 창 확대 시 비율 유지 자체를 검증하는 expect 는 없음 (basis 와 일치). |
| RQA-0012 | A | EXCLUDE_AUTO | tests/integration/test_gameplay_step05.gd · test_cov10_mouse_drag_moves_items_between_bag_and_shelf_at_both_sizes | 창 크기 변경 뒤 마우스 좌표 기준 끌어 놓기 결과를 expect 로 직접 확인. 검증 해상도는 1280x720 과 1920x1080 으로 제한됨 (16:10 등 미포함). |
| RQA-0016 | A | KEEP_HUMAN | tests/integration/test_main_menu_focus.gd · test_disabled_continue_does_not_take_focus_on_hover_and_arrows_keep_working; test_reenabled_continue_restores_focus_mode_and_takes_focus | 항목 자체가 (HUMAN) 으로 표기된 사람 확인 항목. 포커스 로직은 확인되나 hover · 방향키 · 클릭 체감은 실기 필요. |
| RQA-0018 | A | KEEP_AI | tests/integration/test_ui_screens_step04.gd · test_step04_pending_choice_blocks_new_game_and_leads_to_continue | 새 게임 확인창 열림은 확인되나 1440x900(16:10) 해상도 조건의 assert 는 없음. 화면 확인 필요. |
| RQA-0019 | A | KEEP_AI | tests/integration/test_ui_screens_step04.gd · test_step04_pending_choice_blocks_new_game_and_leads_to_continue | 확인창 Esc · Enter 는 확인. Tab 2회 후 Enter, 방향키, 마우스 클릭 경로는 assert 없음. |
| RQA-0021 | A | EXCLUDE_AUTO | tests/unit/test_settings.gd; tests/unit/test_key_bindings.gd · test_old_key_layout_resets_to_new_defaults; test_new_default_layout | 방향키 · X 로 저장된 설정을 읽으면 새 기본값 (WASD · Space) 이 되는 규칙을 expect 로 직접 확인. |
| RQA-0023 | A | EXCLUDE_AUTO | tests/unit/test_settings.gd; tests/unit/test_settings_focus.gd · test_unapplied_change_closes_without_asking; test_q08_apply_persists_across_reload; (settings_focus) first ESC restores saved values 블록 | 취소 · ESC 미적용과 적용 후 파일 재로드 유지를 expect 로 확인. 단, 실제 프로세스 재시작 체감은 자동 대상이 아님 (파일 재로드로 대체). |
| RQA-0026 | A | MISMATCH | tests/unit/test_key_bindings.gd; scripts/settings/key_bindings.gd (FIXED_KEYS) · test_fixed_keys_are_rejected; test_new_default_layout | 원문 기대: P · ESC · 1~6 · R · Enter · F1 거부. 테스트 · 코드 기준: FIXED_KEYS = ESC, R, Enter, KP_Enter, F1 이고 P 는 고정이 아니며 1~4 는 액티브 스킬 기본 키로 재지정 가능. 제품 결함인지 문서 불일치인지 확정 필요 (코드 주석 KEY-12 와 테스트가 일치하므로 문서 불일치 가능성이 높음). 5~6 과 P 는 미확인. |
| RQA-0027 | A | KEEP_AI | tests/unit/test_key_bindings.gd · test_apply_sets_move_key | 이동 키 변경이 InputMap 에 반영됨은 확인. 선반 안 이동에도 새 키가 적용되는지 검증하는 테스트는 없음 (basis 와 일치). |
| RQA-0033 | A | KEEP_AI | tests/unit/test_settings.gd · test_q07_esc_and_ctrl_tab_reach_the_panel | 설정창 ESC 닫힘은 확인. 메뉴가 열리지 않는다는 조건의 assert 없음. |
| RQA-0035 | A | KEEP_AI | tests/unit/test_settings.gd · test_q07_esc_and_ctrl_tab_reach_the_panel | 탭 전환은 확인. 바뀐 탭 첫 항목 포커스와 Ctrl+Shift+Tab 의 키 이벤트 경로는 assert 없음. |
| RQA-0037 | A | KEEP_AI |  | 긴급 요청 중 메뉴 동작을 검증하는 테스트를 찾지 못함 (urgent 테스트와 메뉴 테스트 모두 교차 확인). 조사 필요. |
| RQA-0101 | A | KEEP_AI | tests/integration/test_behavior_input.gd; tests/integration/test_inventory_window.gd · test_removed_keys_do_nothing (숫자 키 부분); test_drag_bag_items_into_shelf_slot; test_click_selects_many_and_drags_all | 숫자 키 미저장과 마우스 드래그 이동은 확인. Ctrl + 클릭 다중 선택은 테스트에 Ctrl 입력이 없어 미확인. |
| RQA-0102 | A | EXCLUDE_AUTO | tests/integration/test_inventory_window.gd · test_drop_on_map_puts_items_at_feet; test_map_drop_only_in_bag_mode | 보자기 모드에서 맵 끌어 놓기 시 발 아래 배치를 거리 조건으로 expect 로 직접 확인. |
| RQA-0104 | A | KEEP_AI | tests/integration/test_inventory_window.gd · test_scroll_timer_runs_while_window_open | 주문서 효과 시간만 확인. 전투 · 긴급 요청 · 판매 시간이 창 열림 중에도 흐르는지는 assert 없음. |
| RQA-0106 | A | EXCLUDE_AUTO | tests/integration/test_gameplay_step05.gd; tests/integration/test_behavior_input.gd · test_cov15_skill_keys_respect_locks_and_cooldowns; test_key_one_finds_same_item | 스킬 해금 후 Shift 대시와 숫자 1 같은 아이템 찾기가 실제 동작하는지 expect 로 확인. 잠금 상태 무동작도 함께 확인. |
| RQA-0114 | A | KEEP_AI | tests/unit/test_carry_capacity.gd · test_bag_grows_to_fifteen_and_stops | 기본 손 용량 2 는 확인. 용량 2 에서 세 번째 줍기 거부는 직접 assert 없음 (15칸 경로만 검증). 파일 상단 주석 '기본 1 (RQ1)' 은 expect 와 불일치하는 낡은 주석. |
| RQA-0053 | B | EXCLUDE_AUTO | integration/test_tutorial_slice.gd · test_tutorial_pieces | 첫 입고 1개와 창 이후 총 5개(첫 1 + 나머지 4) 수량을 expect 가 직접 검증. 단 창 닫힘 시점과 1회성은 간접 확인. |
| RQA-0054 | B | KEEP_AI |  | Ctrl 로 꺼낸 두 개의 회복약 유무별 긴급 요청 완료 조건을 검증하는 튜토리얼 테스트를 찾지 못함. |
| RQA-0055 | B | MISMATCH | integration/test_tutorial_practice_c.gd · test_one_sale_completes_the_sale_step_without_emptying_the_list | 원문: 판매 목록을 다 비우기 전에는 완료 안 됨. 테스트: 1개 판매로 완료(목록 잔여 허용). 문서 기대 vs 테스트 기준 불일치 (확인 필요: 제품 결함 여부 또는 문서 구버전). |
| RQA-0056 | B | MISMATCH | integration/test_tutorial_slice.gd · test_last_step_finishes_tutorial_without_button | 원문: 마지막에 Enter 와 '시작' 클릭 확인. 테스트: 마지막 장은 시작 버튼 없이 자동 완료. 버튼 기대 불일치 (문서 기대 vs 구현/테스트). |
| RQA-0058 | B | KEEP_HUMAN | integration/test_tutorial_practice_a.gd · test_practice_limit_is_20_20_then_30 | 제한 시간 값과 회복약 중복 없음은 expect 검증. 체감(실측) 항목이 포함되어 대표 직접 확인 필요. |
| RQA-0059 | B | KEEP_HUMAN | integration/test_tutorial_practice_b.gd · test_goal_banner_shows_current_step_goal | 문구 일치와 입력 비차단은 검증되나 1280x720 에서 대상 UI 를 가리지 않는지는 가독성·위치 확인이라 자동 불충분. |
| RQA-0060 | B | MISMATCH | integration/test_tutorial_practice_b.gd · test_idle_pulse_at_5s_and_hint_at_10s_then_reset_on_progress | 원문: 5초 말풍선 튕김, 10초 힌트. 테스트·구현: 6초 강조, 9초 힌트. 수치 불일치 (테스트 함수명은 5s/10s 이나 expect 는 6/9). 문서 구버전 가능성 큼. 체감 항목도 포함. |
| RQA-0061 | B | MISMATCH | integration/test_tutorial_slice.gd · test_tutorial_has_only_core_lessons | 원문: 튜토리얼 일반 요청(빵 1개) 단계 존재 확인. 테스트: 일반 빵 요청 단계를 제거한 15단계가 기준. 단계 존재 기대와 불일치 (제품 의도 변경 여부 확인 필요). |
| RQA-0062 | B | KEEP_HUMAN | integration/test_tutorial_practice_c.gd · test_prepare_village_keeps_existing_items_and_tops_up_to_target | 기존 물품 보존과 1개 판매 후 단계 전환은 검증. 판매 목록이 분류별로 화면에 보이는지는 화면 확인이라 대표 확인 필요. |
| RQA-0063 | B | KEEP_AI | integration/test_tutorial_slice.gd · test_cov19_after_the_visit_ends_the_tutorial_completes_without_a_new_visit | 방문 진행 중 대기는 검증되나 판매 시간 초과 시 교육 미완료·판매 재개 경로는 expect 로 확인되지 않음. |
| RQA-0064 | B | KEEP_HUMAN | integration/test_tutorial_fix02.gd · test_p04_open_shelf_points_at_the_real_item_cell | 링 위치(셀 중심)와 닫힘 시 미표시는 검증. 링의 위치 연출·보자기 들었을 때 사라짐을 화면에서 보는 항목이라 대표 확인 필요. |
| RQA-0065 | B | KEEP_AI |  | CH06 추가 입고를 검증하는 테스트를 찾지 못함 (튜토리얼 테스트에 CH06 언급 없음). |
| RQA-0066 | B | KEEP_HUMAN | integration/test_tutorial_slice.gd · test_tutorial_pieces | 0.9초 시점 개수만 확인하며 약 0.8초 입고 타이밍과 대사 대기 없이 조작 가능한지는 미검증 (basis: 타이밍 미검증). |
| RQA-0067 | B | KEEP_AI | integration/test_tutorial_hud_order.gd · test_hud_order_is_bag_shelf_request_urgent_sell | 상수 순서만 검증. 실제 보자기·선반 HUD 공개 시점은 expect 없음 (request 항목의 expect 는 항상 참인 조건 포함). |
| RQA-0068 | B | KEEP_HUMAN | integration/test_tutorial_hud_order.gd · test_sp_label_is_revealed_at_the_sell_stage | SP 표시 공개 시점은 검증. 판매 목록이 판매 동안 항상 보이는 화면 조건은 expect 없음. |
| RQA-0069 | B | MISMATCH | integration/test_tutorial_hud_order.gd · test_tutorial_sleep_rest_is_fixed_thirty_seconds | 원문: 이미 정리되어 있으면 짧은 휴식 후 바로 마을. 테스트: 정리 여부와 무관하게 30초 고정. 기대 불일치. 1.5초 후 마을 이동은 미검증. |
| RQA-0070 | B | EXCLUDE_AUTO | unit/test_tutorial_skip.gd · test_skip_finishes_once_and_marks_tutorial_done | 건너뛰기 완료·저장과 자동 완료(마지막 장 자동 종료, test_tutorial_slice.gd) 상태를 expect 가 직접 검증. |
| RQA-0071 | B | EXCLUDE_AUTO | integration/test_tutorial_guide_pose.gd · test_farewell_order_then_guide_leaves | 가이드 종료와 정식 창고 미표시를 expect 가 검증. 기대 문구 자체(원문 미확인)는 별도 확인 필요. |
| RQA-0073 | B | KEEP_AI | integration/test_tutorial_guide_pose.gd · test_first_intake_shows_reaction_once | G03·G04·G05·G06·G01·G07 은 검증되나 G02 시작 연출과 G08 최종 임명의 순간별 1회 출력은 expect 로 확인되지 않음. |
| RQA-0074 | B | KEEP_HUMAN |  | 연출이 입력과 긴급 타이머를 막지 않는지, 말풍선·HUD 를 가리지 않는지는 입력 감각·화면 기준으로 자동 불충분. |
| RQA-0075 | B | EXCLUDE_AUTO | integration/test_tutorial_guide_pose.gd · test_urgent_line_drops_queued_lower_lines | 긴급 실패·시작의 우선순위와 오래된 연출 폐기를 expect 가 직접 검증. |
| RQA-0078 | B | EXCLUDE_AUTO | integration/test_tutorial_guide_pose.gd · test_first_store_success_shows_g04_once | 첫 입고 G03, 첫 적재 G04(줍기만으로 미출력), 긴급 실패 G06→G01 순서와 반복 실패 순서를 expect 가 검증. 대표 실기 확인은 중복 근거로 불필요 판단 가능하나 최종 판단은 중앙 검토. |
| RQA-0079 | B | KEEP_AI | integration/test_tutorial_guide_pose.gd · test_farewell_order_then_guide_leaves | 임명 대사가 마지막에 나온다는 순서는 검증되나 원장의 기대 내용이 '임명' 한 단어뿐이라 검증 기준이 불명확. |
| RQA-0080 | B | KEEP_HUMAN | unit/test_tutorial_skip.gd · test_skip_finishes_once_and_marks_tutorial_done | 중복 완료·뒤늦은 대사 방지는 검증. 대사 때문에 조작과 긴급 타이머가 막히지 않는지는 입력 감각 확인 필요. |
| RQA-0081 | B | KEEP_HUMAN | integration/test_tutorial_guide_pose.gd · test_failure_cry_holds_for_full_exposure_then_switches_with_encouragement | 포즈 ID·대사·2.4초 전환은 검증. 원장 기대가 표정 가시성과 실제 창 확인을 요구하므로 화면 확인 필요. |
| RQA-0082 | B | KEEP_HUMAN | integration/test_tutorial_guide_pose.gd · test_praise_during_urgent_pose_never_shows_without_its_pose | 표정 없이 대사만 나오지 않는 조건과 긴급 대사 비절단은 expect 로 검증. 실제 창 확인 조건이 명시되어 화면 확인 필요. |
| RQA-0084 | B | KEEP_HUMAN | unit/test_prologue_player.gd · test_fit_rect_keeps_aspect_and_centers | 28초 타임라인과 1280x720 비율 유지는 검증. 독립 실행 재생, 전체 화면 잘림·늘어남은 화면 확인 필요. |
| RQA-0086 | B | KEEP_AI | unit/test_prologue_player.gd · test_skip_with_escape_emits_once_and_stops_audio | ESC·Enter·키패드 스킵과 포커스 이탈 정지·재개는 검증. 포커스 복귀 후 스킵 입력이 동작하는지는 expect 없음. |
| RQA-0088 | B | MISMATCH | unit/test_prologue_player.gd · test_sound_events_fire_once_each | 원문: 도장 음원 없음, sfx:stamp:no_audio 만 기록. 테스트: 승인된 contract_stamp 음원으로 1회 재생되고 no_audio 가 아님. 상태 기술이 반대 (문서 구버전 또는 구현 변경 확인 필요). |
| RQA-0091 | B | KEEP_AI | unit/test_prologue_player.gd · test_entry_grace_ignores_early_input | 프롤로그 진입 유예 입력 무시는 검증. 스킵 후 튜토리얼 첫 입력이 이어지지 않는지는 검증 테스트를 찾지 못함. |
| RQA-0425 | B | KEEP_AI | unit/test_hero_stage.gd · test_quest_grays_and_freezes_and_defeat_plays_once | 긴급 요청 시 회색·정지는 검증되나 '조우 직후' 긴급 발생 시퀀스는 expect 없음 (중앙 기록 NOT RUN 과 일치). |
| RQA-0316 | B | KEEP_HUMAN | integration/test_ending_playback_flow.gd · test_pending_choice_is_recoverable_and_protected | 보호 판정과 손상 저장 바이트 불변은 검증. '아직 끝나지 않은 모험' 창과 취소·결말 선택 버튼 동작은 UI 확인 필요. |
| RQA-0317 | B | KEEP_HUMAN | integration/test_ending_scene_flow.gd · test_manual_next_steps_once_and_stale_signal_is_ignored | 수동 다음 1컷과 뒤늦은 신호 무시는 검증. 클리어·게임오버 후 전 과정과 키 연타 체감은 expect 없음. |
| RQA-0320 | B | KEEP_AI |  | 차단 버튼 노출, 재접속 후 POST 재생, 선반 가방 중복 표시, POST 차단 화면을 검증하는 expect 를 찾지 못함. |
| RQA-0321 | B | KEEP_HUMAN |  | 판매 60% 달성 가능성·변별력은 실제 판 측정 항목이라 자동 expect 로 검증 불가 (신규 밸런스 시뮬레이션 금지). |
| RQA-0322 | B | KEEP_HUMAN |  | 긴급 요청 성공률 공정성·납득도는 측정과 체감 항목이라 자동 검증 대상이 아님. |
| RQA-0323 | B | KEEP_HUMAN |  | 완벽 정리 6회 난이도는 던전별 측정 항목이라 자동 expect 로 검증되지 않음. |
| RQA-0324 | B | KEEP_HUMAN |  | 자동 정리 20% 달성 가능성 실제 비율 측정 항목이라 자동 expect 대상이 아님. |
| RQA-0325 | B | KEEP_HUMAN | integration/test_ending_settlement.gd · test_portal_items_count_for_perfect_and_tail | F05 판정 규칙 단위는 검증되나 조각 F01~F05 획득 난이도는 던전 2·4·6·8·10 실측 항목이라 자동 대체 불가. |
| RQA-0326 | B | KEEP_AI |  | 기존 플레이 회귀 중 주문서 정리 문구·자동 정리 화면·창고·증강·수면 화면 변화 없음을 직접 검증하는 expect 를 찾지 못함. |
| RQA-0327 | B | KEEP_AI | integration/test_ending_settlement.gd · test_fault_during_meta_write_keeps_journal_then_recovers_once | SP·엔딩·조각 1회 반영은 fault 주입으로 검증. 실제 프로세스 강제 종료 후 재실행과 판 파일 정리 여부는 expect 로 확인되지 않음. |
| RQA-0328 | B | KEEP_HUMAN | integration/test_ending_settlement.gd · test_real_default_mode_can_collect_four_families | F04 획득 가능성만 검증. 던전 1~8 실제 빈도 측정은 자동 대체 불가. |
| RQA-0329 | B | KEEP_HUMAN | integration/test_ending_settlement.gd · test_portal_items_count_for_perfect_and_tail | 포털 대기 아이템이 완벽 정리·F05 판정에 포함되는 규칙은 검증. 회수 후 수면 종료 집계 비교는 실제 플레이 측정 항목. |
| RQA-0214 | C | EXCLUDE_AUTO | tests/integration/test_item_category_r01.gd · test_category_neutral_extras_take_mixed_items_but_never_scrolls | M04 추가 2개 획득을 expect 로 직접 검증. 걸음은 v22_walk_sec=0.5 로 주입하므로 실제 걷기 입력은 아님 |
| RQA-0216 | C | EXCLUDE_AUTO | tests/integration/test_sim_runtime_m06_speed.gd · test_sim_m06_caps_at_five_and_respects_bag_room | 직접 줍기 주변 추가 5개 상한, 범위 경계, 주문서 제외를 expect 로 검증. 최근 3초 경로 만료(v22_record_path 3.0s)는 expect 미검증 |
| RQA-0219 | C | EXCLUDE_AUTO | tests/integration/test_item_augment_step06.gd · test_p03_item_neutral_augments_still_work_with_new_items | 가방 가득 찬 상태의 이동 보너스 +20% 와 빈 상태 0 을 수치로 검증 |
| RQA-0222 | C | EXCLUDE_AUTO | tests/integration/test_item_category_r01.gd · test_same_kind_effects_in_every_category | 같은 종류 최대 4개 자동 추가 보관을 선반 총수와 가방 잔여로 직접 검증 |
| RQA-0223 | C | EXCLUDE_AUTO | tests/integration/test_item_category_r01.gd · test_same_kind_effects_in_every_category | 가방 만차에서 바닥 클릭 시 같은 품목만 선반으로 전송되고 다른 품목은 남는 상태를 직접 검증 |
| RQA-0224 | C | EXCLUDE_AUTO | tests/integration/test_item_category_r01.gd · test_same_kind_effects_in_every_category | 가득 찬 가방 보관 시 주변 선반 분배를 수치로 검증. 원장 문구에 없는 상한 8개는 6개 이하 사례만 검증됨 (정본 확인 권고) |
| RQA-0225 | C | EXCLUDE_AUTO | tests/unit/test_augment_v22_effects.gd · test_o01_o04_take_o05_multipliers | 같은 종류 있는 선반 보관 거리 1.5 배와 미존재 시 1.0 을 수치로 검증 (integration r01 AUG-O01 도 동일) |
| RQA-0226 | C | EXCLUDE_AUTO | tests/integration/test_augment_v22_qa_fix.gd · test_shelf_edge_pickup_and_single_shelf_completion | 선반 가득 참 시 O02 충전 2 를 실제 적재 경로로 검증. 다음 줍기 추가 2개는 r01 test_category_neutral_extras 의 O02 MIX 로 검증 |
| RQA-0227 | C | EXCLUDE_AUTO | tests/unit/test_augment_v22_effects.gd · test_o03_streak_starts_on_second_store_to_same_shelf | 2회째부터 시작과 선반 변경 시 리셋을 직접 검증. 3초 지속시간은 이 expect 에서 미검증 |
| RQA-0228 | C | EXCLUDE_AUTO | tests/unit/test_augment_v22_effects.gd · test_o01_o04_take_o05_multipliers | 한 품목 2개 이상 선반의 거리 2배와 1개일 때 1배를 수치로 검증 |
| RQA-0229 | C | EXCLUDE_AUTO | tests/unit/test_augment_v22_effects.gd · test_o01_o04_take_o05_multipliers | 단일 품목 선반 꺼내기 2배와 혼합 선반 1배를 검증 |
| RQA-0231 | C | KEEP_AI | tests/integration/test_item_category_r01.gd · test_same_kind_effects_in_every_category | 대체 선반 선택 헬퍼 반환만 검증. 가득 찬 선반 조건(storage_room.gd 1388 행)과 실제 적재 결과는 expect 로 검증되지 않음 |
| RQA-0236 | C | EXCLUDE_AUTO | tests/integration/test_item_category_r01.gd · test_request_effects_in_every_requestable_category | 요청 물건 보유 시에만 +45% 를 수치로 검증. test_step06_d05 도 보유 조건을 검증 |
| RQA-0237 | C | EXCLUDE_AUTO | tests/integration/test_item_category_r01.gd · test_request_effects_in_every_requestable_category | 선반에서 요청 물건을 꺼내면 전달되고 다른 물건은 가방에 남는 상태를 검증. 이 테스트는 battle_index=1 (일반 전투) 기준 |
| RQA-0238 | C | EXCLUDE_AUTO | tests/integration/test_augment_v22_remaining.gd · test_d07_streak_break_save_restore_and_shelf_delivery | 연속 배달 성공 N 에서 자동 전달 N-1 (spec 표와 일치)을 검증. r01 AUG-D07 은 streak=2 에서 1개 전달을 검증. 원장 문구 '2회 연속 성공' 의 효과 수치는 원장에 명시되지 않아 정본 문구 보강 권고. R05 가 말한 3회 기준 불일치는 SP 지급 3회 기록을 오해한 것으로 보임 |
| RQA-0239 | C | EXCLUDE_AUTO | tests/integration/test_item_augment_step06.gd · test_p03_item_neutral_augments_still_work_with_new_items | 새 물건 5개 적재 시 가장 긴 쿨타임 -2초를 수치로 검증. 같은 테스트의 unit test_a01_bonus_after_five_new_stores 가 5개 기준을 검증. 대상은 storage_room 의 4개 스킬 중 가장 긴 쿨타임 |
| RQA-0241 | C | EXCLUDE_AUTO | tests/integration/test_item_augment_step06.gd · test_p03_item_neutral_augments_still_work_with_new_items | 6번째 새 물건 직접 수거에서 줍기 범위 3배를 검증. 원장 기록의 '10개 · 9개 차단 경계' 기준은 테스트 코드에서 찾지 못함 (A06 의 10개와 혼동으로 보임). 원장 기준 6개가 확정 기획과 일치 |
| RQA-0243 | C | EXCLUDE_AUTO | tests/integration/test_item_category_r01.gd · test_same_kind_effects_in_every_category | 8번째 신규 보관 발동과 같은 종류만 소환을 수치로 검증. 거리 제한 없음은 qa_fix test_shelf_edge_pickup_and_single_shelf_completion 의 A05 no distance limit 으로 검증 |
| RQA-0244 | C | EXCLUDE_AUTO | tests/integration/test_augment_v22_manual_qa.gd · test_a06_tenth_deposit_starts_the_timed_remote_pick | 새 물건 10개 적재 시 5초 원격 줍기 시작과 9개 미발동을 expect 로 검증. 5초 지속 수치는 SECONDS 상수로만 확인됨 |
| RQA-0245 | C | MISMATCH | tests/integration/test_item_category_r01.gd · test_same_kind_effects_in_every_category | 문서 불일치. 원장 기대 문구 '배달 성공' 대 확정 기획 표 A07 '마법 5회 사용마다' 및 구현 · 테스트 (마법 5회). 원장 문구 정정 필요 (제품 결함 아님) |
| RQA-0246 | C | EXCLUDE_AUTO | tests/unit/test_augment_v22_effects.gd · test_m02_m05_r01_move_bonus | 바닥 70% 이상 +25% 를 수치로 검증. 70% 경계는 test_item_augment_step06 의 ceili(limit*0.7) 로 검증 |
| RQA-0247 | C | EXCLUDE_AUTO | tests/integration/test_item_category_r01.gd · test_category_neutral_extras_take_mixed_items_but_never_scrolls | 같은 낙하 사고 (incident_id) 물건 중 최대 3개 추가 획득을 수치로 검증 |
| RQA-0249 | C | MISMATCH | tests/integration/test_item_category_r01.gd · test_category_neutral_extras_take_mixed_items_but_never_scrolls | 문서 불일치. 원장 기대 '쓰러진 물건을 선반에 적재' 대 확정 기획 R04 '낙하물 최대 5개 보자기로 자동 회수' 및 테스트 (보자기 5개). 원장 문구 정정 필요 |
| RQA-0250 | C | MISMATCH | tests/integration/test_item_augment_step06.gd · test_p03_item_neutral_augments_still_work_with_new_items | 문서 불일치 (수치). 원장 70% 대 확정 기획 표 '한계 80% 도달 시 10초간 입고 정지' 및 구현 economy_manager 834 행 (floor_n*10 < limit*8) 과 테스트 (0.8) 모두 80%. 원장 문구 정정 필요 |
| RQA-0251 | C | EXCLUDE_AUTO | tests/integration/test_game_over_flow.gd · test_r06_timeout_defeats_once_and_stops_the_run | 바닥 한계 초과 시 R06 유예 시작 (qa_fix test_r06_holds_and_delivers_one_intake 의 'R06 freezes battle timer and intake' 와 함께) 및 15초 후 패배를 검증 |
| RQA-0252 | C | EXCLUDE_AUTO | tests/integration/test_gameplay_step05.gd · test_step05_r07_blocks_one_accident_then_waits_sixty_seconds | R07 의 낙하 1회 방지와 60초 대기를 수치로 검증. 원장 문구 '쓰러진 물건을 직접 줍기' 는 test_game_over_flow 의 R07 회수 (picked up by hand) 와 부합하지만, 원장이 확정 효과 (낙하 방지) 를 적지 않으므로 문구 보강 권고 |
| RQA-0253 | C | KEEP_AI |  | 대응 expect 없음. A01 apply 는 find_same·auto_pick·auto_sort·time_stop 만 대상으로 하고 대시를 제외하지만 이 제외를 검증하는 assert 가 없음 |
| RQA-0254 | C | EXCLUDE_AUTO | tests/unit/test_augment_v22_draw.gd · test_cov16_blocked_cards_follow_the_owned_skills | 대시만 보유 시 A01 이 후보에서 빠지는 것을 수치 (목록 일치) 로 검증 |
| RQA-0255 | C | KEEP_AI |  | A03 직접 줍기 범위 증가는 step06 과 r01 에서 직접 줍기 경로만 검증. 자동 줍기에서 범위 증가가 적용되지 않음을 검증하는 non-support assert 없음 (tests/support 의 manual_qa_augment_actions 는 _record 기록이며 expect 아님) |
| RQA-0256 | C | KEEP_AI |  | A03 자동 줍기 범위 증가 제외를 검증하는 expect 없음 (tests/support 의 _record 는 expect 아님) |
| RQA-0257 | C | KEEP_AI |  | 직접 수거 실패 시 A03 충전 유지는 tests/support/manual_qa_augment_actions.gd 의 _record('A03_fail_keeps_charge') 에만 있고 expect 로 검증되지 않음 |
| RQA-0258 | C | EXCLUDE_AUTO | tests/unit/test_augment_v22_draw.gd · test_cov16_blocked_cards_follow_the_owned_skills | 마법 스킬 2종 미만에서 A04 제외, 2종 이상에서 후보 허용을 수치 (목록 일치) 로 검증. 원장의 '수동 스킬' 용어는 확정 기획 표현 '대시 외 마법' 과 달라 용어 정정 권고 (제품 결함 아님) |
| RQA-0259 | C | MISMATCH | tests/integration/test_gameplay_step05.gd · test_step05_d06_delivers_only_the_wanted_item_even_in_boss_fights | 문서 불일치. 원장 11-07 은 D06 보스 · 중간보스 요청 적용 제외를 기대하나, 확정 기획 표 D06 에는 보스 제외 문구가 없고 테스트는 보스전에서 적용됨을 검증. 제외 근거 확인 필요 (대표 · 기획 확인) |
| RQA-0260 | C | EXCLUDE_AUTO | tests/integration/test_item_augment_step06.gd · test_p03_item_neutral_augments_still_work_with_new_items | 가득 찬 가방에서 마지막 직접 적재 선반만 M07 대상이 됨을 검증. v22_on_direct_store 로 기록되는 경로를 사용 |
| RQA-0261 | C | EXCLUDE_AUTO | tests/unit/test_quest_stock_phase2.gd · test_m07_reference_shelf_survives_run_dict_round_trip | 저장 사전 왕복 후 기준 선반 복원을 검증 (B-12-4-09 해소 기록과 일치) |
| RQA-0262 | C | EXCLUDE_AUTO | tests/integration/test_item_augment_step06.gd · test_p03_item_neutral_augments_still_work_with_new_items | 바닥 한계 80% 도달만으로 R05 가 스스로 발동함을 검증. 기준값 80% 는 확정 기획과 일치 (원장 70% 문구 오류는 10-40 에서 별도 기록) |
| RQA-0263 | C | KEEP_AI |  | 보조 적재로 인한 재귀 발동 방지 (R05 활성 중 재발동 안 함) 를 검증하는 expect 없음. economy_manager 834 행의 timers.has 검사는 테스트되지 않음 |
| RQA-0264 | C | MISMATCH | tests/integration/test_augment_v22_qa_fix.gd · test_r06_holds_and_delivers_one_intake | 문서 불일치 (수치). 원장 '8초간 입고 및 진행 정지' 대 확정 기획 표 R06 '15초간 게임오버 유예' 및 구현 · 테스트 (15초). 8초 근거 없음. 정정 필요 |
| RQA-0265 | C | KEEP_AI | tests/integration/test_augment_v22_qa_fix.gd · test_r06_holds_and_delivers_one_intake | 창고 정리 (선반 드롭) 는 검증되지만 이동 가능 여부는 expect 로 검증되지 않음 |
| RQA-0266 | C | EXCLUDE_AUTO | tests/integration/test_game_over_flow.gd · test_r06_timeout_defeats_once_and_stops_the_run | R06 성공 (생존 시 전투 재개) 과 실패 (시간 초과 패배) 처리를 expect 로 모두 검증 |
| RQA-0267 | C | EXCLUDE_AUTO | tests/integration/test_augment_v22_qa_fix.gd · test_r06_holds_and_delivers_one_intake | 보류된 입고가 정확한 수량으로 한 번만 들어오고 중복 · 유실이 없음을 검증 |
| RQA-0268 | C | EXCLUDE_AUTO | tests/unit/test_augment_v22_effects.gd · test_r06_last_chance_once_per_run | 판당 1회 제한을 expect 로 직접 검증 |
| RQA-0269 | C | KEEP_AI | tests/unit/test_augment_v22_a_series.gd · test_a01_bonus_after_five_new_stores | A01 재적재 미진행과 O02 재적재 미충전 (qa_fix) 은 검증되지만 A03 재수거 미갱신 등 전체 반복 충전 방지는 검증되지 않음 (부분 검증) |
| RQA-0270 | C | KEEP_AI | tests/integration/test_augment_v22_qa_fix.gd · test_sold_uid_high_watermark_survives_repeated_resume | save 키 first_pick · first_store 는 존재하나 복원 후 기존 UID 기록이 남는지 직접 assert 하는 테스트 없음 (새 UID 만 확인) |
| RQA-0271 | C | KEEP_AI | tests/integration/test_item_augment_step06.gd · test_p03_item_neutral_augments_still_work_with_new_items | 자동 정리와 보조 줍기의 횟수 미증가만 검증. 자동화 · 증강 전체 연쇄 조합의 무한 연쇄 방지는 검증되지 않음 |
| RQA-0272 | C | KEEP_AI |  | 빌드 조합 (M01·M02·M03·M05·M07) 의 결과를 검증하는 expect 없음. 개별 효과만 검증됨 |
| RQA-0273 | C | KEEP_AI |  | 운반 집중 빌드 조합 결과를 검증하는 expect 없음 |
| RQA-0274 | C | KEEP_AI |  | 정리 집중 빌드 조합 결과를 검증하는 expect 없음 |
| RQA-0275 | C | KEEP_AI |  | 배송 집중 빌드 조합 결과를 검증하는 expect 없음 |
| RQA-0276 | C | KEEP_AI |  | 마법 집중 빌드 조합 결과를 검증하는 expect 없음 |
| RQA-0277 | C | KEEP_AI |  | 위기 집중 빌드 조합 결과를 검증하는 expect 없음 |
| RQA-0278 | C | KEEP_AI |  | 기동 + 운반 조합의 결과를 검증하는 expect 없음 |
| RQA-0279 | C | KEEP_AI |  | 정리 + 마법 조합의 결과를 검증하는 expect 없음 |
| RQA-0280 | C | KEEP_AI |  | 배송 + 위기 조합의 결과를 검증하는 expect 없음 |
| RQA-0281 | C | KEEP_AI |  | 자동화 영구 스킬 + 추가 수거 증강 조합의 결과를 검증하는 expect 없음 |
| RQA-0282 | C | KEEP_AI |  | 자동화 영구 스킬 + 추가 적재 증강 조합의 결과를 검증하는 expect 없음 |
| RQA-0283 | C | KEEP_AI |  | '에픽' 은 원장 용어 (확정 기획은 전설) 이고 다수 전설 증강 동시 보유 시나리오의 expect 가 없음. test_augment_v22_draw 의 epic 은 제안 풀 소진 검사임 |
| RQA-0284 | C | EXCLUDE_AUTO | tests/integration/test_item_category_r01.gd · test_stacked_effects_neither_repeat_nor_drop | 여러 증강 동시 발동 시 픽 수 · 충전 소모와 저장 수량이 중복 · 유실 없이 맞는지 수치로 검증 |
| RQA-0285 | C | KEEP_HUMAN |  | 과도한 자동화로 직접 조작이 불필요해지는지는 플레이 체감 판단이므로 자동 검증 대상이 아님 |
| RQA-0286 | C | KEEP_HUMAN |  | 프레임 저하 여부는 실기 성능 체감 확인 대상. 기존 tests/perf 의 expect 가 후반부 대량 아이템 프레임 기준을 직접 검증하는지 확인되지 않음 |
| RQA-0176 | D | EXCLUDE_AUTO | tests/integration/test_skill_balance_final.gd · test_approved_costs_and_effects_by_level | 레벨당 +2 증분 수치 검증. 총 8 은 scripts/storage/carry_rules.gd BASE_BAG=2 로 성립 (expect 에 총합 직접 없음) |
| RQA-0177 | D | EXCLUDE_AUTO | tests/integration/test_skill_balance_final.gd · test_approved_costs_and_effects_by_level | 레벨당 +10초 증분 검증. 기본 60초 값은 expect 에 없음 (미검증 주석) |
| RQA-0178 | D | KEEP_HUMAN | tests/integration/test_skill_balance_final.gd / tests/integration/test_active_skills.gd · test_cov16_buy_button_and_enter_spend_points_exactly_once; tests/unit/test_magic_light.gd test_purchase_needs_sp_gain_first | Enter 구매 · 선행 잠김 로직은 검증되나 트리 배치 · 상세 패널 · 잠김 표시는 화면 확인 필요 |
| RQA-0179 | D | MISMATCH | tests/unit/test_skill_tree.gd · test_every_skill_connects_to_the_single_root | 문서 불일치: 같은 아이템 찾기 선행 문서='대시 1' vs data requires=pickup_skill(줍기 범위), 기획서 5.4 표도 '줍기 범위 1'. 묶음 문서 3개 vs 기획서 5.4 표 5개 묶음 (이동·탐색/루트·긴급·생존/보관·정리/자동화/경영). 구현 5묶음이 기획서와 일치, 체크리스트 문구가 오래됨 |
| RQA-0180 | D | EXCLUDE_AUTO | tests/unit/test_skill_focus.gd · test_arrows_move_skill_selection_even_with_menu_button_focused | ←→ 가 스킬 선택을 움직이고 메뉴 포커스를 쓰지 않음을 실제 입력 이벤트로 검증 |
| RQA-0181 | D | EXCLUDE_AUTO | tests/unit/test_skill_keys.gd · test_skill_reset_has_no_shortcut_and_needs_two_selections; test_cov10_skill_reset_needs_a_second_confirm_and_never_runs_twice | 단축키 없음, R 무반응, 두 번 확정, 환급과 수수료를 키 · 마우스 실제 입력으로 검증. 맨 아래에서 시작하는 위치 연출은 DOWN 반복 도달로 확인 |
| RQA-0182 | D | KEEP_AI | autoload/meta_service.gd (bank) + tests/unit/test_meta.gd · (대응 expect 없음 for rebirth_pts; bank 호출 전부 rebirth_pts=0) | 남은 SP 합산은 test_sp_gain_settlement_with_carry_over 로 일부 검증되나 환생 포인트가 영구 포인트에 합산되는 expect 없음 |
| RQA-0183 | D | KEEP_HUMAN | tests/integration/test_ui_screens_step04.gd · test_step04_every_skill_has_its_own_icon_file; test_step04_codex_skill_is_hidden_until_unlocked_then_shows_its_icon | 파일 존재와 해금 전 숨김만 검증. 노드 아이콘의 일반 · 잠김 표시 상태는 화면 확인 필요 |
| RQA-0184 | D | MISMATCH | tests/integration/test_skill_balance_final.gd · test_approved_costs_and_effects_by_level | 문서 불일치: 체크리스트 1/4/8 vs data·test·기획서 5.4 (1·8·32). 효과 %는 일치, 선행 없음 일치 |
| RQA-0185 | D | MISMATCH | tests/integration/test_skill_balance_final.gd · test_approved_costs_and_effects_by_level | 문서 불일치: 체크리스트 4/8/12 vs 4/16/48 (data·test·5.4). 선행 sp_gain 일치 |
| RQA-0186 | D | MISMATCH | tests/integration/test_skill_balance_final.gd / tests/integration/test_active_skills.gd · test_approved_costs_and_effects_by_level; test_active_skill_bar_bottom_right_with_keys_and_cooldown | 문서 불일치: 체크리스트 8/16 vs 8/32. Shift 단축키와 쿨타임은 검증됨 |
| RQA-0187 | D | MISMATCH | tests/integration/test_skill_balance_final.gd · test_approved_costs_and_effects_by_level | 문서 불일치: 체크리스트 4/8/12/16 vs 4/16/48/80 |
| RQA-0188 | D | MISMATCH | tests/integration/test_skill_balance_final.gd · test_approved_costs_and_effects_by_level | 문서 불일치: 체크리스트 8/10/14 vs 8/20/56. 선행 줍기 범위 일치 |
| RQA-0189 | D | KEEP_HUMAN | tests/integration/test_skill_balance_final.gd / tests/unit/test_skill_tree.gd · test_approved_costs_and_effects_by_level; test_every_skill_connects_to_the_single_root | SP 16 과 선행 일치. '노랗게 표시' 는 색 · 화면 표시라 화면 확인 필요 |
| RQA-0190 | D | MISMATCH | tests/integration/test_skill_balance_final.gd · test_approved_costs_and_effects_by_level | 문서 불일치: 체크리스트 10/20 vs 8/24 |
| RQA-0191 | D | MISMATCH | tests/integration/test_skill_balance_final.gd · test_approved_costs_and_effects_by_level | 문서 불일치: 체크리스트 6/12/18 vs 4/16/48 |
| RQA-0192 | D | MISMATCH | tests/integration/test_skill_balance_final.gd · test_approved_costs_and_effects_by_level | 문서 불일치: 체크리스트 12/24/36 vs 8/32/96 |
| RQA-0193 | D | MISMATCH | tests/integration/test_skill_balance_final.gd · test_approved_costs_and_effects_by_level | 문서 불일치: 체크리스트 6/12/18 vs 6/24/72. 효과 +5/+10/+15 일치 |
| RQA-0194 | D | MISMATCH | tests/integration/test_skill_balance_final.gd · test_approved_costs_and_effects_by_level | 문서 불일치: 체크리스트 10/20/30 vs 6/24/72 |
| RQA-0195 | D | MISMATCH | tests/integration/test_skill_balance_final.gd · test_approved_costs_and_effects_by_level | 문서 불일치: 체크리스트 8/16/24 vs 4/16/48 |
| RQA-0196 | D | MISMATCH | tests/integration/test_skill_balance_final.gd · test_approved_costs_and_effects_by_level | 문서 불일치: 체크리스트 5단계 6/9/12/15/18 vs data·test·5.4 3단계 6/24/72 (최대 3) |
| RQA-0197 | D | MISMATCH | tests/integration/test_skill_balance_final.gd · test_approved_costs_and_effects_by_level | 문서 불일치: 체크리스트 30 SP vs 20 SP |
| RQA-0198 | D | MISMATCH | tests/integration/test_skill_balance_final.gd · test_approved_costs_and_effects_by_level; test_time_stop_is_halved_in_a_boss_battle | 문서 불일치: 체크리스트 15/25/40 vs 10/40/120. 보스 절반 규칙은 검증됨 |
| RQA-0199 | D | MISMATCH | tests/integration/test_skill_balance_final.gd · test_approved_costs_and_effects_by_level | 문서 불일치: 체크리스트 8/16/24 vs 8/32/96 |
| RQA-0200 | D | MISMATCH | tests/integration/test_skill_balance_final.gd · test_approved_costs_and_effects_by_level | 문서 불일치: 체크리스트 2단계 12/24 vs 3단계 12/48/144 |
| RQA-0201 | D | MISMATCH | tests/integration/test_skill_balance_final.gd · test_approved_costs_and_effects_by_level | 문서 불일치: 체크리스트 8/16/24 vs 8/32/96 |
| RQA-0202 | D | MISMATCH | tests/integration/test_skill_balance_final.gd · test_approved_costs_and_effects_by_level | 문서 불일치: 체크리스트 6/12/18 vs 6/24/72 |
| RQA-0203 | D | MISMATCH | tests/integration/test_skill_balance_final.gd · test_approved_costs_and_effects_by_level | 문서 불일치: 체크리스트 1단계 12 vs 3단계 8/24/64 |
| RQA-0205 | D | MISMATCH | tests/integration/test_skill_balance_final.gd · test_approved_costs_and_effects_by_level | 문서 불일치: 체크리스트 12/24/36 vs 8/32/96 |
| RQA-0206 | D | MISMATCH | tests/integration/test_skill_balance_final.gd · test_approved_costs_and_effects_by_level | 문서 불일치: 체크리스트 1단계 12 vs 3단계 8/24/64 |
| RQA-0209 | D | MISMATCH | tests/integration/test_skill_balance_final.gd · test_approved_costs_and_effects_by_level | 문서 불일치: 체크리스트 10/20/30 vs 10/40/120 |
| RQA-0210 | D | MISMATCH | tests/integration/test_skill_balance_final.gd · test_approved_costs_and_effects_by_level | 문서 불일치: 체크리스트 8/16/24 vs 6/24/72 |
| RQA-0303 | D | MISMATCH | tests/integration/test_codex_screen.gd · test_arrows_move_cells_and_tab_switches_tabs | 문서 불일치: 체크리스트 '←→로 탭 전환' vs 구현 · 테스트 Tab 탭 전환 (←→는 칸 이동, scripts/ui/codex_panel.gd L591-595) |
| RQA-0304 | D | MISMATCH | tests/unit/test_codex.gd / tests/integration/test_codex_screen.gd · test_found_items_show_name_and_unknown_items_stay_hidden | 문서 표현 불일치: 체크리스트 '얻은 것만 나온다' vs 구현 전체 칸 표시 + 미획득은 ??? (이름 숨김은 검증됨) |
| RQA-0306 | D | KEEP_AI | tests/integration/test_codex_screen.gd · test_arrows_move_cells_and_tab_switches_tabs | ESC 닫힘만 검증. ↑↓ 는 칸 이동(_move)이며 스크롤 동작 expect 없음, P(pause) 닫힘 미검증 |
| RQA-0307 | D | EXCLUDE_AUTO | tests/unit/test_codex.gd · test_codex_records_each_discovery_once_and_persists | 저장 후 load_meta 재로드로 기록 유지 검증 (같은 프로세스 재로드, 실제 재기동 아님) |
| RQA-0310 | D | KEEP_AI | tests/integration/test_codex_replay_keyboard.gd · test_keyboard_reaches_replay_and_cancel_returns_to_list; test_cov10_replay_button_plays_the_scene_and_returns_to_the_same_card | Tab 탭 전환과 버튼 포커스는 검증. 키보드 Enter 재생 경로의 장면 전환은 테스트가 제외 (재생은 클릭으로만 검증) |
| RQA-0312 | D | EXCLUDE_AUTO | tests/integration/test_codex_replay_keyboard.gd / tests/integration/test_ending_playback_flow.gd · test_cov10_replay_button_plays_the_scene_and_returns_to_the_same_card; test_replay_refused_for_unowned_and_t00 | 보유 조건, N00 특별판 버튼은 T00 보유 시만 표시 (codex_panel.gd L706), 재생 후 같은 칸 복귀, 기록 불변 검증. 특별판 카드 = epilogue 가정 |
| RQA-0313 | D | KEEP_AI | tests/integration/test_true_ending_confirm_flow.gd / tests/integration/test_codex_replay_keyboard.gd · test_post_cutscene_is_part_b_and_codex_replay_stays_read_only; test_cov20_prologue_replay_skipped_by_esc_returns_to_the_card_then_closes | T00 전체 재생 컷 수 정확성 미검증, T00 건너뛰기 후 복귀는 프롤로그(cov20)만 검증, 키보드 실행 장면 미검증 |
| RQA-0116 | E | EXCLUDE_AUTO | tests/unit/test_quest_timing.gd · test_quest_items_exclude_junk_and_scroll | 물약 줄 포함과 잡템 미요청을 expect 가 직접 검증한다. 요청 대상 5분류 중 물약 · 무기 · 방어구만 허용. |
| RQA-0117 | E | KEEP_AI | tests/unit/test_quest_fit.gd · test_long_time_limit_does_not_drop_quests | 테스트는 전투 번호 기준 배치만 검증하고, 문서의 '남은 전투 시간 부족 시 미시작' 조건은 expect 에 없다. 구현 확인 필요 (불일치 가능성 있음). |
| RQA-0119 | E | KEEP_AI | tests/unit/test_urgent_category_delivery.gd · test_non_target_item_is_rejected_and_quantity_unchanged | 요청 외 아이템 거부와 수량 불변만 확인. 포탈이 뱉어 맵 바닥으로 날리는 동작 및 '빨려 들어감' 연출은 expect 에 없다. 테스트는 컨트롤러 계층에서 거부 아이템이 전달 공간에 남는다고 봄 (UI 계층 확인 필요). |
| RQA-0120 | E | KEEP_AI | tests/integration/test_gameplay_step05.gd · test_step05_new_request_scatters_the_delivery_shelf_without_losing_items | 흩어짐 상태 전이는 검증되나, 안내 문구 "요청이 시작되어 판매 영역의 아이템 N개가 맵에 흩어졌어요" 는 어떤 expect 에도 없다 (dungeon_ui.gd:1346 에만 존재). |
| RQA-0121 | E | EXCLUDE_AUTO | tests/integration/test_game_over_flow.gd · test_failed_request_collapses_hero_without_game_over | 시간 초과 실패=쓰러짐(게임오버 아님)과 성공 시 SP 지급을 expect 가 직접 검증한다. 시간 초과 경로는 time_limit 0 으로 트리거한다 (실제 시간 경과 연출은 미확인). |
| RQA-0122 | E | MISMATCH | tests/unit/test_quest_timing.gd · test_short_quest_collapses_the_hero_at_once | 문서: 후보 부족 시 요청이 나오지 않고 '대기'. 테스트/구현(0.11.0): 요청을 만들지 않고 즉시 실패(쓰러짐), 대기열에 남지 않음. 문서가 구형 사양일 가능성, 또는 V019-QA-02 FAIL 과 연계된 제품 결함 여부 확인 필요. test_stock_2 / test_stock_8 도 같은 방향. |
| RQA-0124 | E | MISMATCH | tests/unit/test_quest_timing.gd · test_dungeon_battles_and_quests_0_7_3 | 문서: 제한 시간 = 던전 기본값 + 수량 2 초과분 1개당 2초 + 스킬 + 증강. 테스트 및 구현 (dungeon_flow.gd quest_spec): 기본값 + 요청 제한시간 스킬 + 증강 (수량 항 없음). 문서 수식이 현행과 다름 (문서 불일치). |
| RQA-0125 | E | EXCLUDE_AUTO | tests/unit/test_meta.gd · test_fail_limit_skill_reduces_collapse_drop | 기본 50% 와 스킬·증강 감소를 수치로 직접 검증한다. |
| RQA-0126 | E | KEEP_AI |  | '전투마다 입고가 생긴다' 와 '입고 목록에 물약 최소 1개' 를 전투 단위로 직접 assert 하지 않는다. ensure_potion 의 count 0 = 최소 1개 규칙은 test_quest_supply.gd 에서 검증되나, 실제 입고 생성 경로 확인은 부족. |
| RQA-0127 | E | MISMATCH | tests/unit/test_quest_timing.gd · test_start_drop_only_dungeon_one_kit | 문서: 던전 1 첫 전투 입고는 고정 목록. 테스트: 시작 꾸러미는 고정 3종 + 무작위 2개 (총 5). '고정' 범위가 다르다. 문서 정의 재확인 필요. |
| RQA-0128 | E | MISMATCH | tests/integration/test_game_over_flow.gd · test_game_over_goes_straight_to_the_g00_ending_without_overlay | 임계값 35 초과 (36 개 시 게임오버) 는 unit/test_meta.gd test_floor_overflow_at_forty_items 와 일치 (expect 35 ok / 36 game over). 그러나 문서의 '게임오버 화면'과 달리 구현·테스트는 별도 화면 없이 G00 엔딩으로 바로 넘어간다. 또한 test_game_over_flow.gd 주석은 '40개 기준' 으로 적혀 있어 주석 불일치 (본문은 36). |
| RQA-0129 | E | EXCLUDE_AUTO | tests/integration/test_game_over_flow.gd · test_failed_request_collapses_hero_without_game_over | 긴급 요청 실패가 게임오버가 아님을 상태값으로 직접 검증. 선반 아이템 낙하량은 test_gameplay_step05.gd test_cov14_collapse_protections_block_one_drop_each 의 낙하 계산식으로 확인. |
| RQA-0131 | E | MISMATCH | tests/unit/test_augment_rules.gd · test_collapse_augment_invalid_at_zero_drop | 문서: 쓰러짐 낙하 비율 최소 20%. 테스트 및 구현 (meta_service.gd collapse_drop_ratio: maxf(0.0, ...)): 하한 0%. 제품 결함 후보 (D12 와 연계, 별도 이관 대상). 제품 수정 금지 범위. |
| RQA-0132 | E | KEEP_AI | tests/integration/test_pause.gd · (메뉴 항목 목록 검증 함수 없음) | 일시정지 메뉴의 '계속하기 · 설정 · 도감 · 메인 메뉴로 · 환생 (던전 2 이상)' 항목 구성과 환생 노출 조건을 expect 가 직접 검증하지 않는다. |
| RQA-0133 | E | KEEP_AI |  | '마지막 저장 지점에서 이어할 수 있다' 안내 문구 존재 여부는 테스트 없음 (pause_menu.gd:44 주석만 존재). |
| RQA-0134 | E | KEEP_AI |  | '두 번 눌러야 확정' 입력 동작과 던전 2 이상 조건을 expect 가 확인하지 않는다. |
| RQA-0135 | E | KEEP_AI | tests/integration/test_village_flow.gd · test_list_is_fixed_at_open_by_category_above_reserve | 판매 목록 내용(분류 ×개수)은 검증되나, 창 위치(오른쪽 위), '판매 끝내기' 버튼, Enter 안내 문구 부재(0.15.20)는 expect 에 없다. 화면 항목은 대표 확인 필요. |
| RQA-0136 | E | EXCLUDE_AUTO | tests/integration/test_village_flow.gd · test_listed_item_sells_and_list_shrinks | 목록 분류 판매와 목록 줄 감소를 expect 가 직접 검증한다. |
| RQA-0137 | E | KEEP_AI | tests/integration/test_village_flow.gd · test_unlisted_item_is_thrown_to_map | 미목록 아이템이 맵으로 던져지는 상태는 검증되나, '이건 아니잖아!' 대사 (dungeon_ui.gd:1259) 와 포탈 날아가는 연출은 expect 에 없다. |
| RQA-0138 | E | EXCLUDE_AUTO | tests/integration/test_village_flow.gd · test_empty_list_ends_village_at_once | 목록을 다 비우면 즉시 DONE 상태임을 직접 검증한다. |
| RQA-0140 | E | EXCLUDE_AUTO | tests/unit/test_village_sell_sp.gd · test_one_sp_per_configured_number_of_sold_items | 판매 5개마다 SP 1 증가를 판매 수 단위로 직접 검증한다. |
| RQA-0141 | E | EXCLUDE_AUTO | tests/integration/test_village_flow.gd · test_time_up_moves_leftovers_to_map | 제한 시간 종료 시 판매 종료를 상태로 직접 검증한다. |
| RQA-0142 | E | KEEP_AI |  | 마우스 버튼으로 중간 종료 후 나머지 보존 여부를 expect 가 확인하지 않는다 (입력 감각 · UI 항목). |
| RQA-0143 | E | EXCLUDE_AUTO | tests/integration/test_continue_flow.gd · test_continue_after_village_clear_starts_next_dungeon | 마을 종료 저장 후 이어하기가 다음 던전으로 이어짐을 상태로 직접 검증한다. 게임을 껐다 켜는 실제 절차는 자동 테스트 범위 밖이나 저장 복원 경로는 검증된다. |
| RQA-0287 | E | EXCLUDE_AUTO | tests/integration/test_save_flow.gd · test_save_then_restore_sp_failures_and_items | 던전 클리어 저장(dungeon_clear) 후 아이템 위치 · 보관 상태 · SP · 실패 횟수 복원을 직접 검증한다. 선반 배치 자체 (슬롯) 와 가방 구성은 STORED 상태 수준으로만 확인되어 부분 커버. |
| RQA-0288 | E | EXCLUDE_AUTO | tests/integration/test_continue_flow.gd · test_continue_after_village_clear_starts_next_dungeon | 마을 종료 저장 후 다음 던전 이어짐을 직접 검증한다. |
| RQA-0289 | E | MISMATCH | tests/integration/test_continue_flow.gd · test_corrupt_save_is_kept_and_returns_to_the_menu | 문서: 손상 저장은 새 게임으로 시작하고 안내 표시. 테스트: 메인 메뉴로 복귀하고 새 런은 시작하지 않으며 원본 보존. 동작 방향이 다르다. 안내 문구도 expect 에 없다. |
| RQA-0290 | E | EXCLUDE_AUTO | tests/save_safety/test_save_safety_v019_fix.gd · test_p0_01_confirmed_new_game_removes_every_candidate | '새 게임은 이전 저장을 지운다' 를 저장 후보 파일 삭제 결과로 직접 검증한다. |
| RQA-0291 | E | KEEP_AI |  | 선택창 저장 후 재실행 시 증강 후보 동일성 검증 테스트가 없다. 저장 백업 후 실기 확인 필요. |
| RQA-0292 | E | KEEP_AI |  | 리롤 횟수 · 비용의 저장 왕복 유지는 expect 가 직접 확인하지 않는다. |
| RQA-0293 | E | KEEP_AI | tests/save_safety/test_save_safety_v019_unsupported.gd · test_schema_1_and_5_still_load_and_rotate | 구형 판 (기존 증강 체계) 과 V2.2 판의 후보 · 횟수 · 수면 · 보유 증강 유지, 영구 스킬 · SP · 도감 불변을 두 버전 복제본으로 비교하는 expect 는 없다. 수동 복제본 검증 필요. |
| RQA-0294 | E | KEEP_HUMAN |  | 수면 중 종료 · 첫 증강 확정 후 종료 · 별도 복제 프로필에서 프로세스 강제 종료는 실제 게임 절차이므로 사람 확인이 필요하다. |
| RQA-0295 | E | KEEP_HUMAN | tests/save_safety/test_save_safety_v019_p3.gd · test_p3_sole_tmp_write_success_installs_and_retires_tmp | 라벨이 '(사람 확인, 실제 게임)' 이다. 임시본 단독 복구 로직은 단위 테스트가 있으나 실제 게임 이어하기 확인은 자동화 대체 불가. |
| RQA-0296 | E | KEEP_HUMAN | tests/save_safety/test_save_safety_v019_p3.gd · test_p3_pause_settlement_record_corrupt_blocks_resume_and_is_kept | 라벨이 '(사람 확인, 실제 게임)' 이다. 안내 표시와 재시도 버튼 동작은 화면 확인이 필요하다 (test_settle_failure_flow 의 재시도 버튼 expect 는 부분 근거). |
| RQA-0297 | E | KEEP_HUMAN | tests/save_safety/test_save_safety_v019_r4.gd · test_r4_06_directory_at_work_path_is_not_removed | 라벨이 '(사람 확인, 실제 게임)' 이고 정상 경로에서 재현 불가한 점검용 항목. 단위 근거는 있으나 실제 게임 확인 필요. |
| RQA-0298 | E | KEEP_AI | tests/save_safety/test_save_safety_v019_fix.gd · test_p1_01_unreadable_main_is_not_removed | 읽기 권한 차단 시 저장 보존은 검증되나, 새 게임 안내 · 권한 복구 후 이어하기 절차는 expect 에 없다. |
| RQA-0299 | E | EXCLUDE_AUTO | tests/integration/test_settle_failure_flow.gd · test_settle_failure_shows_error_blocks_ending_and_retry_pays_once | 정산 실패 시 새 게임 차단, 재시도 버튼, 지급 1회를 expect 가 직접 검증한다 (화면 문구도 포함). |
| RQA-0300 | E | KEEP_AI | tests/save_safety/test_save_safety_v019_unsupported.gd · test_cancel_on_unsupported_main_changes_nothing; test_both_unsupported_main_and_backup_are_preserved_on_confirmed_new_game | 취소 · 확정 후 파일 상태는 검증되나, 안내 문구 · 줄바꿈 확인은 expect 에 없다 (화면 항목). |
| RQA-0301 | E | KEEP_AI | tests/save_safety/test_save_safety_v019_unsupported.gd · test_rebirth_cleanup_failure_blocks_resume_and_retry_never_pays_again | 차단 · 재시도 · 중복 지급 방지 로직은 검증되나, 'P 또는 ESC' 입력과 안내 확인, 환생 두 번 누름은 expect 에 없다. |
| RQA-0442 | F | KEEP_HUMAN |  | 배경 반복 경계의 옅은 돌 시각 판단. 자동 테스트 없음 (TEST.md HERO-D01-02 도 자동 근거 없음). |
| RQA-0443 | F | KEEP_HUMAN |  | 진행 정보 없이 불편 여부는 체감 판단. 자동 테스트 없음. |
| RQA-0446 | F | KEEP_AI | tests/unit/test_hero_stage.gd · (주석 '시간 보내기 · 자연 기상: 바로 낮' 블록, 175행 부근) | 낮 야영지 전환 상태를 expect 가 직접 검증하나, 입력은 synthetic snapshot 의 village 상태이고 버튼 누름 경로와 휴식 앞부분(1/3 전) 시점은 검증하지 않음. 버튼 경로 자체는 tests/integration/test_debug_dungeon_time.gd:206 (_on_village_end_pressed) 이 종료 경로만 확인. 자동 충분하지 않아 AI 재확인 대상으로 남김. |
| RQA-0453 | F | KEEP_HUMAN |  | 배경 연결부의 세로 경계선과 뿌연 띠는 시각 판단. 자동 테스트 없음. |
| RQA-0455 | F | KEEP_HUMAN |  | 배경 연결부 흐린 띠의 거슬림 여부는 시각 판단. 자동 테스트 없음. |
| RQA-0461 | F | MISMATCH | tests/unit/test_prologue_player.gd · test_sound_events_fire_once_each | MISMATCH. 검수 기대: 맞는 음원 없음, 'sfx:stamp:no_audio' 이벤트만 기록. 테스트 기준: 승인된 contract_stamp 가 1회 재생되고 no_audio 이벤트는 없어야 함. 구현 scripts/prologue/prologue_player.gd 365~370행도 'sfx:stamp' 만 기록하고 no_audio 문자열 없음. TEST.md 본문(PRO-P3-05)의 '음원 없음' 문구가 TUT-06-S01 승인 음원과 충돌 (문서 정비 대상). |
| RQA-0466 | F | KEEP_HUMAN |  | 마지막 전투 직후 엔딩 전환의 갑작스러움, 마왕 · 왕좌 잔존 여부는 화면 · 체감 판단. 자동 근거 없음 (D10-CLEAR-TEXT-01 도 캡처 기반). |
| RQA-0467 | F | KEEP_HUMAN |  | 0.4초 입력 보호의 체감 (연타 시 첫 컷 넘김) 은 자동 expect 로 확인된 흔적 없음. scripts 에 엔딩 입력 보호 0.4초 로직 검색 결과 없음 (main_menu.gd 의 RETURN_QUIET_MSEC 는 별개). 실기 확인 필요. |
| RQA-0468 | F | KEEP_HUMAN |  | 크레딧 속도 가독성과 진엔딩 후반부 어울림은 체감 판단. 자동 테스트 없음. |
| RQA-0469 | F | KEEP_AI | tests/integration/test_true_ending_d10_flow.gd; tests/integration/test_settle_failure_flow.gd · test_real_d10_clear_runs_full_true_chain_once; test_clear_settle_failure_retries_the_same_ending_once | 보상 1회 지급 상태는 expect 가 직접 검증. 그러나 '저장 공간 없음 → 게임 종료 → 공간 확보 → 이어하기' 실제 재기동 흐름과 엔딩 연출이 한 번만 나오는지 (재생 표시) 는 해당 expect 에 없음. 상태 재확인 후 잔여 흐름은 사람 확인 필요 여부를 AI 가 재판정. |
| RQA-0470 | F | KEEP_AI | tests/integration/test_true_lock_5_4r3.gd; tests/integration/test_true_ending_d10_flow.gd · (test_true_lock_5_4r3.gd 전체); test_intro_save_failure_offers_retry_and_then_succeeds | 재시도 버튼 노출은 일부 expect 로 확인되나 'true_locked' 차단 버튼 노출과 재접속 후 POST 재생은 직접 검증 expect 없음. 부분 커버라 AI 재확인 대상. |
| RQA-0474 | F | KEEP_HUMAN | tests/integration/test_codex_replay_keyboard.gd · test_keyboard_reaches_replay_and_cancel_returns_to_list | '실제 PC' 명시 항목. 키보드 도달 일부만 자동 커버되고 Tab 포커스 이동 순서와 마우스 클릭 동작은 미검증. 실기 확인 필요. |
| RQA-0475 | F | KEEP_HUMAN |  | 키보드 · 마우스 · 행 이동 · 해상도 · 프롤로그 다시보기 복합. 해상도는 가상 화면 1280×720 만 확인 (TEST.md R05-06). 실기 확인 필요. |
| RQA-0476 | F | KEEP_AI | tests/integration/test_codex_screen.gd; tests/integration/test_codex_locked_click_focus.gd; tests/integration/test_codex_replay_keyboard.gd · test_arrows_move_cells_and_tab_switches_tabs; test_scroll_tab_fills_only_after_casting; test_locked_cell_click_releases_replay_focus_so_arrows_move_the_list | TEST.md 의 '자동 테스트 없음' 기록은 부정확하고 키보드 이동 · 스크롤 · 클릭 포커스 상태를 직접 검증하는 파일이 있음. 상세 패널의 표시와 마우스 체감은 자동 범위 밖이므로 AI 재확인 후 잔여만 판단. |
| RQA-0477 | F | KEEP_HUMAN |  | 1280×720 외 해상도 배치는 레이아웃 시각 판단. 가상 화면 1280×720 만 확인됨. |
| RQA-0479 | F | KEEP_AI | tests/unit/test_ending_codex.gd; tests/integration/test_codex_screen.gd · test_fragments_hidden_before_n00_and_read_only (조각 비공개 상태); test_found_items_show_name_and_unknown_items_stay_hidden (미획득 이름 숨김) | 미해금 이름 비노출 상태는 조각 칸 기준 expect 로 확인되나, 엔딩 칸의 '?' 표시와 그림 비노출을 직접 검증하는 expect 는 확인되지 않음. 코드는 기존 분기 재사용이라 AI 재확인 대상. |
| RQA-0482 | F | KEEP_HUMAN |  | 정리 전후 배치의 실제 GUI 캡처 확인. 로직은 P18-01~07 테스트가 커버하나 화면 결과는 사람 확인 필요 (DISPLAY 없음). |
| RQA-0483 | F | KEEP_HUMAN | tests/unit/test_inventory_window.gd · test_plain_click_toggles; test_drag_of_selected_group_does_not_toggle_on_release (관련) | 선택 · 드래그 로직은 자동 커버. 그러나 항목이 '실제 마우스 클릭 · 드래그 (GUI)' 이므로 실 포인터 입력은 사람 확인 필요. |
| RQA-0484 | F | KEEP_HUMAN | tests/unit/test_key_bindings.gd · test_new_default_layout (147행 부근) | 문자열 형식은 expect 로 확인되나 항목의 핵심은 설정창의 표시 모양. 추가 확인: scripts/ 안에서 direction_label 호출처를 찾지 못함 (정의만 존재, scripts/settings/key_bindings.gd:151). 설정창이 이 함수를 실제로 쓰는지 본체 확인 필요 (main session 에 전달). |
| RQA-0485 | F | MISMATCH | tests/integration/test_tutorial_first_item_highlight_p21.gd · test_first_item_not_highlighted_in_step_one | MISMATCH. 검수 기대: 신규 튜토리얼 진입 시 첫 아이템 초록 강조. 테스트 및 구현 기준: 첫 아이템 초록 외곽선 없음 (TUT-V3-01-P05-R02 로 제거, 단계 -1). 검수 기대가 폐기된 사양을 가리킴. TEST.md 의 'AUTO_PASS (구조)' 표기도 기대와 반대 검증. |
| RQA-0486 | F | KEEP_AI | tests/integration/test_tutorial_first_item_highlight_p21.gd · test_first_item_not_highlighted_in_step_one; test_regular_items_are_not_highlighted | TEST.md 가 같은 테스트를 '나가기 · 단계 종료 해제' 근거로 적었으나 파일에는 종료 · 재시작 expect 가 없음 (기재 불일치). 강조가 비활성이라 잔류 자체는 발생하지 않는 구조지만 직접 검증이 없어 AI 재확인 대상. |
| RQA-0487 | F | MISMATCH | tests/integration/test_tutorial_text_p21.gd · test_step_one_text_mentions_green_highlight | MISMATCH. 문구 기대: '초록색으로 강조된 아이템' 표시. 문구는 scripts/storage/tutorial_storage.gd:354 에 그대로 남아 있으나 실제 강조는 꺼져 있어 (FIRST_ITEM_HIGHLIGHT_STEP -1) 문구가 존재하지 않는 강조를 안내함. 문구 테스트와 강조 테스트가 서로 반대 기준. 제품 결함 후보 (문구 또는 강조 중 하나를 확정해야 함). |
| RQA-0010 | G | KEEP_HUMAN_PARTIAL | tests/integration/test_dungeon_ui.gd · test_progress_bar_uses_dungeon_theme_frame | 테마 틀 1~10 별 사용과 틀 안 글자 영역 자동 확인. 판 밖으로 나가지 않는 시각 확인은 사람 |
| RQA-0011 | G | KEEP_HUMAN |  | 잘림·겹침 자동 확인 근거 없음 (화면별 레이아웃 시각 판단) |
| RQA-0013 | G | KEEP_HUMAN |  | 배포 환경 의존. 에디터 실행으로 대체 불가 |
| RQA-0014 | G | KEEP_HUMAN |  | PC 화면 표시와 export 경고 소멸은 실기 확인 대상 |
| RQA-0015 | G | KEEP_HUMAN |  | Windows 실기 포커스 표시 확인. 자동 근거 없음 |
| RQA-0017 | G | KEEP_HUMAN |  | TEST 주석상 실기 미검증. Windows 실기 필요 |
| RQA-0025 | G | KEEP_HUMAN_PARTIAL | tests/integration/test_urgent_alarm.gd / tests/integration/test_sfx_events.gd · test_q07_alarm_follows_sfx_bus_and_volume_setting / test_gains_applied_to_players_once | SFX 버스 라우팅과 dB 목표값은 자동 확인. 실제 음량 변화 체감은 사람 |
| RQA-0030 | G | KEEP_HUMAN |  | BGM 루프 이음새와 끊김은 자동 근거 없음 (규칙 수준만) |
| RQA-0031 | G | MISMATCH | tests/integration/test_urgent_alarm.gd · test_q01_first_alarm_plays_once_on_quest_start / test_q02_warning_alarm_at_twenty_percent | 기획서 개발명세 98행: 반복 사이렌에서 1회 재생 방식으로 변경 (발생 1회, 남은 시간 20% 1회, 퀘스트당 최대 2회). 원장의 "반복되고 (이음새 끊김 없음)" 은 구 사양. 테스트도 no loop 확인. 메뉴 열 때 정지는 test_urgent_alarm.gd 에서 확인 안 됨 |
| RQA-0032 | G | KEEP_HUMAN_PARTIAL | tests/integration/test_tutorial_practice_a.gd · test_practice_failure_drops_once_and_never_ends_the_game | 쓰러짐 이벤트 1회·게임오버 없음은 자동. 쏟아짐 효과음 재생·무재생 연결은 테스트 근거 미확인. 체감은 사람 |
| RQA-0036 | G | KEEP_HUMAN |  | 목록 스크롤 없는 배치, 호박색, 문구 표시는 시각 확인. 자동 근거 없음 |
| RQA-0038 | G | KEEP_HUMAN |  | 스크롤바 시각과 드래그 조작은 실제 조작 확인 필요 |
| RQA-0057 | G | KEEP_HUMAN_PARTIAL | tests/integration/test_tutorial_practice_a.gd · test_practice_failure_drops_once_and_never_ends_the_game / test_retry_inserts_ready_step_and_keeps_existing_potion | 쓰러짐 1회, 게임오버 없음, 재정비 후 [다음] 안내 문구·대기 단계는 자동. 선반 절반 낙하 연출과 체감은 사람 |
| RQA-0072 | G | KEEP_HUMAN_PARTIAL | tests/integration/test_tutorial_guide_pose.gd · test_event_to_animation_and_priority_mapping | 이벤트→표정 매핑과 우선순위는 자동. 위치·크기 튐, 잘림, 좌우 반전은 시각 판단 |
| RQA-0076 | G | KEEP_HUMAN |  | 시각 판단 항목. 자동 근거 없음 |
| RQA-0077 | G | KEEP_HUMAN |  | 시각 판단. 목표 배너 관계는 RQA-0438 과 대조 필요 |
| RQA-0087 | G | KEEP_HUMAN_PARTIAL | tests/unit/test_prologue_player.gd · test_white_flash_and_bgm_stop_at_cut04 | BGM 재생·정지가 각 1회라는 이벤트는 자동. 실제 타이밍, 효과음 크기, 설정 음량 연동은 청취 필요 |
| RQA-0089 | G | KEEP_HUMAN |  | 가독성 시각 판단 |
| RQA-0090 | G | KEEP_HUMAN_PARTIAL | tests/unit/test_prologue_player.gd / tests/integration/test_codex_replay_keyboard.gd · test_white_flash_and_bgm_stop_at_cut04 / test_imp30_input_during_the_replay_leaves_the_codex_alone_and_each_run_ends_clean | 프롤로그 BGM 정지 1회와 도감 복귀 후 메뉴 BGM 재개는 자동. 실제 겹침·검은 화면 방치 청취는 사람 |
| RQA-0093 | G | KEEP_HUMAN |  | 포커스 도달은 자동 가능하나 테두리 가시성과 배치는 시각 판단. 자동 근거 없음 |
| RQA-0103 | G | MISMATCH | tests/integration/test_inventory_window.gd · test_panels_are_symmetric_and_shelf_zone_blur_the_map | 좌우 대칭 배치는 자동 확인. 단 원장 "보자기만 열면 흐려지지 않는다" 와 테스트 assert ("bag mode blurs the whole map (P02)", line 628) 및 테스트 주석 ("보자기 모드는 맵을 흐리지 않고") 이 서로 상충. 현행 확정 사양 대조 필요 |
| RQA-0105 | G | KEEP_HUMAN_PARTIAL | tests/integration/test_inventory_window.gd · test_partial_drop_shows_reason_and_blocked_slots_turn_red | 못 넣는 칸 빨강과 이유 문구는 자동. 6칸 선반 그림, 거미줄, 아이콘 쌓임은 시각 판단 |
| RQA-0115 | G | KEEP_HUMAN_PARTIAL | tests/integration/test_active_skills.gd · test_active_skill_bar_bottom_right_with_keys_and_cooldown | 우하단 위치와 쿨타임 표시는 자동. 일반·쿨타임 흑백 아이콘 표시는 자동 근거 없음 (시각) |
| RQA-0118 | G | KEEP_HUMAN |  | 위치·겹침 자동 근거 없음 (시각) |
| RQA-0130 | G | KEEP_HUMAN |  | 포물선 궤적 자동 근거 없음. 시각·연출 판단 |
| RQA-0308 | G | KEEP_HUMAN_PARTIAL | tests/integration/test_codex_replay_keyboard.gd · test_imp30_input_during_the_replay_leaves_the_codex_alone_and_each_run_ends_clean | 재생 중 메뉴 BGM 정지와 복귀 후 BGM 재개는 자동. 실제 청취에서 중복 재생 여부는 사람 |
| RQA-0309 | G | KEEP_HUMAN_PARTIAL | tests/integration/test_codex_replay_keyboard.gd · test_imp30_input_during_the_replay_leaves_the_codex_alone_and_each_run_ends_clean | 도감 복귀 후 BGM 재개는 메뉴 기준으로만 자동. 일시정지 메뉴 경로와 판 상태 불변은 근거 미확인 (사람) |
| RQA-0311 | G | KEEP_HUMAN |  | 도감 엔딩 탭 자동 테스트 근거 없음 (test_codex_screen.gd 는 주문서 탭만). 배치·가독 시각 |
| RQA-0318 | G | KEEP_HUMAN_PARTIAL | tests/integration/test_last_request_scene.gd · test_outside_start_completes_once_on_real_entry | 포탈 진입 완료 신호 1회는 자동. 문구 창·포탈·ESC·설정 흐름과 화면은 PC 실기 |
| RQA-0319 | G | KEEP_HUMAN |  | 연출 체감과 버튼 배치 시각 판단. 자동 근거 없음 |
| RQA-0330 | G | KEEP_HUMAN |  | 주관 평가. 정답이 없어 자동 대체 불가 |
| RQA-0331 | G | KEEP_HUMAN |  | 주관 평가. 정답이 없어 자동 대체 불가 |
| RQA-0332 | G | KEEP_HUMAN |  | 주관 평가. 정답이 없어 자동 대체 불가 |
| RQA-0333 | G | KEEP_HUMAN |  | 주관 평가. 정답이 없어 자동 대체 불가 |
| RQA-0334 | G | KEEP_HUMAN |  | 주관 평가. 정답이 없어 자동 대체 불가 |
| RQA-0335 | G | KEEP_HUMAN |  | 주관 평가. 정답이 없어 자동 대체 불가 |
| RQA-0336 | G | KEEP_HUMAN |  | 주관 평가. 정답이 없어 자동 대체 불가 |
| RQA-0337 | G | KEEP_HUMAN |  | 주관 평가. 정답이 없어 자동 대체 불가 |
| RQA-0338 | G | KEEP_HUMAN |  | 주관 평가. 정답이 없어 자동 대체 불가 |
| RQA-0339 | G | KEEP_HUMAN |  | 주관 평가. 정답이 없어 자동 대체 불가 |
| RQA-0340 | G | KEEP_HUMAN |  | 주관 평가. 정답이 없어 자동 대체 불가 |
| RQA-0341 | G | KEEP_HUMAN |  | 주관 평가. 정답이 없어 자동 대체 불가 |
| RQA-0342 | G | KEEP_HUMAN |  | 주관 평가. 정답이 없어 자동 대체 불가 |
| RQA-0343 | G | KEEP_HUMAN |  | 주관 평가. 정답이 없어 자동 대체 불가 |
| RQA-0344 | G | KEEP_HUMAN |  | 주관 평가. 정답이 없어 자동 대체 불가 |
| RQA-0345 | G | KEEP_HUMAN |  | 주관 평가. 정답이 없어 자동 대체 불가 |
| RQA-0346 | G | KEEP_HUMAN |  | 주관 평가. 정답이 없어 자동 대체 불가 |
| RQA-0347 | G | KEEP_HUMAN |  | 주관 평가. 정답이 없어 자동 대체 불가 |
| RQA-0348 | G | KEEP_HUMAN |  | 주관 평가. 정답이 없어 자동 대체 불가 |
| RQA-0349 | G | KEEP_HUMAN |  | 주관 평가. 정답이 없어 자동 대체 불가 |
| RQA-0350 | G | KEEP_HUMAN |  | 주관 평가. 정답이 없어 자동 대체 불가 |
| RQA-0441 | G | KEEP_HUMAN_PARTIAL | tests/unit/test_hero_stage.gd · test_layout_and_clipping | 스테이지 영역 (0,536,1280x184)과 클리핑은 자동. 창고 가림 여부, 크기, 발 위치, 공격 흐름은 시각 판단 |
| RQA-0444 | G | KEEP_HUMAN_PARTIAL | tests/unit/test_hero_stage.gd · test_camp_rest_sits_then_sleeps_in_every_dungeon | 앉기 자세 전환과 1/3 경과 후 Zzz 표시 (던전 1·4·9) 는 자동. 자연스러움은 시각 판단 |
| RQA-0445 | G | KEEP_HUMAN_PARTIAL | tests/unit/test_hero_stage.gd · test_merchant_enters_trades_and_leaves | 상인 등장, 시간 정지 고정, 판매 후 퇴장 상태는 자동. 크기·발 위치와 야영지 용사 크기는 시각 판단 |
| RQA-0447 | G | KEEP_HUMAN_PARTIAL | tests/unit/test_hero_stage.gd · test_dungeon2_to_10_art_and_unknown_fallback | 던전별 아트 로드와 미등록 fallback 은 자동. 크기·발 위치·배경 시각 판단과 공격 후 복귀 연출은 사람 |
| RQA-0448 | G | KEEP_HUMAN_PARTIAL | tests/unit/test_request_encounter.gd / tests/integration/test_dungeon_ui.gd · test_request_waits_for_the_encounter / test_dungeon_ui_runs_to_village_handoff | 전투 중에만 뜨고 마주친 뒤 대기하는 규칙은 자동. 1초 지연 값과 어색함 여부는 체감 판단 |
| RQA-0449 | G | KEEP_HUMAN_PARTIAL | tests/unit/test_hero_stage.gd · test_dungeon2_to_10_art_and_unknown_fallback | 던전별 아트 로드와 미등록 fallback 은 자동. 크기·발 위치·배경 시각 판단과 공격 후 복귀 연출은 사람 |
| RQA-0450 | G | KEEP_HUMAN_PARTIAL | tests/unit/test_hero_stage.gd · test_dungeon2_to_10_art_and_unknown_fallback | 던전별 아트 로드와 미등록 fallback 은 자동. 크기·발 위치·배경 시각 판단과 공격 후 복귀 연출은 사람 |
| RQA-0451 | G | KEEP_HUMAN |  | 배경 연결부 시각 판단. 자동 근거 없음 |
| RQA-0452 | G | KEEP_HUMAN_PARTIAL | tests/unit/test_hero_stage.gd · test_dungeon2_to_10_art_and_unknown_fallback | 던전별 아트 로드와 미등록 fallback 은 자동. 크기·발 위치·배경 시각 판단과 공격 후 복귀 연출은 사람 |
| RQA-0454 | G | KEEP_HUMAN_PARTIAL | tests/unit/test_hero_stage.gd · test_dungeon2_to_10_art_and_unknown_fallback | 던전별 아트 로드와 미등록 fallback 은 자동. 크기·발 위치·배경 시각 판단과 공격 후 복귀 연출은 사람 |
| RQA-0456 | G | KEEP_HUMAN_PARTIAL | tests/unit/test_hero_stage.gd · test_boss_attacks_close_the_gap | 던전 6 보스의 접근·돌진·복귀 상태 전이는 자동 (1~6 전체 아님). 접촉 연출, 겹침, 순간이동 느낌은 사람 |
| RQA-0457 | G | KEEP_HUMAN_PARTIAL | tests/unit/test_hero_stage.gd · test_dungeon2_to_10_art_and_unknown_fallback | 던전별 아트 로드와 미등록 fallback 은 자동. 크기·발 위치·배경 시각 판단과 공격 후 복귀 연출은 사람 |
| RQA-0458 | G | KEEP_HUMAN_PARTIAL | tests/unit/test_hero_stage.gd · test_dungeon2_to_10_art_and_unknown_fallback | 던전별 아트 로드와 미등록 fallback 은 자동. 크기·발 위치·배경 시각 판단과 공격 후 복귀 연출은 사람 |
| RQA-0459 | G | KEEP_HUMAN_PARTIAL | tests/unit/test_hero_stage.gd · test_dungeon2_to_10_art_and_unknown_fallback | 던전별 아트 로드와 미등록 fallback 은 자동. 크기·발 위치·배경 시각 판단과 공격 후 복귀 연출은 사람 |
| RQA-0460 | G | KEEP_HUMAN_PARTIAL | tests/unit/test_hero_stage.gd · test_dungeon2_to_10_art_and_unknown_fallback | 던전별 아트 로드와 미등록 fallback 은 자동. 크기·발 위치·배경 시각 판단과 공격 후 복귀 연출은 사람 |
| RQA-0463 | G | KEEP_HUMAN |  | TEST.md 상 자동은 재생 시간 정지만 확인. 실제 창 전환 음향은 사람 |
| RQA-0472 | G | KEEP_HUMAN_PARTIAL | tests/integration/test_codex_replay_keyboard.gd · test_imp30_input_during_the_replay_leaves_the_codex_alone_and_each_run_ends_clean | 재생 중 정지·복귀 재개 상태는 자동. 실제 PC 청취 확인은 사람 |
| RQA-0473 | G | KEEP_HUMAN_PARTIAL | tests/integration/test_codex_replay_keyboard.gd · test_imp30_input_during_the_replay_leaves_the_codex_alone_and_each_run_ends_clean | 도감 복귀 BGM 재개만 자동 (메뉴 기준). 일시정지 경로와 판 상태 불변은 근거 미확인 |
| RQA-0478 | G | KEEP_HUMAN_PARTIAL | tests/integration/test_prologue_replay_esc_r01.gd · test_t01_esc_once_after_prologue_replay_closes_codex | ESC 한 번 복귀·포커스 정리는 자동. BGM 재개 실기 청취는 TEST.md 상 재생 로직 미변경 실기 확인 |
| RQA-0480 | G | KEEP_HUMAN |  | TEST.md 상 DISPLAY 없음. 대표 PC 실기 필요 |
| RQA-0481 | G | KEEP_HUMAN_PARTIAL | tests/integration/test_prologue_replay_esc_r01.gd / tests/unit/test_prologue_player.gd · test_t01_esc_once_after_prologue_replay_closes_codex / test_skip_with_escape_emits_once_and_stops_audio | ESC 스킵 음향 정지 1회와 도감 복귀는 자동. 실기 화면 흐름 확인은 사람 |
| RQA-0488 | G | MISMATCH |  | 원장 기준 "원본 27행" 은 구 27종. 현행 data/skills/skills.json 은 25개 (magic_light 포함), 기획서 "스킬 25종" (0.34.0 에서 24종 후 magic_light 추가). 아이콘 대상 수와 PLAY 머리말 "24종" 표기 모두 정정 필요 |

## MISMATCH 목록 (원장 기대 정비 대상)

| 고유 ID | 쟁점 | 분류 |
|---|---|---|
| RQA-0026 | 원문 기대: P · ESC · 1~6 · R · Enter · F1 거부. 테스트 · 코드 기준: FIXED_KEYS = ESC, R, Enter, KP_Enter, F1 이고 P 는 고정이 아니며 1~4 는 액티브 스킬 기본 키로 재지정 가능. 제품 결함인지 문서 불일치인지 확정 필요 (코드 주석 KEY-12 와 테스트가 일치하므로 문서 불일치 가능성이 높음). 5~6 과 P 는 미확인. | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0055 | 원문: 판매 목록을 다 비우기 전에는 완료 안 됨. 테스트: 1개 판매로 완료(목록 잔여 허용). 문서 기대 vs 테스트 기준 불일치 (확인 필요: 제품 결함 여부 또는 문서 구버전). | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0056 | 원문: 마지막에 Enter 와 '시작' 클릭 확인. 테스트: 마지막 장은 시작 버튼 없이 자동 완료. 버튼 기대 불일치 (문서 기대 vs 구현/테스트). | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0060 | 원문: 5초 말풍선 튕김, 10초 힌트. 테스트·구현: 6초 강조, 9초 힌트. 수치 불일치 (테스트 함수명은 5s/10s 이나 expect 는 6/9). 문서 구버전 가능성 큼. 체감 항목도 포함. | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0061 | 원문: 튜토리얼 일반 요청(빵 1개) 단계 존재 확인. 테스트: 일반 빵 요청 단계를 제거한 15단계가 기준. 단계 존재 기대와 불일치 (제품 의도 변경 여부 확인 필요). | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0069 | 원문: 이미 정리되어 있으면 짧은 휴식 후 바로 마을. 테스트: 정리 여부와 무관하게 30초 고정. 기대 불일치. 1.5초 후 마을 이동은 미검증. | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0088 | 원문: 도장 음원 없음, sfx:stamp:no_audio 만 기록. 테스트: 승인된 contract_stamp 음원으로 1회 재생되고 no_audio 가 아님. 상태 기술이 반대 (문서 구버전 또는 구현 변경 확인 필요). | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0245 | 문서 불일치. 원장 기대 문구 '배달 성공' 대 확정 기획 표 A07 '마법 5회 사용마다' 및 구현 · 테스트 (마법 5회). 원장 문구 정정 필요 (제품 결함 아님) | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0249 | 문서 불일치. 원장 기대 '쓰러진 물건을 선반에 적재' 대 확정 기획 R04 '낙하물 최대 5개 보자기로 자동 회수' 및 테스트 (보자기 5개). 원장 문구 정정 필요 | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0250 | 문서 불일치 (수치). 원장 70% 대 확정 기획 표 '한계 80% 도달 시 10초간 입고 정지' 및 구현 economy_manager 834 행 (floor_n*10 < limit*8) 과 테스트 (0.8) 모두 80%. 원장 문구 정정 필요 | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0259 | 문서 불일치. 원장 11-07 은 D06 보스 · 중간보스 요청 적용 제외를 기대하나, 확정 기획 표 D06 에는 보스 제외 문구가 없고 테스트는 보스전에서 적용됨을 검증. 제외 근거 확인 필요 (대표 · 기획 확인) | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0264 | 문서 불일치 (수치). 원장 '8초간 입고 및 진행 정지' 대 확정 기획 표 R06 '15초간 게임오버 유예' 및 구현 · 테스트 (15초). 8초 근거 없음. 정정 필요 | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0179 | 문서 불일치: 같은 아이템 찾기 선행 문서='대시 1' vs data requires=pickup_skill(줍기 범위), 기획서 5.4 표도 '줍기 범위 1'. 묶음 문서 3개 vs 기획서 5.4 표 5개 묶음 (이동·탐색/루트·긴급·생존/보관·정리/자동화/경영). 구현 5묶음이 기획서와 일치, 체크리스트 문구가 오래됨 | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0184 | 문서 불일치: 체크리스트 1/4/8 vs data·test·기획서 5.4 (1·8·32). 효과 %는 일치, 선행 없음 일치 | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0185 | 문서 불일치: 체크리스트 4/8/12 vs 4/16/48 (data·test·5.4). 선행 sp_gain 일치 | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0186 | 문서 불일치: 체크리스트 8/16 vs 8/32. Shift 단축키와 쿨타임은 검증됨 | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0187 | 문서 불일치: 체크리스트 4/8/12/16 vs 4/16/48/80 | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0188 | 문서 불일치: 체크리스트 8/10/14 vs 8/20/56. 선행 줍기 범위 일치 | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0190 | 문서 불일치: 체크리스트 10/20 vs 8/24 | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0191 | 문서 불일치: 체크리스트 6/12/18 vs 4/16/48 | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0192 | 문서 불일치: 체크리스트 12/24/36 vs 8/32/96 | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0193 | 문서 불일치: 체크리스트 6/12/18 vs 6/24/72. 효과 +5/+10/+15 일치 | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0194 | 문서 불일치: 체크리스트 10/20/30 vs 6/24/72 | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0195 | 문서 불일치: 체크리스트 8/16/24 vs 4/16/48 | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0196 | 문서 불일치: 체크리스트 5단계 6/9/12/15/18 vs data·test·5.4 3단계 6/24/72 (최대 3) | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0197 | 문서 불일치: 체크리스트 30 SP vs 20 SP | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0198 | 문서 불일치: 체크리스트 15/25/40 vs 10/40/120. 보스 절반 규칙은 검증됨 | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0199 | 문서 불일치: 체크리스트 8/16/24 vs 8/32/96 | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0200 | 문서 불일치: 체크리스트 2단계 12/24 vs 3단계 12/48/144 | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0201 | 문서 불일치: 체크리스트 8/16/24 vs 8/32/96 | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0202 | 문서 불일치: 체크리스트 6/12/18 vs 6/24/72 | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0203 | 문서 불일치: 체크리스트 1단계 12 vs 3단계 8/24/64 | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0205 | 문서 불일치: 체크리스트 12/24/36 vs 8/32/96 | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0206 | 문서 불일치: 체크리스트 1단계 12 vs 3단계 8/24/64 | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0209 | 문서 불일치: 체크리스트 10/20/30 vs 10/40/120 | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0210 | 문서 불일치: 체크리스트 8/16/24 vs 6/24/72 | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0303 | 문서 불일치: 체크리스트 '←→로 탭 전환' vs 구현 · 테스트 Tab 탭 전환 (←→는 칸 이동, scripts/ui/codex_panel.gd L591-595) | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0304 | 문서 표현 불일치: 체크리스트 '얻은 것만 나온다' vs 구현 전체 칸 표시 + 미획득은 ??? (이름 숨김은 검증됨) | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0122 | 문서: 후보 부족 시 요청이 나오지 않고 '대기'. 테스트/구현(0.11.0): 요청을 만들지 않고 즉시 실패(쓰러짐), 대기열에 남지 않음. 문서가 구형 사양일 가능성, 또는 V019-QA-02 FAIL 과 연계된 제품 결함 여부 확인 필요. test_stock_2 / test_stock_8 도 같은 방향. | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0124 | 문서: 제한 시간 = 던전 기본값 + 수량 2 초과분 1개당 2초 + 스킬 + 증강. 테스트 및 구현 (dungeon_flow.gd quest_spec): 기본값 + 요청 제한시간 스킬 + 증강 (수량 항 없음). 문서 수식이 현행과 다름 (문서 불일치). | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0127 | 문서: 던전 1 첫 전투 입고는 고정 목록. 테스트: 시작 꾸러미는 고정 3종 + 무작위 2개 (총 5). '고정' 범위가 다르다. 문서 정의 재확인 필요. | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0128 | 임계값 35 초과 (36 개 시 게임오버) 는 unit/test_meta.gd test_floor_overflow_at_forty_items 와 일치 (expect 35 ok / 36 game over). 그러나 문서의 '게임오버 화면'과 달리 구현·테스트는 별도 화면 없이 G00 엔딩으로 바로 넘어간다. 또한 test_game_over_flow.gd 주석은 '40개 기준' 으로 적혀 있어 주석 불일치 (본문은 36). | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0131 | 문서: 쓰러짐 낙하 비율 최소 20%. 테스트 및 구현 (meta_service.gd collapse_drop_ratio: maxf(0.0, ...)): 하한 0%. 제품 결함 후보 (D12 와 연계, 별도 이관 대상). 제품 수정 금지 범위. | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0289 | 문서: 손상 저장은 새 게임으로 시작하고 안내 표시. 테스트: 메인 메뉴로 복귀하고 새 런은 시작하지 않으며 원본 보존. 동작 방향이 다르다. 안내 문구도 expect 에 없다. | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0461 | MISMATCH. 검수 기대: 맞는 음원 없음, 'sfx:stamp:no_audio' 이벤트만 기록. 테스트 기준: 승인된 contract_stamp 가 1회 재생되고 no_audio 이벤트는 없어야 함. 구현 scripts/prologue/prologue_player.gd 365~370행도 'sfx:stamp' 만 기록하고 no_audio 문자열 없음. TEST.md 본문(PRO-P3-05)의 '음원 없음' 문구가 TUT-06-S01 승인 음원과 충돌 (문서 정비 대상). | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0485 | MISMATCH. 검수 기대: 신규 튜토리얼 진입 시 첫 아이템 초록 강조. 테스트 및 구현 기준: 첫 아이템 초록 외곽선 없음 (TUT-V3-01-P05-R02 로 제거, 단계 -1). 검수 기대가 폐기된 사양을 가리킴. TEST.md 의 'AUTO_PASS (구조)' 표기도 기대와 반대 검증. | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0487 | MISMATCH. 문구 기대: '초록색으로 강조된 아이템' 표시. 문구는 scripts/storage/tutorial_storage.gd:354 에 그대로 남아 있으나 실제 강조는 꺼져 있어 (FIRST_ITEM_HIGHLIGHT_STEP -1) 문구가 존재하지 않는 강조를 안내함. 문구 테스트와 강조 테스트가 서로 반대 기준. 제품 결함 후보 (문구 또는 강조 중 하나를 확정해야 함). | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0031 | 기획서 개발명세 98행: 반복 사이렌에서 1회 재생 방식으로 변경 (발생 1회, 남은 시간 20% 1회, 퀘스트당 최대 2회). 원장의 "반복되고 (이음새 끊김 없음)" 은 구 사양. 테스트도 no loop 확인. 메뉴 열 때 정지는 test_urgent_alarm.gd 에서 확인 안 됨 | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0103 | 좌우 대칭 배치는 자동 확인. 단 원장 "보자기만 열면 흐려지지 않는다" 와 테스트 assert ("bag mode blurs the whole map (P02)", line 628) 및 테스트 주석 ("보자기 모드는 맵을 흐리지 않고") 이 서로 상충. 현행 확정 사양 대조 필요 | 문서 불일치 또는 결함 후보 (중앙 확인) |
| RQA-0488 | 원장 기준 "원본 27행" 은 구 27종. 현행 data/skills/skills.json 은 25개 (magic_light 포함), 기획서 "스킬 25종" (0.34.0 에서 24종 후 magic_light 추가). 아이콘 대상 수와 PLAY 머리말 "24종" 표기 모두 정정 필요 | 문서 불일치 또는 결함 후보 (중앙 확인) |

## 검증 한계

- 조사 에이전트 결과를 본 세션에서 항목별로 다시 열어 확인하지 않았다. 제외 71건은 '자동 대체 확인' 상태이며 판정은 NOT RUN 유지
- 원장 4-분류 (조건부 11) · 5-분류 (근거 확인 30) · 6-분류 (미확정 8) 는 이번 조사 범위에 포함되지 않았다
- 대표 73건 중 자동 근거가 일부인 항목은 KEEP_HUMAN_PARTIAL 로 대표 직접 확인을 유지한다
