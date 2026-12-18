# PLAY-FIX-01-P18-R01 자동 정리 빈칸 적재 보고서

- 버전: 0.19.39 (패치)
- 기준 SHA: `7e3d855` (origin/master), 선행 P18 커밋: `a00bf03` (0.19.38, master 미병합)
- 최종 SHA: 커밋 후 중앙 총괄 보고에 기재
- 작업 브랜치: `claude/intelligent-feynman-sco0rp`
- master 병합: 하지 않음 (중앙 총괄 승인 대기)

## 1. 바꾼 파일

| 파일 | 변경 |
|---|---|
| `autoload/item_manager.gd` | `bag_to_shelves` 4단계 우선순위. `_sort_target(facilities, data, same_kind_only)` 에 빈칸 단계 추가, `_adjacent_to_category` 추가 |
| `scripts/storage/storage_facility.gd` | 정적 함수 `slots_adjacent(a, b)` 추가 (칸 인접 판정) |
| `scripts/storage/storage_room.gd` | 자동 정리 주석 갱신 |
| `tests/integration/test_active_skills.gd` | 빈칸 미적재 기대값 2건을 새 정책에 맞게 수정, 신규 3건 추가 (인접 우선, A07 빈칸 금지, UID 보존) |
| `TEST.md` | P18 절을 R01 기준으로 갱신 (P18-01 ~ 08) |
| `aidlc-docs/balance/skill-points.md` | 자동 정리 설명 갱신 |
| `project.godot`, 기획서 머리말 · 변경 기록, `aidlc-state.md` | 버전 0.19.39 |

## 2. 적재 우선순위 (마법 3번)

| 순위 | 대상 | 기준 |
|---|---|---|
| 1 | 같은 `item_id` 가 있고 자리가 남은 칸 | 선반 · 칸 순서 |
| 2 | 같은 `ItemData.category` 가 있고 자리가 남은 칸 | 선반 · 칸 순서 |
| 3 | 같은 카테고리 칸과 상하좌우 인접한 빈칸 | 같은 선반 안 |
| 4 | 나머지 빈칸 (빈 선반 포함) | 선반 · 칸 순서 |
| 5 | 없으면 보자기 유지 | — |

보자기 처리 순서는 줍은 순서 (기존 정책). 기존 적재 아이템은 옮기지 않는다.

## 3. 인접 판정

| 항목 | 내용 |
|---|---|
| 기준 | 같은 선반 내 상하좌우 (R01 제안안) |
| 실제 구조 | `SLOT_RECTS` 기준 2열 × 3행. 칸 0~2 왼쪽 열 (위 → 아래), 3~5 오른쪽 열 |
| 인접 규칙 | 같은 열이면 번호 차이 1, 같은 행이면 번호 차이 3 |
| 구조와 충돌 | 없음. 임의 변경 없음 |
| 참고 | 칸 수가 6 미만인 선반은 열린 칸 (`slot_count`) 안에서만 판정 |

## 4. 유지 · 제외

| 항목 | 처리 |
|---|---|
| 긴급 요청 보존 (`keep_for_quest`) | 유지 |
| 전달 선반 제외 | 유지 |
| 쿨타임 · 적재 제한 · 저장 구조 | 변경 없음 |
| 증강 A07 (`_v22_bag_to_matching`) | `same_kind_only=true` 로 1단계만 사용, 빈칸 배정 금지 유지 (테스트로 고정) |
| 마법 1 · 2 · 4번, 대시, P17 강조, 엔딩 해금 | 변경 없음 |

## 5. 검증 결과

| 검증 | 결과 | 근거 |
|---|---|---|
| 4단계 우선순위 · 동순위 결정성 | 통과 | 기존 · 신규 자동 정리 테스트 |
| 인접 빈칸이 앞 빈칸보다 먼저 | 통과 | `test_auto_sort_adjacent_empty_slot_before_other_empty_slots` (인접 규칙이 없으면 실패하는 구성) |
| 빈 선반 · 일부 적재 · 만재 · 공간 부족 | 통과 | 빈칸 적재 테스트, 만재 칸 건너뜀 |
| 혼합 카테고리 · 카테고리 없는 아이템 | 통과 | `test_auto_sort_items_without_category_match_go_to_empty_slots` |
| UID 집합 · 수량 보존, 용량 준수 | 통과 | 인접 테스트의 `_all_ids` 비교, 칸 용량 확인 |
| A07 빈칸 금지 유지 | 통과 | `test_auto_sort_a07_path_never_uses_empty_slots` |
| 긴급 요청 보존, 쿨타임, 반복 시전 | 통과 | `test_active_skills.gd` 19건 전부 |
| 전체 회귀 | 통과 | 734 tests, failed 0 |
| 실제 GUI 전후 캡처 | **미실행** | 이 환경 DISPLAY 없음. TEST.md P18-08 (HUMAN_REQUIRED) |
| 밸런스 시뮬레이션 | **미실행** | `balance_sim.gd` 가 같은 `bag_to_shelves` 를 호출하므로 결과가 달라질 수 있음. 자주 돌리지 않는 규칙에 따라 필요 시 사용자 승인 후 실행 |
| 저장 스트레스 · 악의적 조작 | 범위 밖 (지시서 준수) | — |

## 6. 잔여 항목

- 실제 GUI에서 빈칸 적재 배치를 눈으로 확인 (P18-08).
- 밸런스 시뮬레이션 결과 변화 확인 (필요 시 승인 후 실행).
- master 병합은 중앙 총괄 승인 후 진행. 강제 push 없음.
- 임시 검증 산출물은 커밋에 포함하지 않음 (`.godot/` 는 gitignore).
