# PLAY-FIX-01-P15 Ctrl 없는 아이템 다중 선택 결과 보고

| 항목 | 내용 |
|---|---|
| 착수 기준 SHA | d7050e8 (origin/master) |
| 작업 브랜치 | claude/affectionate-thompson-ebx5kb |
| 최종 커밋 | 913492c (master 병합 완료) |
| 버전 | 0.19.32 → 0.19.37 (패치) |
| push 상태 | 작업 브랜치 · master 모두 push 완료 (fast-forward) |

## 바꾼 것

| 파일 | 변경 |
|---|---|
| `scripts/ui/item_slot.gd` | 고르기 토글을 누를 때 → 뗄 때로 이동. 끌기 시작 시 떼기 토글 무시. 고르지 않은 칸 끌기는 선택 해제 후 그 칸만 이동. Ctrl 분기 제거 |
| `scripts/ui/drop_area.gd` | 빈 곳 클릭 해제에서 Ctrl 조건 제거 |
| `scripts/storage/tutorial_storage.gd` | 튜토리얼 문구 "Ctrl + 클릭" → "클릭" |
| `scripts/ui/inventory_window.gd` | 주석만 수정 |
| `tests/integration/test_inventory_window.gd` | 클릭 헬퍼를 누름+뗌으로 변경, 신규 테스트 4개 |
| `tests/integration/test_tutorial_slice.gd` | 튜토리얼 문구 기대값 변경 |
| `tools/tutorial_playthrough.gd` | 선반 클릭 호출에서 Ctrl 인자 제거 (키 Ctrl 전달은 그대로) |
| `project.godot`, `TEST.md`, `aidlc-state.md`, 기획서 | 버전 0.19.37 (bump_version.py) |
| `aidlc-docs/construction/inventory-mouse/requirements.md` | INV-24 문구 갱신 |

## 병합 기록

- 착수 후 master가 0.19.35 → 0.19.36 (다른 작업)으로 올라가 버전 · 기획서 · TEST.md 충돌 발생.
- master 쪽 문서를 기준으로 하고, 제 변경을 0.19.37 패치로 다시 올려 해결.

## 테스트 결과 (병합 후 최종)

| 실행 | 결과 |
|---|---|
| 관련 테스트 (`TEST_ONLY=inventory`) | 33 tests, 실패 0 (병합 전) |
| 전체 일반 (`run_tests.gd`) | 729 tests, 실패 0 |
| `tools/verify_all.sh` 게이트 | VERIFY OK: general 729 / save_safety 91 / scene_chain 17, 모두 실패 0 |
| SCRIPT ERROR | 게이트 로그에 없음 |

## 체크리스트 상태

| 항목 | 상태 |
|---|---|
| Ctrl 없이 A → B → A 재클릭 | AUTO_PASS (`test_plain_click_toggles`) |
| 미선택 드래그 단일 이동 | AUTO_PASS |
| 선택 묶음 드래그 이동, 뗌 토글 없음 | AUTO_PASS |
| 빈 칸 클릭 해제 | AUTO_PASS |
| 적재 한도 · 유효하지 않은 목적지 · 취소 시 유실·복제 없음 | 기존 드롭 테스트 통과 (변경 없는 판정 경로) |
| 실제 마우스 클릭 · 드래그 (GUI) | 사용자 확인 완료 (동작 확인) |

## 정책 조사 결과

| 항목 | 현행 |
|---|---|
| Ctrl 호환 | 제거 (사용자 지시: Ctrl 클릭 제거) |
| 빈 공간 클릭 | 고른 것 전부 해제 (ItemSlot 빈 칸, DropArea) — 유지 |

## 미검증 항목 (자동 검증 밖)

- 빠른 연속 클릭, 더블 클릭 (더블 클릭은 토글 두 번으로 상쇄됨)
- 화면 전환 · UI 닫기 후 선택 표시 (기존 `clear_selection` 경로 유지)

## 대표 PC 검수 필요

- 보자기 창 클릭 고르기 → 다중 드래그 → 튜토리얼 13단계 진행
- 선반·전달 영역 드래그 취소
