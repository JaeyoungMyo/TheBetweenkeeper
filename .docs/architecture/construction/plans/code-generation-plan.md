# 코드 생성 계획 (Code Generation Plan, v1.3)

**기준**: `unit-of-work.md`, `application-design.md` (구현 차이 3건), U1 · U3 · U4 · U5 기능 설계 (U3, U4), `requirements.md` (v1.3)
**방식**: 이미 구현된 것은 다시 만들지 않는다. 남은 변경만 코드로 고치고, 각 변경에 테스트를 붙인다 (NFR-05 PBT).

## 현재 상태와 남은 변경

| unit | 이미 구현됨 | 남은 변경 |
| --- | --- | --- |
| U1 창고 · 조작 | 이동, 줍기, 선반, 무게, 여러 개 꺼내기 | 운반 개수 기본 1, 증강 · 스킬 합쳐 최대 15 |
| U2 성장 · 경제 · 도감 | 증강 상점, 스킬, 적립, 도감 | 없음 (검증만) |
| U3 던전 · 요청 | 요청 구성, 대기열, 흩뿌림, 게임오버, 쓰러짐 | 요청 시작 판정 `can_start_quest` (BR-R03) |
| U4 마을 · 판매 | 마을 판매, 최소치 표, 안내 문구 | 없음 (검증만) |
| U5 저장 · 설정 | 던전 클리어 저장, 이어하기 | 마을 종료 시 저장 (BR-V12) |

## 계획 (Steps)

### Step 1. U1 운반 개수
- [x] `scripts/storage/carry_rules.gd`: `MAX_BAG` 를 15 로, 기본값 1 (`capacity` 의 시작 값)
- [x] `autoload/item_manager.gd` `reset_run`: `bag_size = 1 + MetaService.level("bag_skill")`
- [x] `autoload/economy_manager.gd` `buy_bag_offer` 상한 검사를 `CarryRules.MAX_BAG` 기준으로 유지
- [x] 테스트: 가방 상한 15, 기본 1, 스킬 레벨에 따른 증가 (PBT: 증강 · 스킬 조합이 15 를 넘지 않음)
- [x] 저장 복원: `bag_size` 가 새 상한 안인지 검사 (`SaveData.restore`)

### Step 2. U3 요청 시작 판정
- [x] `scripts/dungeon/dungeon_flow.gd`: `can_start_quest(remaining_battle_seconds: float, time_limit: float) -> bool` 추가 (BR-R03)
- [x] 전투 길이 상수 16초 (`DungeonFlow.BATTLE_SECONDS`, FD3-Q2 A)
- [x] `autoload/dungeon_manager.gd` `start_battle`: 요청 시작 전에 판정. 불가하면 `QuestController` 에 대기열로 남김
- [x] 남은 전투 시간 계산: (현재 전투 남은 시간) + (남은 전투 수) × 16. 현재 전투 남은 시간은 `DungeonUi` 가 전투 시작 때 알려준다 (또는 기본값 16, 구현 시 확인)
- [x] 테스트 (PBT): 시간이 충분하면 true, 부족하면 false, 경계 (같을 때 true)
- [x] 테스트 (흐름): 던전 마지막 전투 근처에서는 요청이 시작되지 않음

### Step 3. U3 요청 구성 · 대기열 (검증)
- [x] 기존 테스트 확인: `test_junk_policy.gd` (구성, 대기), `test_quest_*`
- [x] 추가 PBT: 구성 결과의 합계 = 수량, 물약 1 포함, 잡템 없음, 같은 개체 2번 사용 없음

### Step 4. U4 마을 · 판매 (검증)
- [x] 기존 `test_village_rules.gd`, `test_village_flow.gd` 통과 확인
- [x] 최소치 표 (던전 1~10, 10 이후) 테스트 확인 (기획서 6.2 와 일치)
- [x] 안내 문구 (0 인 분류 생략, 모두 0 이면 "모두 팔아요") 테스트 추가

