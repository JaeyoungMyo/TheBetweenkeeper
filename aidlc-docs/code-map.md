# 코드 지도 (어디에 무엇이 있나)

큰 파일 (`dungeon_ui.gd` 938줄, `storage_room.gd` 909줄 등) 을 다 읽기 전에 이 표로 자리를 찾는다. 함수 이름으로 적었으니 `grep -n "func 이름"` 으로 바로 간다. 구조가 바뀌면 이 문서도 고친다.

## 데이터 (값은 코드가 아니라 여기서 바꾼다)

| 무엇 | 파일 · 키 |
|---|---|
| 던전 (전투 수, 입고, 요청 수 · 수량 · 시간, 보스 · 중간 보스, 입고 회복약 비율) | `data/dungeons/dungeons.json` (`battle_*`, `intake_*`, `quest_*`, `boss_*`, `midboss_*`, `intake_potion_ratio`) |
| 던전별 입고 후보 (던전마다 전체 목록, `DungeonTable.items_for` · `categories_for`) | `data/dungeons/dungeon_items.json` |
| 마을 판매 (시간, 최소 수량) | `data/village/village.json` (`sell_reserve_by_dungeon`) |
| 스킬 · 판 포인트 | `data/skills/skills.json` |
| 증강 · 등급 · 가격 | `data/augments/augments.json`, `rarity.json`, `data/economy/economy.json` |
| 아이템 46종 (이름 · 분류) · 그림 | `data/items/*.tres` · `assets/art/items/<분류>/*.png` (256×256, 표시 `ItemData.WORLD_SCALE` · `FILTER`) |
| 값 표 문서 다시 만들기 | `python3 aidlc-docs/balance/generate.py` |

## 흐름별 위치

