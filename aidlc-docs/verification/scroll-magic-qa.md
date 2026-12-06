# 주문서 즉시 사용 마법 QA 보고서

**작성일**: 2026-12-06
**대상**: `aidlc-docs/construction/scroll-magic/` (requirements SCR-01 ~ SCR-17, design, plan 구현 결과)
**검증자**: QA 서브에이전트 (코드 수정 없음, 보고서 외 파일 변경 없음, 커밋 없음)

---

## 1. 요약

| 구분 | 결과 |
|---|---|
| 기존 자동 테스트 (`tests/run_tests.gd`) | 220 개 테스트 메서드, **실패 0**, 종료 코드 0 |
| 추가 실동작 검증 (임시 스크립트, 실제 StorageRoom 사용) | 25 개 중 **통과 22 / 실패 3** |
| 실패한 3개 | 발견 사항 M-2 (목록 용량 표시), M-1 (새 게임 시 효과 잔존), L-1 (방이 사라진 뒤 frozen 잔존) |
| 발견 사항 | 높음 0, 중간 3, 낮음 6 |
| 크래시 가능성 | 확인되지 않음 (검증 범위 내) |
| 미구현 | SCR-15 (HUD 아이콘 · 남은 초), SCR-16 (나쁜 효과 경고음), SCR-17 (튜토리얼 주문서 보장) |

핵심 결론: 확정 규칙 (1% 입고, 줍는 즉시 100% 발동, 창고 · 가방 미점유, 정리의 바닥 한정 · 칸 모자람 처리, 질풍 2배, 시간 정지, 던전 · 마을 · 런 종료 해제) 은 실동작에서 맞다. 다만 **가방 칸 보너스 표시 갱신**, **새 게임 · 메뉴 복귀 시 효과 잔존**, **가벼운 짐의 기획 문서 불일치** 세 가지를 정리해야 한다.

---

## 2. 검증 항목

