# Traceability Check 결과 — ② Construction (Construction → Operations)

- **점검 시각**: 2026-12-01T00:00:00+09:00
- **회차**: 1
- **대상 결정**: 인자 `construction`
- **입력 파일**:
  - aidlc-docs/inception/requirements/requirements.md (v1.3, FR-01~59, NFR-01~07)
  - aidlc-docs/inception/user-stories/stories.md (US-01~22, SYS-01~04)
  - aidlc-docs/inception/application-design/unit-of-work-story-map.md (v1.3 배정 · 상태)
  - aidlc-docs/inception/application-design/unit-of-work.md, components.md
  - aidlc-docs/inception/plans/execution-plan.md
  - aidlc-docs/construction/plans/*-code-generation-plan.md (전체, U1~U5)
  - aidlc-docs/construction/u*/code/code-summary.md, functional-design/
  - aidlc-docs/construction/build-and-test/build-and-test-summary.md
  - aidlc-docs/audit.md, aidlc-docs/backlog/TODO.md
  - tests/run_tests.gd 와 tests/unit · tests/integration 의 테스트 함수 (148개)
  - TEST.md (수동 테스트 체크리스트)

## 1. 요약

| 항목 | 값 |
| --- | --- |
| 판정 | **미통과** |
| 정방향 대상 수 | 85 (AC 65 · NFR 7 · 스토리 없는 FR 13) |
| OK | 35 |
| GAP | 34 |
| Deferred | 7 |
| N/A | 9 (정방향) + 2 (역방향) |
| ORPHAN (역방향) | 7 |
| 커버리지 | ② AC → 테스트 32/50 (폐기 · 향후 · 제외 AC 15개 제외), 테스트 → 실행 통과 148/148 |

- 실행 근거: `build-and-test-summary.md` (2026-11-30, 143개 failed=0), `audit.md` 최근 실행 (148개 failed=0). 러너는 실패한 테스트만 출력하므로 `failed=0` 이면 등록된 모든 테스트가 통과한 것으로 본다. 테스트별 로그 파일은 없다.
- 테스트 파일은 모두 `run_tests.gd` 에 등록되어 있다 (누락 0).

## 2. 정방향 추적 (요구 → 하위 산출물)

### ② Construction (6고리)

테스트는 함수 이름과 동작으로 대조했다 (테스트 안에 AC ID 가 거의 없음).

