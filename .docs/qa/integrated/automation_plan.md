# 자동화 계획 (기존 자동 테스트 활용 · 추가 후보)

기준: 최신 master. 이번 업무에서 자동 테스트를 신규 구현하거나 기존 테스트를 수정하지 않았다.
기존 테스트 파일이 있다는 사실만으로 PASS 를 부여하지 않는다. 실제 실행 결과와 assert 본문 확인이 필요하다.

## 1. 기존 자동 테스트 구성 (확인된 범위)

| 구분 | 위치 | 파일 수 (근사) |
|---|---|---:|
| 단위 테스트 | `tests/unit/` | 다수 |
| 통합 테스트 | `tests/integration/` | 다수 |
| 저장 안전성 | `tests/save_safety/` | 13 |
| 커버리지 · 성능 · 장면 | `tests/coverage/`, `tests/perf/`, `tests/scene/` | 다수 |
| 공식 검증 | `tools/verify_all.sh` (master 병합 직전 전체 검증) | 1 |

전체 `.gd` 테스트 파일은 193개다. 이번 계획은 케이스 영역별로 대응 파일을 확인한 결과다.

## 2. 영역별 활용 계획

| 영역 (케이스 ID) | 기존 자동 테스트 (대응 파일) | 판정 | 자동 검증 범위 | 추가 자동화 후보 |
|---|---|---|---|---|
| 설정 (TC-SET) | `unit/test_settings.gd`, `unit/test_settings_focus.gd`, `unit/test_key_bindings.gd`, `unit/test_settings_modal_mouse.gd` | 부분 | 값 저장 · 복원, 키 재지정 · 고정 키 거부, 방향키 별칭, 취소 시 미적용, Ctrl+Tab | 화면 모드 · FPS 목록 (데이터 대조) |
| 메뉴 (TC-MENU) | `integration/test_menu_return_input_guard.gd`, `integration/test_village_flow.gd` (간접) | 부분 | 메뉴 복귀 입력 가드 | 이어하기 활성 상태, 새 게임 확인 흐름 |
| 튜토리얼 (TC-PRO) | `integration/test_tutorial_*.gd` (B2, fix02, guide_pose, hud_order, practice_a·b·c, slice, text_p21, first_item_highlight_p21), `unit/test_tutorial_skip.gd` | 부분 | 재도전 20·20·30초, 유휴 5·10초, 목표 배너, 수면 고정 30초, 마지막 장 버튼 없음, 건너뛰기 1회, 실패 1회 낙하 | 수면 6초 · 버튼 기대 (기대 확정 후) |
| 프롤로그 (TC-PRO-01~03) | `unit/test_prologue_player.gd`, `unit/test_prologue_route.gd`, `unit/test_prologue_gallery.gd` | 높음 | 계획 파일 일치, 1회 재생, 스킵 키 3종, BGM 정지 시점, 입력 유예, 갤러리 복귀 | 실제 BGM 겹침 청취 (C) |
| 창고 · 선반 (TC-STO) | `unit/test_storage_flow.gd`, `unit/test_storage_properties.gd`, `unit/test_carry_capacity.gd`, `unit/test_auto_drop_zone.gd`, `unit/test_auto_sell_shelf.gd`, `integration/test_inventory_window.gd` | 부분 | 적재 · 상한 · 용량 15 · 자동 정리 | 마우스 끌어놓기 · Ctrl 다중 (입력 자동화 필요) |
| 입고 · 던전 (TC-ITM · TC-DGN) | `unit/test_dungeon_rules.gd`, `unit/test_dungeon_properties.gd`, `integration/test_dungeon_slice.gd`, `integration/test_debug_dungeon_time.gd` | 부분 | 입고 최소 1, 던전 데이터 규칙 | 던전 1~10 데이터 전수 대조 (TC-DGN-06) |
| 긴급 요청 (TC-URG) | `unit/test_quest_rules.gd`, `unit/test_quest_progress.gd`, `unit/test_quest_timing.gd`, `unit/test_quest_supply.gd`, `unit/test_quest_stock_phase2.gd`, `unit/test_urgent_category_delivery.gd`, `integration/test_urgent_alarm.gd`, `integration/test_settle_failure_flow.gd` | 높음 | 진행 · 타이밍 · 공급 · 재고 · 전달 분기 | 수량 · 제한 시간 데이터 대조 (기대 확정 후), 낙하 비율 상수 (구현 확인 후) |
| 휴식 · 판매 (TC-CMP) | `unit/test_village_rules.gd`, `integration/test_village_flow.gd`, `integration/test_night_lighting.gd`, `unit/test_night_dim.gd`, `unit/test_auto_sell_shelf.gd` | 부분 | 판매 규칙 · 조명 규칙 | 최소 보관 수량 데이터 대조 (TC-CMP-08), 판매 SP 5개당 1 |
| 스킬 · 증강 (TC-SKL) | `unit/test_skill_tree.gd`, `unit/test_skill_behavior_10.gd`, `unit/test_new_skills.gd`, `unit/test_survival_skills.gd`, `unit/test_skill_balance_final.gd`(integration), `unit/test_slot_skill_cap.gd`, `integration/test_active_skills.gd`, `integration/test_active_skill_hud_drop.gd`, `unit/test_augment_v22_*.gd` (draw · effects · round · a_series), `integration/test_augment_v22_*.gd` (card_b · manual_qa · qa_fix · remaining), `unit/test_augment_rules.gd`, `unit/test_augment_rarity.gd` | 부분 | 증강 42종 효과 참조 (ID 별 아래 3절), 선택 · 리롤 · 확률 규칙, 액티브 스킬 | 스킬 수량 기준 (24 · 25) 확정 후 목록 테스트 |
| 정산 · 게임오버 (TC-STL) | `integration/test_settle_failure_flow.gd`, `integration/test_game_over_flow.gd`, `integration/test_ending_settlement.gd` | 부분 | 정산 실패 흐름, 게임오버, 1회 지급 | 환생 두 번 확인 흐름 |
| 엔딩 (TC-END) | `integration/test_ending_*.gd` (choice_flow, image_fallback, playback_flow, recovery_5_4r1, recovery_5_4r3, scene_flow, state_5_4r3), `integration/test_true_ending_*.gd` (confirm_flow, d10_flow, flow, intro_flow), `unit/test_ending_*.gd`, `unit/test_true_ending*.gd` | 높음 | 재생 흐름, 복구, 진엔딩 확인 · 1회 반영 | 엔딩 선택 화면 제거 확인 (TC-END-07) |
| 도감 (TC-CDX) | `unit/test_codex.gd`, `integration/test_codex_screen.gd`, `integration/test_codex_replay_keyboard.gd`, `unit/test_ending_codex.gd` | 부분 | 잠금 표시, 키보드 재생 | 요약 집계 (탭 N/M) 데이터 대조 (TC-CDX-04) |
| 저장 (TC-SAV) | `integration/test_save_flow.gd`, `integration/test_save_protect_5_4r5.gd`, `unit/test_save_codec.gd`, `unit/test_save_properties.gd`, `save_safety/test_save_safety_*.gd` (step03, v019, fix, p3, r4, r5, unsupported) | 높음 | 저장 · 손상 · 미지원 · 권한 · 임시 파일 | 수면 중 저장 재개 (TC-SAV-07) 자동화 검토 |
| UI · 아트 · 사운드 (TC-UIA) | `unit/test_font_service.gd`, `unit/test_hero_stage.gd`, `unit/test_quest_outline_visual.gd` | 낮음 | 글꼴 로드, 연출 상태 | 잘림 · 겹침은 자동화 한계 → 대표 실기 |
| 안정성 (TC-STB) | `save_safety/` 묶음, `integration/test_menu_return_input_guard.gd` | 부분 | 저장 중 실패 · 입력 가드 | 긴 플레이 안정성 (성능 · 메모리) 자동화 검토 |
| 밸런스 (TC-PLY-05) | `tools/balance/` 고정 시뮬레이터, `tests/unit/test_balance_*.gd` (persona · buy_policy · strategy_pick) | 높음 | 패르소나 값 · 구매 정책 | 측정 결과 확정 후 연결 (대표 확인 후 실행) |