| # | 항목 | 결과 | 근거 |
|---|---|---|---|
| 1 | 효과 가중치 합 100, 좋음 90 / 나쁨 10 | 통과 | `scripts/magic/scroll_effects.gd` EFFECTS 표, `test_weights_sum_to_100_with_90_good_10_bad` |
| 2 | 가중치 추첨 분포 (10만 회) | 통과 | `test_roll_distribution_matches_weights` (나쁨 약 10%, 질풍 약 25%) |
| 3 | 입고 한 개당 1% 주문서 | 통과 (단위) | `test_scroll_appears_about_one_percent_per_intake` (20만 회). 적용 위치 `dungeon_ui.gd:_on_intake` 의 `i >= kinds.size()` 분기로 요청 아이템 자리 제외 확인 (코드) |
| 4 | 주문서를 줍는 즉시 100% 발동 | 통과 | 스크립트 B1 (`storage_room.gd:_pick_nearest` 주문서 분기가 일반 줍기보다 먼저 실행) |
| 5 | 가방이 가득 차도 주문서 발동 | 통과 | 스크립트 B0 (가방 2/2) 후 B1 발동 |
| 6 | 주문서는 창고 · 가방 · 칸 · 무게를 차지하지 않음 | 통과 | 스크립트 B4 (가방 개수 2 유지), A2, `consume_scroll` 은 `carried_ids` 를 건드리지 않음 |
| 7 | 줍기 시 상태 SOLD, 그림 제거 | 통과 | 스크립트 A1, B2, B3 (`ItemView.sync` 가 SOLD 를 숨김) |
| 8 | 정리: 바닥 아이템만 선반에 넣음, 가방 제외 | 통과 | 스크립트 C1, C2 (바닥 2개 → 선반, 가방 아이템 CARRIED 유지). `floor_to_shelves` 는 `State.INCOMING` 만 대상 |
| 9 | 정리: 칸이 모자라면 바닥에 남김 | 통과 | 스크립트 D1 (선반 칸 여유 1개 → 1개 선반, 1개 바닥 잔류). 처음 실행은 테스트 설정 오류 (실패 자리 임시 객체가 바닥에 남음) 였고 수정 후 통과 |
| 10 | 정돈: 칸 안에서 무게 순 정렬 | 통과 (단위) | `test_sort_by_weight_within_slot`. 창고 적용 코드 `_use_scroll` 의 `shelf_sort` 분기 확인 (코드). 실동작 미검증 |
| 11 | 지혜: SP +3 | 통과 (코드) | `_use_scroll` `sp_gain` 분기 → `EconomyManager.add_run_sp(3)`. 실동작 미검증 |
| 12 | 질풍: 이동 속도 2배 | 통과 | 스크립트 E1 (`current_speed` 180 → 360), E2 (효과 해제 후 원복). `player_controller.gd:120` |
| 13 | 날쌘 손 · 무거운 손: 줍기 범위 배율 | 통과 (코드) | `storage_service.gd:9` 에서 `MagicService.pickup_mul()` 곱셈 확인. 실동작 미검증 |
| 14 | 가벼운 짐: 가방 용량 반영 (`has_room` 판정) | 통과 | 스크립트 F1 (capacity 2 → 5). `ItemManager.capacity()` 가 `bag_bonus()` 를 더하고 `has_room()` 이 이를 사용 |
| 15 | 가벼운 짐: 기획 (무게 반으로) 과 일치 | **불일치** | 구현은 "가방 칸 +3" 으로 바뀜 (plan.md 에만 기록). requirements SCR-05, design 4.1 은 여전히 "무게 반" (M-3) |
| 16 | 목록 패널의 용량 표시 갱신 | **실패** | 스크립트 F2: 표시 `아이템 목록 (0 / 2)`, 실제 용량 5 (M-2) |
| 17 | 지속 효과 갱신 (재발동 시 남은 시간 더하기, 상한 60초) | 통과 | `test_same_effect_refresh_is_capped_at_60` |
| 18 | 같은 그룹은 마지막 효과만 적용 (곱하지 않음) | 통과 | `test_last_speed_effect_wins` |
| 19 | 선반 패널 열림 중 시간 정지 | 통과 | 스크립트 G1 (열림 중 29.985 → 29.985), G2 (닫힘 후 감소). `storage_room.gd:308` 에서 `MagicService.frozen = shelf_panel.visible` |
| 20 | 던전 종료 · 마을 방문 · 런 종료 시 해제 | 통과 | 스크립트 H (세 신호 모두 speed 배율 원복). `magic_service.gd:_ready` 연결 |
| 21 | 새 게임 (`ItemManager.reset_run`) 시 효과 해제 | **실패** | 스크립트 I: reset 후 배율 2.0 잔존 (M-1) |
| 22 | 메인 메뉴 복귀 (일시정지 메뉴) 시 효과 해제 | **실패 (코드 검토)** | `pause_menu.gd:go_to_menu` 에 `MagicService.clear()` 없음 (M-1) |
| 23 | 지속 효과 세이브 제외 | 통과 (코드) | 세이브 · 코덱 코드에서 `MagicService` · `ScrollEffects` 참조 없음 (grep) |
| 24 | 패널 · 방이 사라진 뒤 `frozen` 해제 | **실패** | 스크립트 J: 방 해제 후 `frozen=true` 잔존 (L-1). 영향은 작음 |
| 25 | 튜토리얼 주문서 대체 (빵) | 통과 (코드) | `tutorial_storage.gd` `TUTORIAL_IDS` 와 `_store_new("bread")`. 튜토리얼 흐름에는 입고 추첨이 없음 (`start_run` 이후만 입고) |
| 26 | 튜토리얼 주문서 보장 (SCR-17) | 미구현 | plan.md 에 기록됨 |
| 27 | 입고 추첨이 다른 아이템 비율을 바꾸지 않음 | 확인 필요 | 구현은 주문서를 먼저 뽑고 나머지는 기존 `pool.pick_random()` 을 그대로 씀. 주문서 자리는 원래 풀 비율을 약 1% 씩 밀어냄 (requirements 5절 가정과 같음). 별도 테스트 없음 |
| 28 | 기존 입고 · 줍기 · 창고 회귀 | 통과 | 기존 테스트 220 개 전부 통과 |