| 흐름 | 순수 규칙 (테스트하기 쉬움) | 상태 · 진행 | 화면 쪽 |
|---|---|---|---|
| 던전 진행 (전투 · 쉬는 시간 · 보스 · 수면) | `DungeonRules` (`midboss_battles`, `spawn_battles_in`, `ensure_potion`, `potion_for`) | `DungeonFlow` (`start`, `begin_battle`, `finish_battle`, `battle_seconds`, `boss_quest_times`, `boss_quest_spec`, `quest_spec`, `potions_needed_next`, `intake_potions`, `begin_sleep` · `tick_sleep`) / `DungeonManager` (`start_dungeon`, `start_battle`, `boss_tick`, `finish_battle`, `_process` = 바닥 게임오버 · 요청 시간 · 수면) | `dungeon_ui.gd`: `_start_dungeon`, `_begin_battle`, `_process` (요청 중이면 시간 멈춤) |
| 입고 | `DungeonRules.ensure_potion`, `ScrollEffects.is_scroll_roll` | `DungeonFlow.intake_pool`, `fixed_intake_kinds`, `start_drop` | `dungeon_ui._on_intake` (회복약 보장 · 주문서 1.5%) |
| 자동 낙하 영역 (ITEM-DROP-AREA-01, 0.33.1) | `WorldView.auto_drop_zone(item_half)` (바닥 페이드 안쪽, 좌·우·하만 축소) | `ItemManager.auto_drop_position` (자동 낙하 전용 · `auto_drop_bounds`), `floor_position` (수동 · 기존 한계), `drop_stored(..., auto)` | `storage_room.add_item(..., auto)` · `grant_shelf`, `dungeon_ui` 입고 · 흩기 · 쓰러짐 · `_place_floor`. 튜토리얼 고정 좌표와 수동 배치는 그대로 |
| 요청 물건 보호 (0.43.1) | `DungeonManager.is_protected` (전달과 같은 `QuestRules.line_matches`) | 자동 줍기 · 임시 보관 `try_temp_store` · 판매 자동화 `_auto_sell` · 증강 `_v22_pick_extra` (O02 · A02 · D02 · D07 · M04 · R02) · `_v22_m06_extra` · `_v22_a05_extra` · `_v22_remote_pick` (A06) |
| 긴급 요청 | `QuestRules.build_lines_from_items` (회복약 1 + 회복약 · 무기 · 방어구 · 장신구 · 음식 무작위, `keep_potions`, 그 던전에 없는 분류 제외 `categories`) | `QuestController` (`spawn`, `_start` = short 판정 · `before_start` 흩기 · `_evaluate`, `activate_pending`), `Quest`, `DeliverySpace` / `DungeonManager._quest_items` (선반 · 바닥 · 손 · 포탈), `_outcome` · `_handle` | `dungeon_ui`: `deliver_ids` (끝나면 `room.close_inventory()` 자동), `_quest_needs_met`, `wants_for_quest`, `_on_quest_result`; `item_view.gd` `sync` (전달된 것은 바닥에서 숨김) |
| 쓰러짐 | `MetaService.collapse_drop_ratio` | `FailureCounter`, `DungeonManager._handle` → `hero_collapsed` | `dungeon_ui._on_hero_collapsed` (선반 → 바닥) |
| 게임오버 · 판 끝 | `DungeonManager.floor_limit` | `DungeonManager._process` → `floor_overflow_reached` / `run_cleared` | `dungeon_ui._show_game_over`, `_on_run_cleared`, `_bank_run` |
| 마을 판매 | `VillageRules` (`load_config`, `sell_key`, `reserve_for`, `keep_text`, `time_limit`) | `VillageFlow` (`open`, `build_list`, `_sell_ready`, `tick`, `finish_now`) | `dungeon_ui`: `_on_village_visit`, `_open_village`, `_auto_sell`, `_process_village`, `_finish_village`, `_village_end_btn` (판매 끝내기 → `_on_village_end_pressed`) |
| 증강 (던전 끝) | `AugmentPool` | `EconomyManager` (`refresh_offers`, `buy_offer`, `choose_augment`, `price_of`, `reroll`) | `growth_ui.gd` (`open_run_end`) |
| 스킬 · 환생 · 포인트 | - | `MetaService` (`upgrade`, `requirement_met`, `bank`, 스킬별 효과 함수) | `skill_panel.gd`, `skill_book_node.gd` |
| 선반 · 보자기 · 줍기 | `SlotRules`, `CarryRules`, `FloorRules`, `StorageService`, `InventoryMode` | `ItemManager` (`try_pick_up`, `place_carried`, `take_out`, `drop_stored`, `floor_to_shelves`, `bag_to_shelves` = 자동 정리), `FacilityState` | `storage_room.gd` (`add_shelf`, `grant_shelf`, `add_slot_next`, `auto_pick`, `auto_sort`, `_use_scroll`, `shelf_of`, `_unhandled_input` = 바닥 · 선반 · 전달 영역 클릭, `_make_bag_button` = 보자기 버튼), `inventory_window.gd` (E 창, `close_requested` · 닫기 버튼 `BagCloseFrame`), `active_skill_slot.gd` (PNG 아이콘 · 흑백 쿨타임), `player_controller.gd` (이동 속도) |
| 주문서 | `ScrollEffects` (효과 표 · 추첨) | `MagicService` (지속 효과, `clear`) | `storage_room._use_scroll` |
| 메인 메뉴 H2 | `docs/design/main_menu/layout.json` (1280×720 기준 좌표) | `main_menu.gd` (`_build_rows`, `_fit_layout`) | `main_menu_row.gd` (버튼 상태, 물품 Hover와 클릭) |
| 저장 · 이어하기 | `SaveCodec`, `SaveData` | `SaveService` (`save_point`, `load_save`, `delete_save`) | `game_room.gd`, `main_menu.gd` |
| 저장 안전 쓰기 · 복구 (TECH-001) | `SafeStore` (`commit`, `resolve`, `retire`, `preserve_unsupported`, `writing_of`, `copying_of`, `_claim` (빈 작업 슬롯 선택, 기존 파일 보존), `is_work_slot`, 판 정리 (`abandon_run`, `_finish_settlement`) 는 작업 슬롯을 읽지도 지우지도 않음: 새 쓰기 작업 파일 · 복사 작업 파일은 복구 후보가 아님) | `SaveService` (`settle_run`, `settle_complete`, `recover_settlement`, `abandon_run`, `main_blocked`), `MetaService` (`save_meta`, `load_meta`) | `dungeon_ui.gd` (`_bank_run`), `pause_menu.gd` (`can_resume`: 정산 기록 상태가 none 일 때만 계속하기 허용), `main_menu.gd` |
| 새 게임 확인 (UX-001) | `NewGameConfirm` | `main_menu.gd` (`_new_game`, `_start_new_game`) | — |
| 튜토리얼 | - | - | `tutorial_storage.gd` |
| 설정 · 키 | `KeyBindings`, `UiText` | `SettingsService` | `settings_panel.gd`, `settings_visuals.gd` (아이콘 · 키보드 · 마우스 그림), `pause_menu.gd` |