판정 표기: 높음 = 기대 결과 대부분이 자동 대응 가능. 부분 = 일부만. 낮음 = 대부분 실기 필요.

## 3. 증강 42종 자동 검증 참조 (ID 기준)

`data/augments/augments_v22.json` 의 증강 ID 42개 모두 테스트 파일에서 참조된다 (1~6회). 참조는 존재만 뜻하며 효과 assert 는 본문 확인이 필요하다.

| 참조 수 | 증강 ID |
|---|---|
| 1회 | C02, O03, D02, D07, R02, R04, R05 (7개. 수동 QA 보조 파일 또는 단일 테스트 참조) |
| 2회 이상 | 나머지 35개 (효과 테스트 파일 포함 여부는 파일별로 다름) |

후속 작업: 42종 각각의 효과 assert 를 `test_augment_v22_effects.gd` 와 대조한다. 참조가 수동 QA 보조 파일 (`manual_qa_augment_*.gd`) 뿐인 증강은 자동 효과 검증이 없을 수 있다.

## 4. 추가 자동화 후보 (구현은 별도 업무)

| 번호 | 후보 | 이유 | 우선순위 |
|---|---|---|---|
| A-1 | 던전 1~10 데이터 대조 (수량 · 제한 시간 · 입고 범위 · 보관 수량) | 기대 결과와 데이터 차이 확인 (TC-URG-02, TC-CMP-08, TC-DGN-06) | 높음 |
| A-2 | 낙하 비율 · 바닥 게임오버 기준 상수 검증 | 구현 상수 미확인 (TC-URG-11, TC-URG-14) | 높음 |
| A-3 | 판매 SP 규칙 · 판매 시간 계산 | 데이터 근거 있음. 단위 검증 보강 (TC-CMP-09) | 중간 |
| A-4 | 도감 요약 집계 (획득 수 · 전체 수) | 기대 수치 불일치 (TC-CDX-04) | 중간 |
| A-5 | 스킬 목록 · magic_light 포함 검증 | 수량 기준 미확정 (TC-SKL-04) | 높음 |
| A-6 | 마우스 끌어 놓기 · Ctrl 다중 선택 | 현재 자동 입력 검증 부족 (TC-STO-03~04) | 중간 |
| A-7 | 수면 중 증강 확정 후 저장 재개 | 복구 조건 중요도 높음 (TC-SAV-07) | 높음 |
| A-8 | 긴 플레이 안정성 (메모리 · 크래시) | 자동화 가능성 검토 (TC-STB-01) | 중간 |
| A-9 | 설정 값 범위 (FPS · 해상도 목록) | 기대 목록과 데이터 대조 (TC-SET-03) | 낮음 |