스크립트 로그 요약: `pass=22 fail=3` (실패 3개는 25개 중 F2, I, J 이며 발견 사항 M-2, M-1, L-1 에 대응).

---

## 3. 발견 사항

### 3.1 중간

**M-1. 지속 효과가 새 게임 · 메인 메뉴 복귀 후에도 남는다**
- 증상: 질풍 (또는 어떤 지속 효과) 이 활성인 상태에서 `ItemManager.reset_run()` 을 호출해도 `MagicService` 는 비워지지 않는다 (스크립트 I: 배율 2.0 유지).
- 경로: `scripts/ui/main_menu.gd:152-153` (새 게임), `scripts/ui/debug_menu.gd:64-77`, `scripts/ui/pause_menu.gd:183-193` (`go_to_menu`, 판 진행 중 메뉴 복귀). 세 경로 모두 `MagicService.clear()` 를 부르지 않는다. `magic_service.gd:_ready` 의 `clear` 연결은 던전 완료 · 마을 방문 · 런 종료 세 신호뿐이다.
- 영향: 저장하지 않은 효과가 메뉴 복귀 후 이어하기 · 새 게임으로 넘어간다. 규칙 SCR-11 (던전 · 마을 시 끊김) 과 SCR-13 (세이브하지 않음) 의 취지에 어긋난다. 메뉴 대기 중에도 타이머가 흐른다 (`MagicService` 는 PAUSABLE 이지만 메인 메뉴는 일시정지가 아님).
- 권장: `ItemManager.reset_run()` 또는 `main_menu.gd` · `debug_menu.gd` · `pause_menu.gd:go_to_menu` 에 `MagicService.clear()` 를 추가. 메뉴 복귀는 `frozen` 도 같이 해제.

**M-2. 가벼운 짐 발동 후 목록 패널의 용량 표시가 바로 갱신되지 않는다**
- 증상: 가벼운 짐 발동 뒤 실제 용량은 5 인데 목록 제목은 `(0 / 2)` 로 남는다 (스크립트 F2).
- 원인: `storage_room.gd:_use_scroll` 의 순서. `ItemManager.consume_scroll(item)` 이 `item_state_changed` 를 내고 `_on_state_changed` → `_refresh()` 가 `capacity()` 를 계산한 뒤, 그다음 줄의 `MagicService.cast()` 가 가방 보너스를 적용한다. 보너스가 바뀌면서 `capacity_changed` 도 발행되지 않는다.
- 영향: 용량 계산 (`has_room`) 은 맞지만 화면 표시가 다음 갱신 때까지 틀린다. 다음 줍기나 넣기 때 맞춰진다.
- 권장: `_use_scroll` 의 `cast` 뒤에 `_refresh()` 를 호출하거나, `MagicService.triggered` 에 `_refresh` 를 연결. 가방 보너스가 바뀌면 `capacity_changed` 를 발행하는 것도 방법.

**M-3. 가벼운 짐의 효과가 기획 문서와 다르다 (문서 불일치)**
- requirements SCR-05 와 design 4.1 은 "가방 무게를 반으로 계산" 이다. 구현 (`scroll_effects.gd`, `"bag": 3`) 은 "가방 칸 +3 (30초)" 이다. 이유는 가방이 무게가 아니라 개수로 제한되기 때문 (plan.md 구현 결과에 기록).
- 문제: requirements.md 와 design.md 는 그대로다. 기획 문서가 실제와 다르다. 이 변경은 사용자의 확정 사항을 바꾼 것이므로 승인이 필요하다.
- 권장: 사용자에게 변경 승인을 받고 requirements SCR-05, design 4.1 과 기획서 주문서 항목을 갱신.