| ID | User Story | Unit | 구현 계획 Step | 소스 · 테스트 | 실행 결과 | 상태 | 대상 · 사유 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| AC-01-1 | US-01 | U1 | U1 plan | `test_tutorial_slice.gd::test_tutorial_pieces` | PASS | GAP | AC 는 아이템 10개, 현재 튜토리얼은 5개. AC 미갱신 |
| AC-01-2 | US-01 | U1 | U1 plan | `test_tutorial_slice.gd::test_tutorial_lesson_one_with_keys_then_finish_marks_done` | PASS | OK | 동작은 키보드 적재 (AC 문구는 드래그, 4절 경고) |
| AC-01-3 | US-01 | U1 | U1 plan | 같은 테스트 | PASS | OK | 완료 표시 확인 |
| AC-02-1 | US-02 | U1 | U1 plan | - | - | GAP | 테스트 없음 (목록 상시 표시) |
| AC-02-2 | US-02 | U1 | U1 plan | - | - | GAP | 테스트 없음 (상태 변경 즉시 반영) |
| AC-03-1 | US-03 | U1 | U1 plan | `test_behavior_input.gd::test_keyboard_pickup_and_store_in_slot`, `test_behavior_more.gd::test_keys_one_two_three_store_into_slots_in_order` | PASS | OK | |
| AC-03-2 | US-03 | U1 | U1 plan | - | - | GAP | 패널이 닫혀 있을 때 적재 안 됨 테스트 없음 |
| AC-03-3 | US-03 | U1 | U1 plan | `test_behavior_input.gd::test_only_e_closes_shelf` | PASS | OK | 닫기 키가 X → E 로 바뀜 (4절 경고) |
| AC-04-1 | US-04 | U1 | U1 plan | `test_behavior_input.gd::test_drop_key_puts_item_on_floor`, `test_storage_flow.gd::test_drop_on_map_goes_to_feet` | PASS | OK | |
| AC-04-2 | US-04 | U1 | U1 plan | `test_behavior_input.gd::test_drop_key_puts_item_on_floor` | PASS | OK | |
| AC-05-1 | US-05 | U1 | U1 plan | - | - | GAP | 이름 표시 테스트 없음 |
| AC-05-2 | US-05 | U1 | U1 plan | `test_storage_flow.gd::test_pickup_range_48` | PASS | OK | |
| AC-05-3 | US-05 | U1 | U1 plan | `test_behavior_input.gd::test_keyboard_pickup_and_store_in_slot` | PASS | OK | |
| AC-06-1 | US-06 | U1 | U1 plan | `test_behavior_more.gd::test_slot_rejects_over_weight_limit` | PASS | OK | |
| AC-06-2 | US-06 | U1 | U1 plan | `test_storage_flow.gd::test_overweight_stays_in_hand` | PASS | OK | |
| AC-06-3 | US-06 | U1 | U1 plan | `test_weight_rules.gd::test_exact_fill_with_same_item_combinations` | PASS | OK | |
| AC-07-1 | US-07 | U1 | U1 plan | `test_movement_speed.gd::test_same_speed_for_all_weights` | PASS | OK | |
| AC-07-2 | US-07 | U1 | U1 plan | 같은 테스트, `test_weight_rules.gd::test_carry_speed_does_not_depend_on_weight` | PASS | OK | |
| AC-07-3 | US-07 | U1 | U1 plan | 같은 테스트 | PASS | OK | |
| AC-08-1 | US-08 | U1 | U1 plan | - | - | GAP | 벽 충돌 테스트 없음. TEST.md B-2 미체크 |
| AC-08-2 | US-08 | U1 | U1 plan | - | - | GAP | 시설 충돌 테스트 없음 |
| AC-09-1 · 2 | US-09 | - | - | - | - | N/A (2) | 폐기 (EXP 제거, RQ7 A) |
| AC-10-1 | US-10 | U2 | U2 plan | `test_augment_rarity.gd::test_draw_returns_three_distinct_candidates` | PASS | OK | |
| AC-10-2 | US-10 | U2 | U2 plan | `test_economy.gd::test_shop_buy_costs_sp_and_applies_augment` | PASS | OK | |
| AC-10-3 | US-10 | U2 | U2 plan | `test_augment_rarity.gd::test_draw_returns_three_distinct_candidates` | PASS | OK | |
| AC-11-1 | US-11 | U3 | U3 plan | `test_dungeon_rules.gd::test_battle_count_in_range`, `test_dungeon_properties.gd::test_battle_count_always_in_range` | PASS | OK | |
| AC-11-2 | US-11 | U3 | U3 plan | `test_dungeon_rules.gd::test_intake_per_battle_in_range`, `test_dungeon_slice.gd::test_dungeon_one_full_flow_without_scene` | PASS | OK | |
| AC-12-1 | US-12 | U3 | U3 plan | `test_dungeon_rules.gd::test_completion_depends_only_on_battles_left` | PASS | OK | |
| AC-12-2 | US-12 | U3 | U3 plan | - | - | GAP | 완료 결과 화면 테스트 없음 |
| AC-13-1 | US-13 | U3 | U3 plan | - | - | GAP | AC 는 30초, v1.3 은 짧은 수면. AC 미갱신 · 표시 테스트 없음 |
| AC-13-2 | US-13 | U3 | U3 plan | - | - | GAP | 수면 중 정리 반영 테스트 없음 |
| AC-13-3 | US-13 | U3 | U3 plan | `test_dungeon_ui.gd::test_dungeon_ui_runs_to_village_handoff` | PASS | OK | 상점 → 마을 방문 |
| AC-14-1 | US-14 | U3 | U3 plan | - | - | GAP | 다음 던전 누적 테스트 없음 |
| AC-14-2 | US-14 | U3 | U3 plan | - | - | GAP | 테스트 없음 |
| AC-15-1 | US-15 | U3 | U3 plan | `test_tutorial_slice.gd::test_tutorial_quest_panel_shows_when_quest_starts` | PASS | OK | |
| AC-15-2 | US-15 | U3 | U3 plan | `test_dungeon_properties.gd::test_delivery_success_removes_exactly_required`, `test_quest_progress.gd::test_success_consumes_only_required_and_keeps_excess` | PASS | OK | 보상 문구는 골드 · EXP → SP (4절 경고) |
| AC-15-3 | US-15 | U3 | U3 plan | `test_junk_policy.gd::test_quest_is_not_made_without_a_potion`, `test_quest_rules.gd::test_no_kinds_means_no_quest` | PASS | OK | |
| AC-16-1 | US-16 | U3 | U3 plan | `test_game_over_flow.gd::test_failed_request_collapses_hero_without_game_over` | PASS | OK | |
| AC-16-2 | US-16 | U3 | U3 plan | `test_failure_counter.gd::test_third_failure_is_game_over` | PASS | GAP | AC (실패 3회 → 게임오버) 가 v1.3 (D-06, 실패는 쓰러짐만) 과 모순. AC 미갱신 |
| AC-16-3 | US-16 | U3 | U3 plan | - | - | GAP | 테스트 없음 |
| AC-17-1 | US-17 | U3 | U3 plan | `test_quest_progress.gd::test_delivered_items_cannot_be_sold_state` | PASS | OK | |
| AC-17-2 | US-17 | U3 | U3 plan | - | - | GAP | 요청 종료 후 판매 가능 테스트 없음 |
| AC-18-1 | US-18 | U4 | U4 plan | `test_dungeon_ui.gd::test_dungeon_ui_runs_to_village_handoff` | PASS | OK | |
| AC-18-2 | US-18 | U4 | U4 plan | - | - | GAP | 던전당 정확히 1회 테스트 없음 |
| AC-19-1~3 | US-19 | - | - | - | - | Deferred (3) | 향후 (RQ4 A, requirement-verification-questions.md) |
| AC-20-1~3 | US-20 | - | - | - | - | Deferred (3) | 향후 (D-16, requirements.md) |
| AC-21-1 · 2 | US-21 | - | - | - | - | N/A (2) | 폐기 (골드 제거, RQ7 A) |
| AC-22-1 | US-22 | U2 | U2 plan | `test_behavior_more.gd::test_shelf_augment_up_to_six` | PASS | OK | |
| AC-22-2 | US-22 | U2 | U2 plan | `test_behavior_more.gd::test_slot_augment_adds_slot_to_open_shelf` | PASS | OK | |
| AC-SYS-01-1 | SYS-01 | U5 | U5 plan | `test_save_flow.gd::test_save_then_restore_sp_failures_and_items` | PASS | OK | |
| AC-SYS-01-2 | SYS-01 | U5 | U5 plan | `test_continue_flow.gd::test_continue_after_dungeon_clear_opens_village`, `test_continue_after_village_clear_starts_next_dungeon` | PASS | OK | |
| AC-SYS-01-3 | SYS-01 | U5 | U5 plan | `test_save_properties.gd::test_ten_roundtrips_keep_items_identical` | PASS | OK | |
| AC-SYS-02-1~3 | SYS-02 | - | - | - | - | N/A (3) | 제외 (RQ3 A) |
| AC-SYS-03-1 · 2 | SYS-03 | - | - | - | - | N/A (2) | 제외 (RQ3 A) |
| AC-SYS-04-1 | SYS-04 | U5 | U5 plan | - | - | GAP | 비율 유지 테스트 없음. TEST.md B-10 미체크 |
| AC-SYS-04-2 | SYS-04 | U5 | U5 plan | - | - | GAP | 한국어 표시 테스트 없음 |
| NFR-01 | - | U5 | - | `tests/perf/perf_items.gd` (로직만) | - | Deferred | 실제 FPS 는 PC 확인 (backlog/TODO.md, performance-validation.md) |
| NFR-02 | SYS-01 | U5 | U5 plan | `test_save_properties.gd::test_ten_roundtrips_keep_items_identical` | PASS | OK | |
| NFR-03 | - | U2 | - | - | - | GAP | 코드 검사 실행 근거 없음 |
| NFR-04 | - | U1 | - | - | - | GAP | 구조 확인 기록 없음 |
| NFR-05 | - | 전체 | code-generation-plan.md | `test_*_properties.gd`, `test_prop_*`, `tests/support/pbt.gd` | PASS | OK | |
| NFR-06 | - | 전체 | - | `tests/run_tests.gd` | PASS (`tests=148 failed=0`) | OK | |
| NFR-07 | - | U5 | U5 plan | `test_keyboard_only.gd` (일부) | - | GAP | 기준이 TEST.md 수동 점검인데 B-2 이후 미체크 |
| FR-24 | 없음 | U3 | - | `test_junk_policy.gd::test_quest_start_scatters_delivery_zone_items` | PASS | GAP | 스토리 없음 (story map "신규 스토리 필요") |
| FR-32~37 (6) | 없음 | U4 | - | `test_village_flow.gd`, `test_village_rules.gd` | PASS | GAP (6) | 스토리 없음 (마을 판매) |
| FR-46 | 없음 | U2 | - | `test_meta.gd::test_skill_reset_refunds_spent_points_minus_fee` | PASS | GAP | 스토리 없음 |
| FR-49~51 (3) | 없음 | U2 | - | `test_codex.gd` | PASS | GAP (3) | 스토리 없음 (도감) |
| FR-52 | 없음 | U5 | - | - | - | GAP | 스토리 · 테스트 없음 (조작 안내 표) |
| FR-59 | 없음 | U5 | - | `test_main_menu.gd::test_main_menu_has_three_options_and_continue_depends_on_save` | PASS | GAP | 스토리 없음 |

