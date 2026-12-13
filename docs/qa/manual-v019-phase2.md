# v0.19.0 독립 2차 QA 상세 보고서

기준 master `c93f24f433bbf4916a8fda955277a4a196457196`. 선행 개발 브랜치 `codex/manual-qa-automation-v019` HEAD `eb78b40`에서 `claude/manual-qa-phase2-v019`를 만들었다. 선행 QA 브랜치 `qa/manual-qa-automation-v019-review`(0c83670)는 검토 자료 (스크린샷, 검수 요약)만 추가한 커밋이며 이번 작업에 병합하지 않았다. 프로덕션 코드, 게임 버전, 밸런스, 저장 스키마, 아트는 변경하지 않았다.

Godot 4.7.2.stable.official. 임시 프로필 (`XDG_DATA_HOME` · `XDG_CONFIG_HOME`을 mktemp 디렉터리로 지정)에서만 실행했다.

## 1. 기준선 재확인

- 선행 기준 전체 회귀 380/0을 이 체크아웃에서 다시 실행했다 (`baseline`, 380 failed=0). 재현 확인.
- 증강 수동 QA 통합 테스트 8/0 확인.

## 2. 재고 판정 심층 검증 (1순위)

코드 확인 사항:

| 항목 | 코드 근거 | 판정 |
| --- | --- | --- |
| 재고 집계 상태 | `scripts/storage/item_instance.gd` 상태 `INCOMING, CARRIED, STORED, SOLD, DELIVERED, TEMP` | 재고 = STORED · INCOMING · CARRIED · DELIVERED (`dungeon_manager.gd:_quest_items`). SOLD · TEMP 제외 |
| 바닥 아이템 | `item_view.gd:32`: INCOMING·CARRIED만 화면에 보임 | 바닥 아이템 = INCOMING. 재고에 포함 (PLAN-06) |
| 전달 완료 아이템 | `delivery_space.gd:put`: DELIVERED, `take`: SOLD 후 목록에서 제거 | 소비 후 재고에서 빠짐. 중복 집계 없음 (인스턴스 1개당 상태 1개) |
| 임시 보관 | `dungeon_manager.gd:346`: TEMP, 복귀 실패 시 바닥 유지 | 재고 제외 (PLAN-05). 소실 없음 |
| 요청 대기 | `quest_controller.gd:spawn` 활성 중 queued, `activate_pending` | 다음 전투 시작 때 재판정 |
| 보스 고정 요청 | `_start`: `fixed_lines`면 재고 무관 생성 | PLAN-04 |
| 재고 부족 즉시 실패 | `dungeon_manager.gd:392` `status == short` | 활성 요청 없음 → 즉시 실패 (V019-QA-02 재확인) |

검증 테스트: `tests/unit/test_quest_stock_phase2.gd` (14개, 실행 14/0). 참고표 12행 전부를 테스트로 확인했다. 실기 플레이는 하지 않았다.

### 정정한 설명 (1차 TEST.md PLAN-02 표)

- 행 5: "후보 0개"라고 썼지만 물약 2개면 두 번째 물약이 후보가 된다. 물약 1개와 후보 0개인 상황으로 고쳤다.
- 행 9: 고정 보스 요청은 재고를 보지 않는다. "재고 부족은 버림"이 아니라 "고정 줄대로 생성, 부족하면 제한 시간 안에 실패"가 맞다.
- 행 11: 회복약 예약 (keep_potions)은 후보 수를 줄이지 않는다. 예약 물약은 뒤에서만 뽑힌다. "즉시 실패 가능"은 틀린 설명이었다.

## 3. 신규 자동 테스트

| 파일 | 테스트 | 결과 | 목적 |
| --- | --- | --- | --- |
| tests/unit/test_quest_stock_phase2.gd | test_stock_1 ~ test_stock_12 (12개) | 통과 | 재고 참고표 1~12행 |
| 동일 | test_stock_states_counted_and_excluded | 통과 | 재고 상태 4종 포함, SOLD·TEMP 제외 |
| 동일 | test_m07_reference_shelf_survives_run_dict_round_trip | 통과 | B-12-4-09 메모리 왕복 (실제 파일 재실행 아님) |