### Step 5. U5 마을 종료 시 저장
- [x] `scripts/ui_dungeon/dungeon_ui.gd` `_finish_village`: `SaveService.save_point("village_clear")` 호출 (AD4 A, BR-V12)
- [x] `SaveService.save_point` 가 `village_clear` 를 받을 때 `load_save` 의 분기 (`resume_next_dungeon`) 를 검사
- [x] 테스트: 마을 종료 후 저장 파일 생성, 이어하기 시 다음 던전으로 진입 (통합 테스트)

### Step 6. 검증
- [x] 전체 헤드리스 테스트: `timeout 900 $GODOT --headless --path . -s res://tests/run_tests.gd` 결과 `failed=0`
- [x] TEST.md 의 해당 항목 갱신 (운반 개수, 요청 시기, 마을 저장)
- [x] audit.md 기록

## 생성 규칙
- 코드 위치: 기존 파일 수정 (새 파일은 테스트만)
- 주석과 문자열은 한국어, 식별자는 영어
- 설계 문서의 BR 번호를 주석에 적는다 (예: `# BR-R03`)
- 테스트 시드 고정: `PBT seed=20261124`

## 승인 요청
이 계획으로 Step 1 ~ Step 6 을 진행해도 되는지 확인해 주세요. 추천: 그대로 진행.

---

## v1.3 추적 표 (2026-12-01, 추적 점검 보완)

stories.md v1.3 의 AC 와 NFR 를 unit, 구현, 테스트에 연결한다. 실행 근거: `construction/build-and-test/logs/test-run-2026-12-01.log` (`tests=172 failed=0`).
테스트 경로는 `tests/` 아래 기준. `gaps` = `integration/test_story_gaps.gd`.