### 3.2 낮음

**L-1. `MagicService.frozen` 이 방이 사라진 뒤에도 true 로 남는다**
- 설정 위치는 `storage_room.gd:_process` 한 곳뿐이다 (스크립트 J). 방이 `queue_free` 되면 다음 방이 `_process` 를 돌 때까지 값이 남는다.
- 영향은 작다. 다음 방의 `_process` 가 매 프레임 덮어쓴다. 다만 방이 없는 동안 타이머가 멈춰 있다.
- 권장: 방의 `_exit_tree` 에서 `MagicService.frozen = false`.

**L-2. 입고 1% 주문서가 `ensure_potion` 에서 덮어써질 수 있다**
- `dungeon_rules.gd:ensure_potion` 은 물약이 없으면 `ids[0]` 을 물약으로 바꾼다. 요청 아이템이 없는 입고에서 첫 칸이 주문서로 뽑히면 사라진다.
- 영향: 실효 출현율이 1% 보다 아주 조금 낮아진다. 의도된 동작인지 확인이 필요하다.
- 권장: 주문서를 건너뛰고 다음 칸을 바꾸거나, 주석으로 의도를 남기기.

**L-3. 정리 효과가 "보관" 통계를 올리고 `item_stored` 신호를 내지 않는다**
- `place_into_facility` 가 `EconomyManager.stat_add("stored")` 를 호출하므로, 정리로 넣은 아이템이 보관 횟수에 더해진다. `ItemManager.floor_to_shelves` 는 `item_stored` 를 내지 않는다 (현재 구독자는 없음).
- 영향: 통계 의미가 흐려질 수 있다. 실해는 없다.
- 권장: 정리 경로에서 통계 구분을 두거나, 의도라면 주석으로 남기기.

**L-4. 가방 보너스가 가방 최대 (15) 를 넘긴다**
- `ItemManager.capacity()` 는 `CarryRules.capacity(bag_size)` (최대 15 로 clamp) 에 보너스 3 을 더한다. 가득 찬 가방 (15) 이면 18 까지 든다.
- 기획 확인 필요. 의도가 아니라면 clamp 를 보너스 뒤로 옮긴다.

**L-5. 지속 효과 발동 메시지가 명목 시간만 보여준다**
- `storage_room.gd:_use_scroll` 은 `e["seconds"]` (30 등) 을 표시한다. SCR-14 는 "지속 효과는 남은 시간 포함" 이다. 이미 활성인 효과가 갱신되면 실제 남은 시간 (최대 60) 과 다르다.
- 권장: `MagicService` 가 남은 시간을 돌려주도록 하고 그 값을 표시.

**L-6. 줍기 중 입고 연출 (낙하) 에 대한 확인 필요**
- `_pick_nearest` 는 INCOMING 이고 거리 안이면 줍는다. 입고 연출 중 (`dungeon_ui.gd:_intake_open`) 줍기를 막는 코드가 없다. 일반 아이템과 같은 동작이라 주문서만의 문제는 아니지만, design 2절의 "입고 연출 중에는 발동하지 않는다" 와 다르게 보일 수 있다. 실제 낙하 중 위치가 판정에 쓰이는지 확인이 필요하다.

---

## 4. 테스트 공백

기존 `tests/unit/test_scroll_effects.gd` 9개는 순수 로직 (표, 추첨, 갱신 상한, 속도 우선, 정돈 순서, floor_to_shelves 기본 이동) 만 본다. 다음은 자동 테스트가 없다.