`tests/run_tests.gd`에 파일을 등록했다.

## 4. 기존 자동 테스트 품질 검토

- Codex 추가 통합 테스트 `tests/integration/test_augment_v22_manual_qa.gd` (8개) 중 `test_m02_and_m05_store_trigger_and_expire_separately` 를 읽었다. 실제 이동 속도와 창고 드롭 경로를 쓰며 기대값이 명확하다.
- 결함: 이 테스트는 `EconomyManager.augments`를 바꾸고 복원하지 않았다. 다른 회귀로 증강 상태가 새어 나갈 수 있다. 저장 전후 상태를 비교해 복원하도록 고쳤다. 기대값은 바꾸지 않았다.
- 나머지 7개 테스트는 이번에 세부 본문을 읽지 않았다. 통과 여부만 확인했다.

## 5. 잔여 항목 처리

| 항목 | 2차 결과 |
| --- | --- |
| B-12-4-09 M07 기준 선반 | NOT_TESTED → PARTIAL (메모리 왕복 자동 확인) |
| B-12-4-01 A01 대시 쿨타임 제외 | NOT_TESTED 유지. A01 차감은 `StorageRoom` 장면 인스턴스가 필요하다. 이번 회차 보류 |
| B-12-5-07 · 09 · 12, B-12-6-08 | NOT_TESTED 유지. 조합·UI 확인이 필요해 자동화 비용 대비 이번 회차 보류 |
| B-12-1-14 · 15 (P0 데이터 보호) | NOT_TESTED 유지. 기존 `test_debug_play_protects_meta_and_save_files`와 일부 겹치지만 게임오버·환생 후 흐름은 미실행 |
| B-3-02, B-5-05, B-7-03, B-10-04, B-10-1-15, B-11-02, B-12-1-06 | NOT_TESTED 유지 (화면·입력 실기 필요) |
| PARTIAL 86개 P0·P1 전수 재검토 | 이번 회차에서는 재고와 M07 관련 항목만 검토했다. 전수 재검토는 하지 않았다 |
| 개발자 검증 104개 | 상태 전환 1건 (B-12-4-09). 증거 보강 1건 (B-4-08, FAIL 유지) |

## 6. 신규 발견과 판단

| ID | 분류 | 내용 | 기획 결정 |
| --- | --- | --- | --- |
| V019-QA-04 | 문서 정정 (내부) | 1차 PLAN-02 참고표 행 5·9·11 설명 오류 | 없음. 정정 완료 |
| V019-QA-05 | 판단 필요 | 보스 고정 요청은 재고를 보지 않음 (PLAN-04) | 필요 |
| V019-QA-06 | 판단 필요 | 임시 보관 아이템은 재고 제외. 임시 보관만 남으면 즉시 실패 가능 (PLAN-05) | 필요 |
| V019-QA-07 | 판단 필요 | 바닥 아이템은 재고로 세지만, 전달 전에는 완료에 쓰이지 않음 (PLAN-06) | 필요 |

코드 버그로 확정된 항목은 이번 회차에서 발견하지 못했다. V019-QA-02 (즉시 실패)는 현행 코드 동작이며, 문서 기대와 다르다는 기존 판정을 유지한다.

## 7. 기획자 직접 확인 사항

- 재고 상황 12행 중 실제 화면에서 즉시 실패 표시가 나오는지 (B-4-08 실기 확인). 기획자 필수 항목이 아니라 개발자 후속으로 두었다.
- PLAN-04~06은 TEST.md 기획 결정 대기 절에 있다. 결정 칸은 모두 미정으로 둔다.

## 8. 검증 명령

```bash
XDG_DATA_HOME="$d" XDG_CONFIG_HOME="$d" TEST_ONLY=test_quest_stock_phase2 godot --headless --path . -s res://tests/run_tests.gd
XDG_DATA_HOME="$d" XDG_CONFIG_HOME="$d" godot --headless --path . -s res://tests/run_tests.gd
```
