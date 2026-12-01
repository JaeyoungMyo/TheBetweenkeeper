# Traceability Check 결과 — ② Construction (Construction → Operations)

- **점검 시각**: 2026-12-01T00:00:00+09:00
- **회차**: 2 (1회차 미통과 → 보완 요청 후 재점검)
- **대상 결정**: 인자 `construction`
- **입력 파일**:
  - aidlc-docs/inception/requirements/requirements.md (v1.3, FR-01~63, NFR-01~07, 2026-12-01 보완)
  - aidlc-docs/inception/user-stories/stories.md (v1.3, 2026-12-01 갱신, US-01~30, SYS-01~04)
  - aidlc-docs/inception/application-design/unit-of-work-story-map.md
  - aidlc-docs/construction/plans/code-generation-plan.md ("v1.3 추적 표"), u1~u5-code-generation-plan.md
  - aidlc-docs/construction/build-and-test/build-and-test-summary.md, logs/test-run-2026-12-01.log
  - aidlc-docs/audit.md, aidlc-docs/backlog/TODO.md
  - tests/ 전체 (171개 테스트 함수, 모두 run_tests.gd 에 등록)

## 1. 요약

| 항목 | 값 |
| --- | --- |
| 판정 | **미통과** (GAP 1: FR-31 / AC-12-3) |
| 정방향 대상 수 | 103 (AC 95 · NFR 7 · 스토리 없는 FR 1) |
| OK | 84 |
| GAP | 1 |
| Deferred | 8 |
| N/A | 10 (정방향) + 2 (역방향) |
| ORPHAN (역방향) | 0 |
| 커버리지 | ② AC → 테스트 79/80 (폐기 · 향후 · 제외 AC 15개 제외), 테스트 → 실행 통과 171/171 |

- 실행 근거: `construction/build-and-test/logs/test-run-2026-12-01.log` 마지막 줄 `PBT seed=20261124 tests=171 failed=0`, FAIL 줄 0개.
- 1회차 대비: GAP 34 → 1, ORPHAN 7 → 0.

## 2. 정방향 추적 (요구 → 하위 산출물)

### ② Construction (6고리)

AC → 테스트 대응은 `code-generation-plan.md` 의 "v1.3 추적 표" 와 같다. 구현 계획 Step 은 u1~u5 code-generation-plan (번호 대응 주석 포함). `gaps` = `tests/integration/test_story_gaps.gd`.