## 3. 역방향 추적 (근거 없는 항목)

| 항목 | 위치 | 상태 | 사유 |
| --- | --- | --- | --- |
| `test_third_failure_is_game_over` | `tests/unit/test_failure_counter.gd` | ORPHAN | 폐기된 규칙 (실패 3회 게임오버) 을 검사. v1.3 FR-26 · D-06 과 맞지 않음 |
| NFR-08 · NFR-09 참조 | u1 · u2 · u5 code-generation-plan | ORPHAN | requirements.md 에 NFR-08 · 09 없음 |
| 구현 계획의 FR 번호 | u1~u5 code-generation-plan | ORPHAN | v1.3 이전 번호 체계 (예: U3 plan 의 FR-12 = 무게가 아니라 던전 전투). 현재 FR 과 대응 안 됨 |
| 전달 영역 가드 (`zone_open`, `_update_guard`) | `scripts/ui_dungeon/dungeon_ui.gd` | ORPHAN | 2026-11-28 TEST.md 문제 수정으로 추가. 대응 FR 없음 |
| 메뉴 마우스 허용 (`KeyboardOnly.allow_mouse`) | `autoload/keyboard_only.gd` | ORPHAN | 대응 FR 없음 (NFR-07 은 키보드만 진행 가능, 마우스 허용 범위는 미정의) |
| 시설 영역 밖으로 밀어내기 | `scripts/storage/floor_rules.gd` `resolve` | ORPHAN | 대응 FR 없음 (FR-02 · FR-30 의 바닥 위치 규칙 보강) |
| 판매 자동화 · 요청 물건 표시 스킬 | `tests/unit/test_new_skills.gd`, MetaService | ORPHAN | FR-45 의 스킬 10종에 없음 |
| `test_hundred_spawn_button_presses_are_safe` | `tests/integration/test_behavior_more.gd` | N/A | 개발용 F1 메뉴 안정성 |
| `test_every_item_has_icon_inside_sheet` | `tests/unit/test_item_icons.gd` | N/A | 에셋 무결성 검사 |