## 용사 패널 시제품 (HERO-DUNGEON-01 D01, 0.26.0)
| 무엇 | 파일 · 함수 |
|---|---|
| 무대 (상태 → 연출, 시각 전용) | `scripts/ui_dungeon/hero_stage.gd` (`HeroStage.advance(snap, delta)`, `defeat`, 상수 = 위치 · 배율 · 연출 시간, 던전별 배경 · 발 위치 · 적은 `STAGES`) |
| 야영지 (휴식 · 상인 판매, 모든 던전) | `hero_stage.gd` `_advance_camp` (`camp` = rest · sale · leave), 좌표 · 시간 상수, `Zzz` · `DungeonFlow.sleep_total()` |
| 게임 상태 전달 · 진행 바와 교대 | `dungeon_ui.gd` `_sync_stage`, `_apply_stage_visibility`, `set_progress_visible` |
| 회색 처리 · 테스트 | `shaders/stage_gray.gdshader`, `tests/unit/test_hero_stage.gd` |

## 긴급 요청 발생 시점 (ADD01, 0.28.1)
전투 시작 `DungeonManager.start_battle` (일반 요청은 `held_requests`) → `dungeon_ui` 가 매 프레임 `battle_tick(경과)` → `DungeonFlow.ENCOUNTER_SECONDS` 뒤 `_start_held` · `_try_pending` · `boss_tick`. 테스트 `tests/unit/test_request_encounter.gd`

## 신호 (DungeonManager → 화면)

`intake_ready` → `_on_intake` · `hero_collapsed` → `_on_hero_collapsed` · `quest_started` / `quest_result` · `boss_started` · `midboss_started` (알림) · `dungeon_completed` (증강 제안) · `village_visit_ready` (마을) · `run_cleared` · `floor_overflow_reached` · `delivery_changed` · `delivery_scattered`

## 프롤로그 (P-02, 독립 재생기)

| 파일 | 역할 |
|---|---|
| `scenes/prologue/prologue.tscn` | 독립 실행 씬. 열면 자동 재생, 끝나면 검은 화면에 `PROLOGUE_END reason=...` 출력 |
| `scripts/prologue/prologue_player.gd` | 재생기: `start(entries)` · `advance(delta)` · `finished(reason)` (completed · skipped · error, 재생당 1회). 자막 · 게시문 · 계약서 · 흰 전환 · 흔들림 · 전용 음향 채널 (BGM · SFX 버스) |
| `data/prologue/timeline.json` | 구간별 시간 (0–28초), 원화 경로, 자막, 게시문 · 계약서 문구와 영역 (정규화 rect), 음향 · 효과 지정 |
| `assets/art/illustrations/prologue/cut_01~06.png` | 승인 원화 7장 (cut_05a · 05b 포함) |
| `tests/unit/test_prologue_player.gd` | 타임라인 · 컷 경계 · 종료 신호 · 스킵 · 입력 방어 · 원화 누락 · 포커스 |

게임 새 게임 경로와 메인 메뉴는 아직 연결하지 않았다 (P-04). 음원은 기존 `audio/bgm/theme_main.ogg`, `audio/sfx/quest_fail_spill.ogg`만 쓴다.

- 도감 다시 보기 (P-05): `scripts/ui/codex_panel.gd` 의 프롤로그 탭 (`PROLOGUE_TAB`, `_play_prologue`, `_on_prologue_finished`) 이 `scenes/prologue/prologue.tscn` 을 도감 위에 겹쳐 띄운다. 시청 표시 · 튜토리얼 상태는 건드리지 않는다.

## 도구