| ID | User Story | Unit | 구현 계획 | 소스 · 테스트 | 실행 결과 | 상태 | 대상 · 사유 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| AC-01-1 ~ 01-4 | US-01 | U1 | U1 plan | gaps::test_ac_01_1, test_tutorial_slice::test_tutorial_lesson_one..., gaps::test_ac_01_4 | PASS | OK (4) | |
| AC-02-1, 02-2 | US-02 | U1 | U1 plan | gaps::test_ac_02_item_list_visible_and_updates_on_pickup | PASS | OK (2) | |
| AC-03-1 ~ 03-4 | US-03 | U1 | U1 plan | test_behavior_input, test_behavior_more, gaps::test_ac_03_2, test_multi_take::test_marked_items_taken_out_together | PASS | OK (4) | |
| AC-04-1, 04-2 | US-04 | U1 | U1 plan | test_behavior_input::test_drop_key_puts_item_on_floor, test_storage_flow::test_drop_on_map_goes_to_feet | PASS | OK (2) | |
| AC-05-1 ~ 05-3 | US-05 | U1 | U1 plan | gaps::test_ac_05_1, test_storage_flow::test_pickup_range_48, test_behavior_input::test_keyboard_pickup_and_store_in_slot | PASS | OK (3) | |
| AC-06-1 ~ 06-4 | US-06 | U1 | U1 plan | test_behavior_more::test_slot_rejects_over_weight_limit, test_storage_flow::test_overweight_stays_in_hand, test_weight_rules | PASS | OK (4) | |
| AC-07-1 ~ 07-3 | US-07 | U1 | U1 plan | test_movement_speed, test_weight_rules::test_carry_speed_does_not_depend_on_weight | PASS | OK (3) | |
| AC-08-1, 08-2 | US-08 | U1 | U1 plan | gaps::test_ac_08_1, gaps::test_ac_08_2 | PASS | OK (2) | |
| AC-09-1, 09-2 | US-09 | - | - | - | - | N/A (2) | 폐기 (RQ7 A) |
| AC-10-1 ~ 10-4 | US-10 | U2 | U2 plan | test_augment_rarity, test_economy::test_shop_buy_costs_sp_and_applies_augment | PASS | OK (4) | |
| AC-11-1 ~ 11-4 | US-11 | U3 | U3 plan | test_dungeon_rules, test_dungeon_properties, test_dungeon_slice, test_junk_policy::test_intake_always_contains_a_potion, gaps::test_ac_11_4 | PASS | OK (4) | |
| AC-12-1, 12-2 | US-12 | U3 | U3 plan | test_dungeon_rules::test_completion_depends_only_on_battles_left, test_dungeon_slice | PASS | OK (2) | |
| AC-12-3 | US-12 | U3 | - | - | - | **GAP** | 구현 없음: 10번째 던전 클리어 후 판 종료 (FR-31). D-17 은 엔딩 연출만 미정으로 둠 |
| AC-13-1 ~ 13-3 | US-13 | U3 | U3 plan | gaps::test_ac_13, test_dungeon_ui::test_dungeon_ui_runs_to_village_handoff | PASS | OK (3) | |
| AC-14-1, 14-2 | US-14 | U3 | U3 plan | gaps::test_ac_14 | PASS | OK (2) | |
| AC-15-1 ~ 15-3 | US-15 | U3 | U3 plan | test_tutorial_slice, test_dungeon_properties, test_quest_progress, test_junk_policy, test_quest_rules | PASS | OK (3) | |
| AC-16-1 ~ 16-3 | US-16 | U3 | U3 plan | gaps::test_ac_16_1, test_game_over_flow, test_meta::test_floor_overflow_at_forty_items | PASS | OK (3) | |
| AC-17-1, 17-2 | US-17 | U3 · U4 | U3 plan | test_quest_progress, test_village_flow | PASS | OK (2) | |
| AC-18-1, 18-2 | US-18 | U4 | U4 plan | test_dungeon_ui, test_dungeon_slice ("village handoff exactly once") | PASS | OK (2) | |
| AC-19-1 ~ 19-3 | US-19 | - | - | - | - | Deferred (3) | 향후 (RQ4 A) |
| AC-20-1 ~ 20-3 | US-20 | - | - | - | - | Deferred (3) | 향후 (D-16) |
| AC-21-1, 21-2 | US-21 | - | - | - | - | N/A (2) | 폐기 (RQ7 A) |
| AC-22-1, 22-2 | US-22 | U2 | U2 plan | test_behavior_more::test_shelf_augment_up_to_six, ::test_slot_augment_adds_slot_to_open_shelf | PASS | OK (2) | |
| AC-23-1 | US-23 | U3 | v1.3 추적 표 | test_junk_policy::test_quest_start_scatters_delivery_zone_items | PASS | OK | |
| AC-24-1 ~ 24-6 | US-24 | U4 | v1.3 추적 표 | test_village_flow, gaps::test_ac_24, test_junk_policy, test_village_rules | PASS | OK (6) | |
| AC-25-1 ~ 25-3 | US-25 | U2 | v1.3 추적 표 | test_meta, gaps::test_ac_25_3 | PASS | OK (3) | |
| AC-26-1 ~ 26-3 | US-26 | U2 | v1.3 추적 표 | test_codex, gaps::test_ac_26_3 | PASS | OK (3) | |
| AC-27-1, 27-2 | US-27 | U5 | v1.3 추적 표 | gaps::test_ac_27 | PASS | OK (2) | |
| AC-28-1 ~ 28-3 | US-28 | U5 | v1.3 추적 표 | test_main_menu, test_keyboard_only | PASS | OK (3) | |
| AC-29-1 ~ 29-3 | US-29 | U3 · U1 | v1.3 추적 표 | test_behavior_input, gaps::test_ac_29_3, test_floor_stack | PASS | OK (3) | |
| AC-30-1, 30-2 | US-30 | U2 | v1.3 추적 표 | test_meta::test_same_run_is_banked_only_once, test_active_skills::test_rebirth_needs_two_presses... | PASS | OK (2) | |
| AC-SYS-01-1 ~ 3 | SYS-01 | U5 | U5 plan | test_save_flow, test_continue_flow, test_save_properties | PASS | OK (3) | |
| AC-SYS-02-x, 03-x | SYS-02 · 03 | - | - | - | - | N/A (5) | 제외 (RQ3 A) |
| AC-SYS-04-1, 04-2 | SYS-04 | U5 | U5 plan | gaps::test_ac_sys_04_1, ::test_ac_sys_04_2 | PASS | OK (2) | |
| NFR-01 | - | U5 | - | tests/perf (로직만) | - | Deferred | 실제 FPS 는 PC 확인 (backlog/TODO.md) |
| NFR-02 | SYS-01 | U5 | U5 plan | test_save_properties | PASS | OK | |
| NFR-03 | - | U2 | v1.3 추적 표 | gaps::test_nfr_03 (직접 대입 3곳을 set_run_sp 로 수정) | PASS | OK | |
| NFR-04 | - | U1 | v1.3 추적 표 | gaps::test_nfr_04 | PASS | OK | |
| NFR-05 | - | 전체 | code-generation-plan | test_*_properties, test_prop_* | PASS | OK | |
| NFR-06 | - | 전체 | - | run_tests.gd 로그 | PASS | OK | |
| NFR-07 | - | U5 | v1.3 추적 표 | test_keyboard_only, test_behavior_input (자동 부분) | PASS | Deferred | 전체 루프 수동 확인 대기 (build-and-test-summary 2026-12-01, audit.md) |
| FR-38 | - | - | - | - | - | N/A | 제외 범위 (판매 퀘스트 · 출력공간) |