## 5. 자동화하지 않는 항목 (대표 또는 AI 실기)

- 연출 체감, 가독성, 잘림 · 겹침의 시각 판단 (TC-UIA-01, TC-UIA-06, TC-DGN-07, TC-END-04).
- 사운드 청취 (TC-UIA-03~05, TC-PRO-03).
- 재미 · 피로도 · 난이도 체감 (TC-PLY-02~04).
- 실제 PC 환경만의 문제 (TC-MENU-09).
- 창 포커스 이탈 실제 동작 (TC-STB-02).

## 6. 검증 방법

- 자동 테스트 실행은 변경 영향 범위의 관련 테스트만 수행한다 (`TEST_ONLY=<파일 일부> tools/isolated_run.sh godot --headless --path . -s res://tests/run_tests.gd`).
- 전체 검증은 master 병합 직전 `tools/verify_all.sh` 에서 수행한다.
- 이번 업무에서는 자동 테스트를 실행하지 않았다.

## 7. AUTO-01 진행 기록 (2026-12-24, 기준 8e64afd3 · 0.43.0)

- 구현: A-1 던전 데이터 불변 조건 테스트 `tests/unit/test_dungeon_data_invariants.gd` (5개 PASS). 러너 `TEST_FILES` 에 등록.
- 기존 충분: A-4 (`test_codex.gd`), A-9 (`test_settings.gd`).
- 보류: A-2 (상수 미확인), A-5 (스킬 수량 기준 미확정).
- 추가 필요 (미구현): A-3 (판매 SP 로직이 장면 코드에 있음), A-7 (수면 중 저장 재개 assertion 미확인).
- AI 실기 전환: A-6 (마우스 입력).
- 미실행: A-8 (장시간 안정성).
- 결과 상세: `.docs/tasks/INTEGRATED-QA-01/INTEGRATED-QA-01-AUTO-01_result.md`