| 도구 | 쓰임 |
|---|---|
| `tools/bump_version.py <새 버전> "<요약>" ["<변경 줄>" ...]` | 버전 올리기: `project.godot`, 기획서 머리말 · 변경 기록 새 절, `TEST.md` 머리말, `aidlc-state.md` 를 한 번에 |
| `tools/ship.sh "<커밋 메시지>"` | 마무리: master 받기 → `tools/verify_all.sh` 게이트 → `TEST.md` · `aidlc-state.md` 테스트 수 갱신 → 커밋 → 브랜치 push → master fast-forward (게이트 실패면 커밋 · push 안 함) |
| `tools/verify_all.sh` | 검증 게이트: 일반 회귀 → 저장 안전 러너 → 별도 프로세스 재시작 (실제 종료 코드 · 요약 · 오류 줄 검사, 앞 단계 실패 시 뒤 단계 중단) |
| `tools/run_tests.cmd` | Windows 테스트: 임시 APPDATA · LOCALAPPDATA 격리, 일반 · 저장 안전 별도 프로세스, 종료 코드 확인 |
| `tests/tools/test_verify_gate.sh` | 게이트 종료 판정 검증 (가짜 godot, 실제 push 없음) |
| `tests/save_safety/restart_probe.gd` | 별도 프로세스 재시작 검증 (임시본 단독 복구) |
| `tools/balance/run_balance.gd` | 밸런스 시뮬레이션 (`tools/balance/README.md`) |
| `TEST_ONLY=<파일 이름 일부> godot --headless --path . -s res://tests/run_tests.gd` | 관련 테스트만 빠르게 |