## 3. 역방향 추적 (근거 없는 항목)

| 항목 | 위치 | 상태 | 사유 |
| --- | --- | --- | --- |
| (1회차) `test_third_failure_is_game_over` | test_failure_counter.gd | 해소 | 삭제 |
| (1회차) NFR-08 · 09 참조 | u1 · u2 · u5 plan | 해소 | FR-53 · NFR-05 로 교체 |
| (1회차) 구현 계획 옛 FR 번호 | u1~u5 plan | 해소 | 번호 대응 주석 + code-generation-plan "v1.3 추적 표" |
| (1회차) 전달 영역 가드 · 마우스 허용 · 밀어내기 | dungeon_ui, keyboard_only, floor_rules | 해소 | FR-60 · FR-63 · FR-62 추가 |
| (1회차) 판매 자동화 · 요청 물건 표시 | MetaService | 해소 | FR-45 를 12종으로 갱신 |
| `test_hundred_spawn_button_presses_are_safe` | test_behavior_more.gd | N/A | 개발용 F1 메뉴 안정성 |
| `test_every_item_has_icon_inside_sheet` | test_item_icons.gd | N/A | 에셋 무결성 |

## 4. 일관성 경고

- 2026-12-01 밸런스 조정 (게임오버 35, 쓰러짐 80%, 전투 SP 3 · 클리어 SP 9) 이 requirements 에 반영되지 않았던 것을 이번에 FR-29 · 30 · 40 에 반영했다.
- 점검 중 작업 트리에 **다른 작업의 커밋되지 않은 변경** 이 있었다 (마을 판매 목록 고정 · 목록에 없는 아이템 던지기: `village_flow.gd`, `dungeon_ui.gd`, `test_village_flow.gd`, `tutorial_storage.gd`, `shelf_panel.gd`). 이 동작은 FR-32 · FR-34 문구와 다르다. 그 작업이 커밋될 때 requirements · stories (US-24) 갱신이 필요하다. 이번 점검의 실행 결과 (171 / 0) 는 그 변경이 포함된 작업 트리 기준이다.
- `test_meta.gd::test_floor_overflow_at_forty_items` 이름은 40 이지만 기준은 35 다 (테스트는 설정값을 읽어 통과).

## 5. 보완 제안

| 대상 | 문제 | 보완할 산출물 | 담당 stage |
| --- | --- | --- | --- |
| FR-31 / AC-12-3 | 10번째 던전 후 판 종료 구현 없음 | 구현 + 테스트, 또는 requirements 에서 보류 결정 기록 | Code Generation (U3) 또는 Requirements Analysis |
| 마을 판매 새 동작 | 요구 문구와 다름 (진행 중 작업) | requirements FR-32 · 34, stories US-24 | Requirements Analysis, User Stories |

## 6. 한계

- AI 가 문서를 대조한 결과이며 기계 검증 (2.x `traceability.json` + 검사 엔진) 이 아님
- 테스트 안 AC ID 는 `test_story_gaps.gd` 에만 있고, 나머지는 함수 이름과 동작으로 대조했다
- 실행 결과는 테스트별 로그가 아니라 전체 결과 (`failed=0`, FAIL 줄 0개) 로 판정했다
- ② 실행 결과 고리 = 과정 확장 (2.x Gate 3 범위 밖)

## 7. 사람 확인

- [ ] 점검 결과 검토 완료 (승인자: [ ], 시각: [ ])
