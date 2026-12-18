# PLAY-FIX-01-P18 마법 3번 자동 정리 상위 카테고리 기준 보고서

- 버전: 0.19.38 (패치)
- 기준 SHA: `7e3d855` (origin/master, PLAY-FIX-01-P15 최종 보고서)
- 작업 브랜치: `claude/intelligent-feynman-sco0rp` (커밋 후 SHA 는 중앙 총괄 보고에 기재)
- master 병합: 하지 않음 (별도 승인 대기)

## 1. 바꾼 파일

| 파일 | 변경 |
|---|---|
| `autoload/item_manager.gd` | `bag_to_shelves` 가 카테고리 기준 칸 선택을 쓰도록 변경. `_sort_target(facilities, data, same_kind_only)`, `_slot_has_category` 추가 |
| `scripts/storage/storage_room.gd` | 자동 정리 주석 갱신. 증강 A07 경로의 `_sort_target` 호출에 `same_kind_only=true` 전달 (동작 동일) |
| `tests/integration/test_active_skills.gd` | 카테고리 테스트 3건 추가 |
| `TEST.md` | P18 절 추가 (P18-01 ~ 05) |
| `aidlc-docs/balance/skill-points.md` | 자동 정리 설명 한 줄 갱신 |
| `project.godot`, 기획서 머리말 · 변경 기록, `aidlc-state.md` | 버전 0.19.38 (bump_version.py) |

## 2. 분류 기준

| 항목 | 기준 |
|---|---|
| 분류 키 | `ItemData.category` (공식 상위 카테고리: 무기 · 물약 · 방어구 · 장신구 · 재료 · 주문서). 표시 이름 · 번역 문자열 미사용 |
| 1순위 | 같은 종류 (`item_id`) 가 들어 있고 자리가 남은 칸 |
| 2순위 | 같은 상위 카테고리가 들어 있고 자리가 남은 칸 |
| 탐색 순서 | 선반 · 칸 순서 (기존 정책 유지) |
| 보자기 처리 순서 | 줍은 순서 (`carried_ids`, 기존 정책 유지) |

## 3. 예외 처리

| 경우 | 처리 |
|---|---|
| 빈 선반 | 배정하지 않음 (v2 정책 유지, 새 빈칸은 수동) |
| 칸 만재 | 해당 칸 건너뜀 |
| 카테고리 없음 (빈 문자열) | 같은 카테고리로 보지 않음 |
| 긴급 요청 아이템 (`keep_for_quest`) | 보자기에 남김 (기존 유지) |
| 전달 선반 | 제외 (기존 유지) |
| 증강 A07 경로 (`_v22_bag_to_matching`) | 같은 종류만 (`same_kind_only`), 기존 동작 유지 |
| 쿨타임 · 적재 제한 · 저장 구조 | 변경 없음 |

## 4. 검증 결과

| 검증 | 결과 | 근거 |
|---|---|---|
| 이름이 다른 같은 카테고리 (검 → 단검 칸) | 통과 | `test_auto_sort_same_category_slot_when_kind_differs` |
| 같은 종류가 뒤에 있어도 우선 | 통과 | `test_auto_sort_same_kind_beats_same_category` |
| 카테고리 칸 없는 재료 · 물약은 빈 선반에 안 감 | 통과 | `test_auto_sort_skips_items_without_category_match` |
| 기존 자동 정리 테스트 (빈 칸 배정 없음, 쿨타임, 긴급 보존) | 통과 | `test_active_skills.gd` 17건 중 17 통과 |
| 전체 회귀 | 통과 | 732 tests, failed 0 |
| UID · 수량 보존 | 부분 확인 | 카테고리 테스트에서 기존 아이템 UID 유지 · 이동 수량 1 확인 |
| 마법 1 · 2 · 4번, 대시, 수동 정리 회귀 | 전체 회귀에 포함 (732 통과) | 별도 케이스 추가는 하지 않음 |
| 실제 GUI 전후 캡처 | **미실행** | 이 환경 DISPLAY 없음. TEST.md P18-05 (HUMAN_REQUIRED) |
| 저장 스트레스 · 악의적 조작 테스트 | 범위 밖 (지시서 준수) | — |

## 5. 제외 · 남은 것

- 마법 1번 안내 메시지, 빈손 쿨타임, 선반 전용 카테고리, 신규 UI: 변경 없음.
- 빈 선반을 카테고리 정리에 쓰는 것은 v2 정책상 하지 않음. 필요하면 별도 승인 필요.
- 임포트 캐시 `.godot/` 는 생성물이라 커밋하지 않음 (gitignore).