## 멀티 엔딩 (v0.20.0)
| 흐름 | 규칙 · 계산 | 상태 · 기록 | 화면 · 진입 |
|---|---|---|---|
| 판 안 통계 · 판정 | `EndingRules` (`evaluate`, `plan`, `settle_payload`, `auto_pick`, `final_id`), `EndingStats` | `EconomyManager.ending`, `EconomyManager.ending_choice` (정산 실패 · 구버전 선택 대기, 판 저장 `ending_choice`) | `dungeon_ui.gd`: `_on_run_cleared`, `_settle_clear`, `_finish_clear`, `_on_settle_retry`, `_keep_failed_clear`, `resume_ending_choice`; `game_room.gd` `_continue_game` (저장 지점 `ending_choice`) |
| 도감 엔딩 탭 · 기억 조각 | `EndingCodex` (`entries`, `summary`) | 읽기 전용 (`MetaService.codex_endings`, `ending_fragments`) | `codex_panel.gd` 5번째 탭 "엔딩" |
| 정산 · 영구 기록 | `SaveService.settle_complete` (payload), `MetaService.bank` | 정산 저널 `settlement.cfg` (jv=2) | `dungeon_ui._bank_run` |
| 정산 SP · 조각 크레딧 표시 (0.38.0) | `SaveService.last_granted_fragments` (실제 신규 지급만) | 요청 키 `EndingPlayback.request.settle` (표시 전용) | `dungeon_ui.gd` `_note_granted_fragments` · `_settle_lines` → `ending.gd` `_credits_text` |
| 새 게임 포기 안내 | — | — | `main_menu.gd` `_open_new_game_confirm` (선택 대기 판이면 손실 문구 추가) |
| 엔딩 진입 ID | — | `EconomyManager.final_ending` (4단계에서 소비) | `scripts/ending/ending.gd` (아직 변경 없음) |
| 엔딩 재생 (4단계) | `EndingPlayback` (`cuts_for`, `can_view`, `playable`, `request_replay`, `take_request`), `data/endings/playback.json` | 정적 요청 `EndingPlayback.request` (한 번 읽고 비움), 복귀 칸 `return_to` | `scripts/ending/ending.gd` (상태 기계: 자동 · 수동 다음 · 건너뛰기, 완료 1회) ← `dungeon_ui` (`_finish_clear`, `_play_game_over_ending`), `codex_panel.gd` (`_on_replay`, `_update_replay`), `main_menu.gd` (`_restore_codex_return`) |
| 디버그 던전 시간 정지 (DEBUG-DUNGEON-01, 0.23.0) | `DebugClock` (`scripts/dungeon/debug_clock.gd`: `held` 정지 · `auto_events` 재개 시 자동 이벤트, `frozen()` · `auto_blocked()`) | `DungeonManager.time_stopped` (정지 포함), `start_battle` · `boss_tick` · 수면 자동 종료 게이트, `debug_spawn_quest` · `debug_force_quest` | `dungeon_ui.gd` `_process` (자동 전투 · 쉬는 시간 종료 게이트), `debug_advance` · `debug_menu.gd` '00' 그룹 |
| F1 엔딩 검수 진입 (0.19.43 · 0.19.44) | `DebugMenu.ENDING_QA_IDS`, `enter_ending` (`MetaService.bank` grants 로 도감 기록 → `EndingPlayback.request`: G00 은 source `gameover`, 나머지는 `clear` 로 정상 크레딧 경로), `_build_ending_qa` | 실제 메타 저장 (디버그 판 아님) | `autoload/debug_hub.gd` (전역 F1 · 장면 알림, 개발 빌드만) → `scripts/ui/debug_menu.gd` (`_shortcut_input`, `_build_menu`) → `scripts/ending/ending.gd` |
| 기억 조각 · 엔딩 문구 (4단계) | `EndingCodex` (`texts`, `ending_name`, `entries`) | `data/endings/texts.json` | `codex_panel.gd` 엔딩 탭 |
| 새 게임 보호 (4단계) | `SaveService.peek_choice_ready` · `peek_point` (읽기 전용) | 판 저장 (변경 없음) | `main_menu.gd` `_open_pending_choice_dialog` (`NewGameConfirm.open(message, title, ok)`) |
| 진엔딩 자격 · 지급 · 단계 (5단계) | `TrueEnding` (`eligible`, `grant_for`, `is_pending`, `ENTRY_ENABLED`) | `EconomyManager.true_phase`, 판 저장 키 `true_ending` | `dungeon_ui.gd` `_settle_clear` (확정 단계일 때만 T00 추가), `save_data.gd`, `save_service.gd` `peek_true_pending`, `main_menu.gd` `_open_pending_choice_dialog(true)` |
| 용사의 마지막 요청 창고 모드 (5-2) | `LastRequestMode` (`check_feet`, `retry`, `completion_requested`) | 없음 (창고 씬 로컬 상태) | `storage_room.gd` `enter_last_request` / `exit_last_request` / `_last_request_tick`, `player_controller.gd` `set_dash_disabled` |
| 마지막 요청 전역 정지 · 백색 페이드 (5-2 잔여) | `LastRequestMode.running`, `begin_fade` / `end_fade` / `_reset_fade` | 없음 | `autoload/dungeon_manager.gd` · `autoload/magic_service.gd` · `scripts/ui_dungeon/dungeon_ui.gd` `_process` 시작 가드 |
| 마지막 요청 HUD 숨김 · 메뉴 보존 (5-2 C) | `storage_room.gd` `_hide_hud_for_last_request` (`_last_request_hidden`) | 없음 | 일시정지 · 증강 · 디버그 · 저장 오류 안내는 유지, 스킬 바 · 던전 UI · 가방 창은 숨김 |
| 진엔딩 D10 분기 · INTRO / REQUEST 저장 (5-3a) | `TrueEnding.route_clear`, `begin_intro_save`, `advance_to_request_save`, `resume_kind` | 판 저장 point `true_intro` / `true_request`, 키 `true_ending` | `dungeon_ui.gd` `_on_run_cleared` · `_begin_true_intro` · `resume_true_intro` · `resume_true_request`, `ending.gd` `_finish_true_intro`, `game_room.gd` `_continue_game` |
| 진엔딩 고정 정산 · CONFIRMED · 영구 정산 (5-3b) | `TrueEnding.build_plan`, `plan_valid`, `begin_confirm_save`, `settle_confirmed`, `finish_done_save`, `sanitize_plan` | 판 저장 키 `true_plan`, point `true_confirmed` / `true_done` | `dungeon_ui.gd` `_begin_true_intro` · `_arm_true_request` · `_on_pod_completed` · `_on_confirm_faded` · `resume_true_confirmed`, `game_room.gd` `_continue_game`, `save_data.gd` capture/restore |
| 관리인 공통 말풍선 (STEP-02, 기존 메시지 미연결) | `KeeperBubble.say` `follow` `set_suppressed` `clear` `occupied_rect` | `assets/art/ui/tutorial/dialogue_panel.png`, `dialogue_tail.png` | `scripts/ui/keeper_bubble.gd` |
| 엔딩 컷 이미지 누락 임시 연출 | `ending.gd` `_show_cut` (`_fallback`, `_dots`, `_pulse_dots`) | `data/endings/playback.json` | `scripts/ending/ending.gd` |
| 엔딩 도감 키보드 다시 보기 | `codex_panel.gd` `_keyboard_replay`, `_replay_ready`, `open_at` | 없음 | `scripts/ui/codex_panel.gd` |


## 5-4-R1b 추가 (진엔딩 복구 · 자격 고정)