## 8. AUTO-01-CONTINUE 자동화 대상 상태 (2026-12-24, 기준 2fc94153 · 0.43.0)

판정 규칙: 실제 assertion 을 케이스 기대 결과와 대조한 것만 PASS · PARTIAL. 나머지는 NOT RUN 이며 영역 실행 통과는 근거로 쓰지 않는다.

| 케이스 | 방법 | 판정 | 근거 |
|---|---|---|---|
| TC-MENU-02 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-MENU-05 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-SET-03 | A+B | PARTIAL | test_settings.gd |
| TC-SET-04 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-SET-05 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-SET-07 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-SET-08 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-SET-09 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-SET-10 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-SET-11 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-SET-13 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-SET-14 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-SET-15 | A | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-PRO-01 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-PRO-02 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-PRO-05 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-PRO-08 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-PRO-09 | A | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-PRO-10 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-PRO-11 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-PRO-12 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-PRO-13 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-PRO-15 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-PRO-16 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-MOVE-02 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-MOVE-03 | A | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-STO-06 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-STO-10 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-STO-12 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-STO-13 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-ITM-01 | A | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-ITM-02 | A | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-ITM-03 | A | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-ITM-04 | A | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-URG-01 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-URG-02 | A | PARTIAL | 신규 불변 테스트 · 기대값 보류 |
| TC-URG-03 | A | PARTIAL | 신규 불변 테스트 · 기대값 보류 |
| TC-URG-04 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-URG-05 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-URG-06 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-URG-08 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-URG-10 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-URG-11 | A | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-URG-13 | A | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-URG-14 | A+B | PARTIAL | test_game_over_flow.gd · 한계 값 보류 |
| TC-DGN-06 | A | PARTIAL | 신규 test_dungeon_data_invariants.gd · 기대값 보류 |
| TC-CMP-06 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-CMP-08 | A | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-CMP-09 | A | PASS | 신규 test_village_sell_sp.gd |
| TC-CMP-10 | A+B | PARTIAL | test_village_flow.gd · 신규 test_village_sell_sp.gd |
| TC-CMP-12 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-SKL-01 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-SKL-02 | A | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-SKL-03 | A | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-SKL-04 | A+B | PARTIAL | test_magic_light.gd · 수량 보류 |
| TC-SKL-06 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-SKL-08 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-SKL-09 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-SKL-10 | A | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-SKL-12 | A | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-SKL-13 | A | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-SKL-14 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-STL-01 | A | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-STL-02 | A+B | PARTIAL | test_game_over_flow.gd (8/8 통과) |
| TC-STL-03 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-STL-04 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-STL-05 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-STL-06 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-END-01 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-END-02 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-END-03 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-END-05 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-END-06 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-CDX-03 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-CDX-04 | A+B | PARTIAL | test_codex.gd |
| TC-CDX-06 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-CDX-07 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-SAV-01 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-SAV-02 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-SAV-03 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-SAV-04 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-SAV-05 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-SAV-06 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-SAV-07 | A+B | PARTIAL | test_augment_v22_qa_fix.gd (10/10 통과) |
| TC-SAV-08 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-SAV-09 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-STB-04 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-STB-05 | A+B | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |
| TC-PLY-05 | A+D | NOT RUN | 영역 실행 통과 · 케이스 assertion 미대조 |

실기 이관 (자동 판정 대상 아님): TC-STO-03~04 (마우스 · Ctrl), TC-STB-01 (장시간, A-8 미실행) 등은 AI 실기에서 확인한다.
