# BALANCE-POLICY-01-AUDIT-STEP04 결과보고서

## 1. 기준
| 항목 | 값 |
|---|---|
| R01 코드 SHA | `13ed440` (보고서 `fd4c0875`) |
| 착수 origin/master | `1bd9820a` (커버리지 작업 병합 포함). 작업 브랜치에 병합: `1cd892d9` (충돌 없음) |
| STEP04 코드 SHA | `5839083d` (0.44.3) |
| 작업 브랜치 | `claude/optimistic-allen-ttj3qz` |
| master 병합 | 하지 않음 (대표 승인 대기) |

## 2. 최소 보완 결과
| ID | 결과 | 처리 |
|---|---|---|
| P01 낙하 실패 안전성 | 보완 | 낙하 실패 시 대기 플래그 유지, 성공 시에만 해제. 재시도 상한 10회 후 경고 후 중단 |
| P02 C04 × M06 | **실제 오류 확인 후 수정** | 후보 선정과 실제 줍기의 배율 맥락 불일치 해소 |
| P03 게임·시뮬레이터 대조 | 정적 대조 완료, 런타임 대조는 NOT RUN | 4개 항목 식 정렬 확인 (아래 5절) |

## 3. 자동 낙하 실패 안전성 · 바닥 한도 (P01)
### 확인한 결함 가능성
- 이전 구현은 낙하 실패 시 반복을 멈추고 대기 플래그를 `false`로 만들었다. 실패 후 초과분이 남아도 다시 처리되지 않을 수 있었다.
- 실패 원인 분석: `drop_bag_overflow`는 `carried_ids.back()`만 낙하시키고, `drop_carried_at`은 그 id가 가방 목록에 있을 때만 실패한다. 즉 **현재 API로는 실패 조건을 만들 수 없다** (목록의 마지막 원소는 항상 가방에 있다).

### 수정
- `drop_bag_overflow`: 실패가 있으면 `bag_trim_pending = true`를 유지한다. 성공이면 해제한다.
- 재시도는 `storage_room._process`에서 프레임마다 시도한다. 성공 낙하마다 목록이 줄어 반복은 유한하다.
- `BAG_TRIM_RETRY_MAX = 10`: 연속 실패가 10회면 경고 후 대기를 끈다 (아이템은 가방에 남는다).
- 낙하 개수 상한(한 번에 최대 3개)은 유지.

### 검증
| 테스트 | 결과 |
|---|---|
| `test_step04_bag_trim_is_idempotent_and_leaves_no_pending_state_after_success` (17 → 2개 낙하, 대기 해제, 재호출 0) | PASS |
| `test_r01_bag_overflow_drops_only_excess_last_acquired_max_three` (R01 7개 조합) | PASS |
| `test_r01_real_bag_light_expiry_drops_through_the_room_and_refresh_delays_it` (자연 만료 경로) | PASS |
| `test_r01_load_with_active_bag_scroll_keeps_items_and_trims_once_position_is_known` (저장 복원 경로) | PASS |

- **실패 조건 재현 테스트: 추가하지 않음 (재현 불가)**. 실패를 주입하려면 테스트 전용 시험 훅을 제품 코드에 넣어야 한다. 최소 보완 원칙에 따라 훅을 넣지 않았다. 실패 경로는 코드 검토로만 확인했다.

### 바닥 한도 · 게임오버 연결
- `DungeonManager._process`의 틱에서 `floor_count() > floor_limit()`을 검사한다. `floor_count`는 INCOMING 아이템 수이므로, 낙하된 초과분은 기존 판정에 그대로 포함된다 (R06 유예 → 게임오버 흐름 유지).
- 바닥 한도 정책과 게임오버 정책은 변경하지 않았다.
- **미검증**: 실제 게임오버 화면 전환까지의 실기 흐름 (5절 참조).

## 4. C04 × M06 실제 조합 (P02)
### 발견한 실제 오류
- `_v22_m06_extra`는 후보를 고를 때 `action_source == "direct"`이면 C04 배율을 적용했다.
- 그런데 실제 줍기 단계는 `_v22_aux_begin()`이 `action_source`를 `"augment"`로 바꾼 뒤 실행된다. `StorageService.can_pick_up`은 `"direct"`가 아니면 C04를 무시한다.
- 결과: C04로 48px까지 선정된 같은 종류 아이템이 실제 줍기에서 24px 기준으로 거절되었다. 선정과 실행이 어긋났다.

### 수정 (해당 경로만)
- `_v22_m06_extra`: 호출 맥락을 `trigger_direct`로 한 번 정하고, 후보별 배율 `kind_mul`을 선정과 줍기에 같이 쓴다.
- `StorageService.can_pick_up / pick_up`, `ItemManager.try_pick_up`: 선택적 배율 인자 추가. 0 이하면 기존 동작.