| AC · NFR | Unit | 테스트 |
| --- | --- | --- |
| AC-01-1 | U1 | gaps::test_ac_01_1_tutorial_starts_with_five_floor_items |
| AC-01-2, AC-01-3 | U1 | integration/test_tutorial_slice.gd::test_tutorial_lesson_one_with_keys_then_finish_marks_done |
| AC-01-4 | U1 | gaps::test_ac_01_4_tutorial_has_no_game_over_and_fixed_time |
| AC-02-1, AC-02-2 | U1 | gaps::test_ac_02_item_list_visible_and_updates_on_pickup |
| AC-03-1 | U1 | integration/test_behavior_input.gd::test_keyboard_pickup_and_store_in_slot, integration/test_behavior_more.gd::test_keys_one_two_three_store_into_slots_in_order |
| AC-03-2 | U1 | gaps::test_ac_03_2_number_key_does_nothing_when_panel_closed |
| AC-03-3 | U1 | integration/test_behavior_input.gd::test_only_e_closes_shelf |
| AC-03-4 | U1 | integration/test_multi_take.gd::test_marked_items_taken_out_together |
| AC-04-1 | U1 | integration/test_behavior_input.gd::test_drop_key_puts_item_on_floor, unit/test_storage_flow.gd::test_drop_on_map_goes_to_feet |
| AC-04-2 | U1 | integration/test_behavior_input.gd::test_drop_key_puts_item_on_floor |
| AC-05-1 | U1 | gaps::test_ac_05_1_hover_name_only_when_near |
| AC-05-2 | U1 | unit/test_storage_flow.gd::test_pickup_range_48 |
| AC-05-3 | U1 | integration/test_behavior_input.gd::test_keyboard_pickup_and_store_in_slot |
| AC-06-1 | U1 | integration/test_behavior_more.gd::test_slot_rejects_over_weight_limit |
| AC-06-2 | U1 | unit/test_storage_flow.gd::test_overweight_stays_in_hand |
| AC-06-3 | U1 | unit/test_weight_rules.gd::test_exact_fill_with_same_item_combinations |
| AC-06-4 | U1 | unit/test_weight_rules.gd::test_invalid_weight_rejected |
| AC-07-1 ~ 3 | U1 | unit/test_movement_speed.gd::test_same_speed_for_all_weights, unit/test_weight_rules.gd::test_carry_speed_does_not_depend_on_weight |
| AC-08-1 | U1 | gaps::test_ac_08_1_player_stays_inside_walls |
| AC-08-2 | U1 | gaps::test_ac_08_2_player_does_not_pass_through_shelf |
| AC-10-1, AC-10-3 | U2 | unit/test_augment_rarity.gd::test_draw_returns_three_distinct_candidates |
| AC-10-2 | U2 | unit/test_economy.gd::test_shop_buy_costs_sp_and_applies_augment |
| AC-10-4 | U2 | unit/test_economy.gd::test_shop_buy_costs_sp_and_applies_augment (에픽 구매 시 환생 포인트 3) |
| AC-11-1 | U3 | unit/test_dungeon_rules.gd::test_battle_count_in_range, unit/test_dungeon_properties.gd::test_battle_count_always_in_range |
| AC-11-2 | U3 | unit/test_dungeon_rules.gd::test_intake_per_battle_in_range, integration/test_dungeon_slice.gd::test_dungeon_one_full_flow_without_scene |
| AC-11-3 | U3 | unit/test_junk_policy.gd::test_intake_always_contains_a_potion |
| AC-11-4 | U3 | gaps::test_ac_11_4_battle_and_clear_give_sp |
| AC-12-1 | U3 | unit/test_dungeon_rules.gd::test_completion_depends_only_on_battles_left |
| AC-12-2 | U3 | integration/test_dungeon_slice.gd::test_dungeon_one_full_flow_without_scene (완료 후 수면) |
| AC-12-3 | U3 | gaps::test_ac_12_3_last_dungeon_clear_ends_run (DungeonManager.run_cleared, DungeonUi._on_run_cleared) |
| AC-13-1, AC-13-2 | U3 | gaps::test_ac_13_sleep_shows_time_and_allows_storing |
| AC-13-3 | U3 | integration/test_dungeon_ui.gd::test_dungeon_ui_runs_to_village_handoff |
| AC-14-1, AC-14-2 | U3 | gaps::test_ac_14_floor_items_carry_over_to_next_dungeon |
| AC-15-1 | U3 | integration/test_tutorial_slice.gd::test_tutorial_quest_panel_shows_when_quest_starts |
| AC-15-2 | U3 | unit/test_dungeon_properties.gd::test_delivery_success_removes_exactly_required, unit/test_quest_progress.gd::test_success_consumes_only_required_and_keeps_excess |
| AC-15-3 | U3 | unit/test_junk_policy.gd::test_quest_is_not_made_without_a_potion, unit/test_quest_rules.gd::test_no_kinds_means_no_quest |
| AC-16-1 | U3 | gaps::test_ac_16_1_failure_counter_counts, integration/test_game_over_flow.gd::test_failed_request_collapses_hero_without_game_over |
| AC-16-2 | U3 | integration/test_game_over_flow.gd::test_failed_request_collapses_hero_without_game_over |
| AC-16-3 | U3 | integration/test_game_over_flow.gd::test_floor_overflow_is_game_over_and_no_save_is_written, unit/test_meta.gd::test_floor_overflow_at_forty_items |
| AC-17-1 | U3 | unit/test_quest_progress.gd::test_delivered_items_cannot_be_sold_state |
| AC-17-2 | U3, U4 | unit/test_quest_progress.gd::test_failure_keeps_every_delivered_item, integration/test_village_flow.gd::test_delivered_items_sell_above_reserve_at_once |
| AC-18-1 | U4 | integration/test_dungeon_ui.gd::test_dungeon_ui_runs_to_village_handoff |
| AC-18-2 | U4 | integration/test_dungeon_slice.gd::test_dungeon_one_full_flow_without_scene (village handoff exactly once) |
| AC-22-1 | U2 | integration/test_behavior_more.gd::test_shelf_augment_up_to_six |
| AC-22-2 | U2 | integration/test_behavior_more.gd::test_slot_augment_adds_slot_to_open_shelf |
| AC-23-1 | U3 | unit/test_junk_policy.gd::test_quest_start_scatters_delivery_zone_items |
| AC-24-1 | U4 | integration/test_village_flow.gd::test_delivered_items_sell_above_reserve_at_once |
| AC-24-2, AC-24-4 | U4 | gaps::test_ac_24_sp_per_five_and_pending_text |
| AC-24-3 | U4 | unit/test_junk_policy.gd::test_reserve_grows_with_dungeon_number |
| AC-24-5 | U4 | unit/test_village_rules.gd::test_reserve_and_time_limit |
| AC-24-6 | U4 | integration/test_village_flow.gd::test_reserve_keeps_two_potions_and_leftovers_go_to_map |
| AC-25-1 | U2 | unit/test_meta.gd::test_skill_reset_refunds_spent_points_minus_fee |
| AC-25-2 | U2 | unit/test_meta.gd::test_skill_tree_prerequisites_and_find_same_cooldown |
| AC-25-3 | U2 | gaps::test_ac_25_3_twelve_skills |
| AC-26-1 | U2 | unit/test_codex.gd::test_codex_records_each_discovery_once_and_persists |
| AC-26-2 | U2 | unit/test_codex.gd::test_codex_totals_come_from_data |
| AC-26-3 | U2 | gaps::test_ac_26_3_item_catalog_and_junk_weight |
| AC-30-1 | U2 | unit/test_meta.gd::test_same_run_is_banked_only_once |
| AC-30-2 | U2 | integration/test_active_skills.gd::test_rebirth_needs_two_presses_and_does_not_end_run_on_first |
| AC-27-1, AC-27-2 | U5 | gaps::test_ac_27_controls_help_is_two_column_and_scrolls |
| AC-28-1 | U5 | integration/test_main_menu.gd::test_main_menu_has_six_options_and_continue_depends_on_save |
| AC-28-2 | U5 | integration/test_keyboard_only.gd::test_mouse_click_does_not_press_buttons |
| AC-28-3 | U5 | integration/test_keyboard_only.gd::test_mouse_allowed_only_when_menu_open |
| AC-29-1 | U3 | integration/test_behavior_input.gd::test_closed_delivery_zone_refuses_and_drops_outside |
| AC-29-2 | U3 | integration/test_behavior_input.gd::test_delivery_shelf_z_moves_one_item_not_floor |
| AC-29-3 | U1 | gaps::test_ac_29_3_floor_position_leaves_blocked_area, unit/test_floor_stack.gd::test_prop_never_over_ten_and_in_bounds |
| AC-SYS-01-1 | U5 | integration/test_save_flow.gd::test_save_then_restore_sp_failures_and_items |
| AC-SYS-01-2 | U5 | integration/test_continue_flow.gd::test_continue_after_dungeon_clear_opens_village, test_continue_after_village_clear_starts_next_dungeon |
| AC-SYS-01-3, NFR-02 | U5 | unit/test_save_properties.gd::test_ten_roundtrips_keep_items_identical |
| AC-SYS-04-1 | U5 | gaps::test_ac_sys_04_1_screen_settings |
| AC-SYS-04-2 | U5 | gaps::test_ac_sys_04_2_main_menu_is_korean |
| NFR-03 | U2 | gaps::test_nfr_03_run_sp_changes_only_in_economy_manager (직접 대입 3곳을 EconomyManager.set_run_sp 로 바꿈) |
| NFR-04 | U1 | gaps::test_nfr_04_item_data_and_instance_are_separate |
| NFR-05 | 전체 | unit/test_*_properties.gd, unit/test_floor_stack.gd::test_prop_never_over_ten_and_in_bounds |
| NFR-06 | 전체 | tests/run_tests.gd (로그 마지막 줄) |
| NFR-07 | U5 | integration/test_keyboard_only.gd, integration/test_behavior_input.gd (자동 부분). 전체 루프 수동 확인은 보류 (TEST.md B-2) |
| NFR-01 | U5 | 보류 (backlog/TODO.md, 실제 FPS 는 PC 확인) |

- 삭제한 테스트: `test_failure_counter.gd::test_third_failure_is_game_over` (실패 3회 게임오버, v1.3 FR-26 과 모순).
- 개발 · 에셋 보조 테스트 (N/A): `test_behavior_more.gd::test_hundred_spawn_button_presses_are_safe`, `test_item_icons.gd::test_every_item_has_icon_inside_sheet`.