| 기능 | 파일 · 함수 |
|---|---|
| 선반 배치 보존 | `autoload/save_service.gd` `_current_shelves` |
| 정산 정리 run_id 확인 | `autoload/save_service.gd` `_finish_settlement` · `_run_file_matches` |
| 자격 고정 · 저장 키 | `autoload/economy_manager.gd` `reset_run`, `scripts/save/save_data.gd` `true_eligible` |
| 재시작 후 가방 · 전달 소속 (5-4-R5 QA-01) | `scripts/save/save_data.gd` `_saved_state` (carried · delivered), `_restored_state`, `restore` (가방 CARRIED 지정, DELIVERED → `DungeonManager.delivery.items`) |
| 자격 라우팅 | `scripts/ending/true_ending.gd` `route_pinned`, `pin_at_run_start` |
| 후반부 대기 · 재개 | `scripts/ending/true_ending.gd` `begin_post_save`, `resume_kind`; `scripts/ui_dungeon/dungeon_ui.gd` `resume_true_post`; `scripts/storage/game_room.gd` `_continue_game`; `scripts/ending/ending.gd` `_leave` (true_clear) |
| 실제 scene 체인 검증 | `tests/scene/chain_probe.gd` (실행기) · `tests/scene/chain_probe_body.gd` (본문), verify_all `scene_chain` |
| 5-4-R3 후보별 판별 · 대기 저널 보호 | `autoload/save_service.gd` `_finish_settlement`, `_peek_path`, `settle_run` |
| 5-4-R3 잠금 · 정수 검사 | `autoload/economy_manager.gd` `true_locked`; `scripts/ending/true_ending.gd` `integral`, `plan_valid` |

## MAP-LAYOUT-01 STEP 03·04 (0.21.0)
| 기능 | 파일 · 함수 |
|---|---|
| 월드 축소 · 화면 확대 기반 (배율 단일 설정 `ZOOM`, 기본 1.0, 논리 ↔ 화면 변환) | `scripts/storage/world_view.gd` (`WorldView`: `logical_size`, `to_screen`, `to_world`, `scale_vec`), `tests/unit/test_world_view.gd` |
| 150% · 125% 좌표 산정 보고서 | `docs/reports/MAP-LAYOUT-01_STEP03-04_보고서.md` |

## D안 시험 화면 (STEP 04-R01 · STEP 05)
| 기능 | 파일 · 함수 |
|---|---|
| 좌표 공급 (100% · D안 전환, `--dlayout` 옵션) | `scripts/storage/world_view.gd` (`room`, `shelf_positions`, `delivery_zone`, `player_start`, `intake_areas`, `zoom`) |
| 시험 카메라 (zoom 1.5) | `scripts/storage/storage_room.gd` `_setup_trial_camera` |
| 캡처 도구 | `tools/capture_dlayout.gd` |
| 보고서 · 캡처 | `docs/reports/MAP-LAYOUT-01_STEP04-R01_STEP05_보고서.md`, `screenshots/map-layout-01/` |

## 아공간 야간 밝기 (CAMP-ATMOSPHERE-01 STEP01, 0.39.0)
| 항목 | 위치 |
|---|---|
| 진행률 → 밝기 곡선 · 최대 어두움 (기본 45%, `--night-dark=` 실행 인자) · 테두리 보정 `lift` | `scripts/storage/night_dim.gd` (`NightDim`) |
| 월드 컨테이너 `world` (바닥 · 벽 · 선반 · 아이템 · 관리인) 과 밝기 적용 `set_night_progress` | `scripts/storage/storage_room.gd` |
| 휴식 진행률 계산 (수면 상태일 때만, 그 밖에는 0) `_night_progress` | `scripts/ui_dungeon/dungeon_ui.gd` `_sync_stage` |
| 바닥 셰이더 (들어온 색 곱) | `shaders/storage_floor.gdshader` |
| 찾기 · 긴급 요청 외곽선 보정 | `item_view.gd` `_draw`, `storage_facility.gd` `_draw_find_outlines` (그룹 `night_outline`) |
| 검수 캡처 | `tools/capture_night.gd` |