## 4. 일관성 경고

- `stories.md` 가 v1.3 으로 갱신되지 않았다. AC 문구에 마우스 드래그 · 클릭, 골드 · EXP, 30초 수면, WASD, 실패 3회 게임오버가 남아 있다 (story map 은 v1.3 기준 "변경" 으로 표시).
- `aidlc-state.md` 의 Current Stage 는 "완료" 인데, User Stories 와 U1~U5 의 Functional Design · Code Generation 이 `[ ]` (재오픈) 이다.
- U3 · U4 · U5 의 code-generation-plan 체크박스가 모두 `[ ]` 인데 상태 파일에는 "승인 완료" 로 적혀 있다.
- FR-36 은 "튜토리얼 120초" 인데 현재 구현은 99초 고정이다 (2026-11-28 변경, audit.md).
- FR-58 은 "튜토리얼 중 게임오버 없음" 인데 바닥 초과 게임오버 차단은 2026-11-28 에 추가되었다. 요구와 구현은 이제 맞지만 테스트가 없다.
- `build-and-test-summary.md` 는 143개 기준이고 현재는 148개다.
- `test_main_menu_has_three_options...` 의 이름은 "3개" 이지만 FR-59 의 메뉴는 6개다.

## 5. 보완 제안

| 대상 | 문제 | 보완할 산출물 | 담당 stage |
| --- | --- | --- | --- |
| US-01~18, SYS-04 의 AC | v1.3 과 다른 AC 문구 (AC-01-1, AC-13-1, AC-16-2 등) | stories.md | User Stories |
| FR-24, 32~37, 46, 49~52, 59 | 스토리 없음 | stories.md, unit-of-work-story-map.md | User Stories, Units Generation |
| AC-02-x, 03-2, 05-1, 08-x, 12-2, 13-x, 14-x, 16-3, 17-2, 18-2, SYS-04-x | 테스트 없음 | tests, 해당 unit code-generation-plan | Code Generation (U1 · U3 · U4 · U5) |
| NFR-03, 04, 07 | 확인 근거 없음 | build-and-test-summary.md (코드 검사 결과), TEST.md 수동 결과 | Build and Test |
| 구현 계획 FR · NFR 번호 | 옛 번호, NFR-08 · 09 | u1~u5 code-generation-plan.md | Code Generation |
| ORPHAN 기능 (가드, 마우스 허용, 밀어내기, 스킬 2종) | 근거 요구 없음 | requirements.md (FR 추가 또는 FR-45 갱신) | Requirements Analysis |
| `test_third_failure_is_game_over` | 폐기 규칙 검사 | 테스트 삭제 또는 FailureCounter 용도 재정의 | Code Generation (U3) |
| FR-36 | 튜토리얼 시간 값 불일치 | requirements.md | Requirements Analysis |

## 6. 한계

- AI 가 문서를 대조한 결과이며 기계 검증 (2.x `traceability.json` + 검사 엔진) 이 아님
- 테스트 안에 AC ID 가 거의 없어 (FR-03, NFR-01, NFR-03, US-01 만 등장) 테스트 함수 이름과 동작으로 대조했다
- 실행 결과는 테스트별 로그가 아니라 전체 결과 (`failed=0`) 로 판정했다
- ② 실행 결과 고리 = 과정 확장 (2.x Gate 3 범위 밖)

## 7. 사람 확인

- [ ] 점검 결과 검토 완료 (승인자: [ ], 시각: [ ])