### 검증
| 시나리오 | 기대 | 결과 |
|---|---|---|
| 보자기에 같은 종류, 직접 줍기 맥락, 같은 종류 후보 30px | 줍힘 (C04 48px) | PASS |
| 같은 맥락, 다른 종류 후보 30px | 안 줍힘 (24px) | PASS |
| 자동 줍기 맥락, 같은 종류 후보 30px | 안 줍힘 (C04 미적용) | PASS |
| 현재 줍기 범위 합연산 (R01 기존 테스트) | 유지 | PASS |
| 최근 3초 경로, 최대 5개, 보자기 용량 제한 | 기존 로직 유지 | 기존 테스트 PASS |

- 자동 줍기에서 M06이 발동하는 경우는 기존 조건(C04 미적용)을 그대로 둔다.

## 5. 게임·시뮬레이터 계산 비교 (P03)
방법: 두 쪽의 식을 코드로 대조하고, 게임 쪽은 런타임 테스트로 값을 확인했다. 시뮬레이터 런타임 직접 호출은 하지 않았다 (`sim_augments`는 시뮬레이터 상태 객체가 있어야 호출되는 인스턴스 메서드라 최소 범위 원칙상 프로브를 만들지 않았다).

| 대상 | 게임 식 (실제 소비) | 시뮬레이터 식 | 판정 |
|---|---|---|---|
| 이동속도 | `player_controller.compose_speed`: `base × (1 + 증강 + 스킬 + V2.2 + (주문서배율 − 1))` | `balance_sim._speed_div`: 같은 식 | 일치. 게임은 런타임 PASS (`test_r04`: 279 / 459 / 189 px/s, 상한 없음) |
| 선반 보관 거리 | `_shelf_mul(store)` = C03 + (O01−1) + (O04−1) | `sim_augments.store_mul` = 같은 합산 | 일치. 게임은 런타임 PASS (`test_r02`: 120 / 144 / 168 px) |
| 선반 꺼내기 거리 | `_take_ok` = O05 + (R03−1) | `sim_augments.take_mul` = 같은 합산 | 일치. 게임은 런타임 PASS (144 px) |
| M06 검색 반경 | `pickup_range(kind_mul)`, 같은 맥락 배율 | `_path_extra`: `pickup_range(v22_item_pick_mul(it))` | 일치 (P02 수정 후). 시뮬레이터는 맥락 구분 없이 C04를 적용하므로 **모델링 근사** (직접/자동 맥락을 시뮬레이터가 구분하지 않음) |
| A04 감소량 | 최초 쿨타임 × 0.2 | `sim_augments.after_cast`: `cooldown(prev)[1] × 0.2` | 일치. 게임은 런타임 PASS (`test_r03`) |
| 줍기 근사 `r0` (걸음 시간 항) | `pickup_range`에서 M03 항 제외 | `_walk_to`의 `r0`: 같은 항을 제외 | 일치 (의도된 근사: 걸음 시간 항만 뺀 기준선) |

### 의도된 근사와 계산 오류의 구분
- 계산 오류 (수정 완료): 시뮬레이터 보관·꺼내기 `maxf` 잔존, M06 반경 24px 고정, `r0`의 A03·항 누락 (R01에서 수정).
- 의도된 근사 (유지): 시간 모델, 요청 확률, 조작 실수, 시뮬레이터의 맥락 미구분 (M06 C04).
- 대규모 리팩터링 (금지): 공용 계산 함수 통합 — 6절 R01-F05로 이관.

## 6. AUD-001 ~ 013 최종 상태
| ID | 최종 상태 | 근거 |
|---|---|---|
| AUD-001 이동속도 곱 | 해소 | STEP03 + `test_r04` |
| AUD-002 쿨타임 순서 | 해소 (같은 대상·시점) | `test_r03` |
| AUD-003 보관 max | 해소 | `test_r02` |
| AUD-004 꺼내기 max | 해소 | `test_r02` |
| AUD-005 40% 상한 | 해소 | `test_r03` |
| AUD-006 60%p 상한 | 해소 | `test_r04`, `test_item_category_r01` (0.8) |
| AUD-007 18 초과 · 낙하 | 해소 (GUI 위치 제외) | `test_r01`, STEP04 P01 |
| AUD-008 그룹 배타 | 정책 확정 | `test_r04` |
| AUD-009 M06 반경 | 해소 | `test_r05` |
| AUD-010 계산식 중복 | 해소 (범위 내) | 5절. 공용 함수 통합은 R01-F05 |
| AUD-011 선반 판정 분산 | 해소 (범위 내) | 모든 판정이 합산 규칙으로 수렴 |
| AUD-012 테스트 공백 | **해소** (C04 후보별 판정 포함) | `test_step04_m06_applies_c04...` |
| AUD-013 문서 불일치 | 해소 | R01 P05 정정 |