## 아공간 야간 조명 (CAMP-ATMOSPHERE-01 STEP02, 0.40.0 → STEP03 0.40.1 에서 마스크 방식으로 교체)
| 항목 | 위치 |
|---|---|
| 조명 범위 R1/R2/R3 (화면 px 1280x720 기준) · 임시 기본 R2 · `--light-range=` · 조명 세기 | `scripts/storage/night_dim.gd` (`LIGHT_RANGES`, `DEFAULT_LIGHT`, `PLAYER_STRENGTH`, `SHELF_STRENGTH`) |
| 그라데이션 텍스처 · 덧셈 블렌드 스프라이트 · 원형 · 사각형(선반) 배치 | `scripts/storage/night_lights.gd` (`NightLights`) |
| 조명 층 `light_layer` (월드 위, 밝기 곱셈 밖), 관리인 조명 추종 `_follow_lights`, 선반 조명 `_add_shelf_light`, 세기 = 어두움 세기 | `scripts/storage/storage_room.gd` |
| 기존 휴식 어둡게 깔기 (50%) 는 투명 처리 (야간 밝기와 중복 제거) | `scripts/ui_dungeon/dungeon_ui.gd` `_build_sleep` |
| 검수 캡처 (조명 비교 배치, 강제 휴식 종료 `--rest-end`) | `tools/capture_night.gd` |

### STEP03 (0.40.1) 현재 구조
| 항목 | 위치 |
|---|---|
| 야간 덮개 (화면 아래를 읽어 차가운 회청으로, 조명 마스크 밖만. 마스크 SubViewport · 조명 스프라이트) | `scripts/storage/night_overlay.gd` (`NightOverlay`) |
| 밝기 계산 (진행률 곡선 · 최대 어두움 65% · 색비 · 관리인 반경 90/130/180) | `scripts/storage/night_dim.gd` (`NightDim`) |
| 원형 · 사각형 마스크 스프라이트 | `scripts/storage/night_lights.gd` (`NightLights`) |
| 찾기 · 긴급 요청 외곽선 밝기 유지 (0.42.1: 그리기는 기존 `item_view.gd` `_draw` · `storage_facility.gd` `_draw_find_outlines`, 마스크에만 같은 테두리) | `scripts/storage/outline_layer.gd` (`OutlineLayer`), 선반 `find_outline_rects` |
| 전달 영역 (포탈) 밝기 유지 (0.42.1: 층은 바닥 그대로, 마스크에 그림 모양을 뚫음) | `night_overlay.gd` `add_cutout` · `set_cutout`, `dungeon_ui.gd` `_set_zone_floor` |
| 이어하기 뒤 선반 조명 다시 놓기 (0.42.1) | `storage_room.gd` `_rebuild_shelf_lights` (`restore_layout`) |
| z 순서: 월드 0~1 (전달 영역 바닥 0), 덮개 10 (`NIGHT_Z`), SP 연출 22, 말풍선 40. 밝기를 유지하려고 층을 올리지 않는다 (회귀 테스트 `test_night_lighting.gd`) | `storage_room.gd` 상단 상수 |

### STEP04-P01 (0.41.0) 관리인 조명 반경 성장
| 항목 | 위치 |
|---|---|
| 반경 6단계 (90 · 130 · 180 · 230 · 280 · 330 px, 레벨 0~5) · 스킬 id `magic_light` · 레벨 읽기 | `scripts/storage/night_dim.gd` (`LIGHT_RADII`, `MAX_LIGHT_LEVEL`, `LIGHT_SKILL_ID`, `radius_for_level`, `player_radius_px`, `skill_level`) |
| 반경 변화 반영 (바뀔 때만 크기 · 마스크 갱신) | `scripts/storage/storage_room.gd` `_follow_lights` |
| 비교 인자 `--light-radius=`, 레벨 확인 `--magic-level=` | `tools/capture_night.gd` |

### STEP04-P04 (0.42.0) 마력 조명 영구 스킬
| 항목 | 위치 |
|---|---|
| 스킬 데이터 (id `magic_light`, sp_gain 선행, (-1,1), 4·8·16·32·64 SP, 130~330px) | `data/skills/skills.json` |
| 트리 좌표 (108, 330) · 아이콘 번호 20 | `scripts/ui/skill_panel.gd` `POS`, `ICON_NUMBERS` |
| 아이콘 원본 | `assets/art/icons/skill/node20.png` (+ `.import`) |
| 반경 연결 (레벨 → 반경) | `scripts/storage/night_dim.gd` `LIGHT_SKILL_ID`, `radius_for_level` |
| 검수 캡처 | `tools/capture_skill.gd` (스킬 화면), `tools/capture_night.gd --magic-level=N` (실제 구매) |