| 공백 | 필요한 테스트 |
|---|---|
| 창고 줍기 분기 (`_pick_nearest` 주문서 우선, 가방이 가득 찬 상태에서 발동) | StorageRoom 인스턴스로 주문서 줍기, SOLD · 그림 제거 확인 |
| `_use_scroll` 의 각 분기 (정리 · 지혜 · 정돈) | 효과 시드 고정 후 분기별 결과 확인 |
| `floor_to_shelves` 칸 모자람 · 부분 적재 | 자리가 일부만 남은 선반에서 바닥 잔류 확인 |
| 가벼운 짐의 목록 표시 | M-2 재현 테스트 (수정 후 통과 기준) |
| 날쌘 손 · 무거운 손 (줍기 범위 배율) | `StorageService.pickup_range()` 가 배율 반영 |
| 메뉴 복귀 · 새 게임 시 효과 해제 | M-1 재현 테스트 |
| 방이 사라진 뒤 `frozen` | L-1 재현 테스트 |
| 입고 경로의 1% (`dungeon_ui._on_intake`) | `_on_intake` 호출 시 주문서 비율과 요청 자리 제외 |
| 튜토리얼 빵 대체 | 튜토리얼 창고에 주문서가 없는지 |
| `test_floor_clear_is_rare` | 가중치 값만 확인 (실효 없음) |

---

## 5. 미구현

| ID | 내용 | 상태 |
|---|---|---|
| SCR-15 | HUD 지속 효과 아이콘 · 남은 초 · 좋음 (금색) / 나쁨 (붉은색) 구분 | 미구현 (발동 문구만 표시). `MagicService.active_list()` 는 준비됨 |
| SCR-16 | 나쁜 효과 발동 시 경고음 | 미구현 |
| SCR-17 | 튜토리얼에서 주문서 한 번 보장 | 미구현 (튜토리얼은 빵으로 대체해 주문서를 뺌) |

---

## 6. 권장 조치

1. (M-1) `ItemManager.reset_run()` 과 메뉴 복귀 (`pause_menu.gd:go_to_menu`) 에 `MagicService.clear()` 추가. 재현 테스트 I 를 회귀 테스트로 만든다.
2. (M-2) `storage_room.gd:_use_scroll` 에서 `cast` 뒤 `_refresh()` 호출 (또는 `triggered` 연결). 재현 테스트 F2 를 회귀 테스트로 만든다.
3. (M-3) 가벼운 짐 변경을 사용자에게 확인한 뒤 requirements SCR-05, design 4.1, 기획서 주문서 항목을 갱신. 확인 전에는 구현 (칸 +3) 을 유지.
4. (L-1 ~ L-6) 낮음 항목은 다음 작업 때 처리하거나 의도를 주석으로 남긴다.
5. SCR-15, SCR-16 구현 (HUD · 경고음), SCR-17 튜토리얼 보장 방안 결정 (튜토리얼에서 주문서를 한 번 보여줄지, 빵 대체를 유지할지).
6. 테스트 공백 (4절) 중 창고 줍기 분기와 메뉴 복귀 · 새 게임 해제는 자동 테스트로 추가.

---

## 7. 참고

- 임시 검증 스크립트: `/tmp/claude-0/-home-user-TheBetweenkeeper/08ad485e-6304-50fc-b708-5c039b94e22f/scratchpad/qa_scroll_check.gd` (프로젝트에는 남기지 않음)
- 기존 테스트 로그: `/tmp/claude-0/-home-user-TheBetweenkeeper/08ad485e-6304-50fc-b708-5c039b94e22f/scratchpad/test_run1.log` (`PBT seed=20261124 tests=220 failed=0`, EXIT 0). 로그의 "Parse JSON failed" 두 줄은 손상 세이브 테스트 (`test_continue_flow.gd`) 가 의도적으로 만든 오류 메시지이며 실패가 아니다.
- 이 보고서 작성 과정에서 `audit.md` 는 수정하지 않았다 (CLAUDE.md 의 감사 기록은 메인 작업에서 추가).