## 7. 테스트 명령 · 결과
| 명령 (`TEST_ONLY=`) | 건수 | 결과 |
|---|---|---|
| `gameplay_step05` | 26 | PASS (신규 C04·낙하 멱등 2건 포함) |
| `augment_v22` | 86 | PASS |
| `move_bonus` | 5 | PASS |
| `scroll_effects` | 15 | PASS |
| `economy` | 9 | PASS |
| `skill_balance_final` | 7 | PASS |
| `save` | 11 | PASS |
| `item_` | 29 | PASS (기대값 2건 갱신: 3.5x, 0.8) |
| `find_outline` | 11 | PASS |
| `inventory_window` | 33 | PASS |
| `active_skills` | 22 | PASS |
| `mutation_gaps` | 7 | PASS |
| `tutorial_first_item` | 2 | PASS |
| `tutorial_text` | 1 | PASS |

- 실패가 나온 테스트: `item_` 묶음 1건(`test_stacked_effects_neither_repeat_nor_drop`). 원인은 STEP03 승인 규칙(DEC-03 합산, DEC-05 상한 제거)에 따른 기대값 미갱신. 기대값만 갱신했고 검증 로직은 바꾸지 않았다.
- 시뮬레이터 재실행: 하지 않음 (5절 대조는 정적 + 게임 런타임 테스트로 수행. 전체 캠페인 재실행은 지시서상 불필요).
- 종료 코드 참고: 초보 5캠페인 결과는 R01 기준 클리어 5/5이며, 종료 코드 1은 셧다운 경고(R01-F04)이므로 **정상 종료 PASS로 표기하지 않는다**.

## 8. PC 실기 검수 이관 목록 (1920 전체화면 기준)
| 번호 | 항목 | 미검증 사유 |
|---|---|---|
| G-1 | 선반 합연산 거리와 금색 외곽선 일치 | GUI 환경 없음 |
| G-2 | 선반 창 열기 · 유지 · 자동 닫힘 | GUI 환경 없음 |
| G-3 | 보자기 주문서 만료 시 자동 낙하 위치 · 시각 동작 | GUI 환경 없음 |
| G-4 | 저장 복원 후 초과 아이템 낙하 위치 | GUI 환경 없음. 복원 위치는 플레이어 위치 기준 (로직만 검증) |
| G-5 | 고속 이동 시 조작 · 벽 통과 · 충돌 안정성 | GUI 환경 없음 |
| G-6 | 낙하 후 바닥 한도 초과 시 게임오버 화면 전환 | 로직(틱 판정)은 정적 확인만 |

GUI 미검증은 PASS로 처리하지 않았다.

## 9. 별도 결함 · 개선 후보
| ID | 내용 | 처리 |
|---|---|---|
| R01-F04 | 시뮬레이터 종료 시 ObjectDB · 리소스 누수 경고 (초보 실행 종료 코드 1) | 이번 범위 제외, 중앙 이관 |
| R01-F05 | 게임 · 시뮬레이터 공용 계산 함수 통합 (`_shelf_mul` ↔ `sim_augments.store_mul`, `compose_speed` ↔ `_speed_div`) | 이번 범위 제외, 중앙 이관 |
| STEP04-F01 | 낙하 실패 경로의 시험 훅 부재 (실패 재현 불가). 필요 시 별도 업무로 훅 추가 검토 | 이관 |
| STEP04-F02 | 시뮬레이터 M06의 맥락 미구분 (직접 · 자동) | 모델링 근사로 기록, 필요 시 중앙 판단 |

중앙 관리대장 업무 ID는 확정하지 않았습니다.

## 10. 최종 병합 권고
- 작업 브랜치 `5839083d`는 영향 범위 테스트 14종 전부 통과.
- 실기 검수 6건(8절)이 미검증. 이는 PASS로 보지 않는다.
- master 병합은 대표 승인 후에만 수행한다. 승인 시 절차:
  1. 최신 master (`1bd9820a` 이후 변경) 통합
  2. 최종 검증 대상 SHA 확인
  3. `tools/verify_all.sh` 공식 전체 검증
  4. `tools/ship.sh --master` 공식 병합
  5. 검증 후 코드 변경이 생기면 공식 게이트 규칙에 따라 재검증
- 강제 push, 공식 검증 우회 금지.
