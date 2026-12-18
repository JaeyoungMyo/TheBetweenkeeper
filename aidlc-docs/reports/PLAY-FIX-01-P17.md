# PLAY-FIX-01-P17 마법 1번 대상 강조 표시 누락 수정 보고서

- 작성일: 2026-12-18
- 수신: 중앙 총괄 비니 / 1팀 팀장 앵보
- 착수 기준 master SHA: 6d6d8e1a883c3113853c2e7f2b62a57676b9b86b (PLAY-FIX-01-P07-01-R01, 0.19.30)
- 작업 브랜치: claude/awesome-hypatia-w8e2op
- 최종 커밋: a1d5752
- 버전: 0.19.30 → 0.19.31 (패치)

## 1. 원인

| 항목 | 내용 |
|---|---|
| 마법 1번 | 같은 아이템 찾기 (키 1). `storage_room.gd` `find_same()` 이 바닥의 같은 종류 아이템 `modulate` 를 노랑 `(1, 0.95, 0.35)` 으로 칠하고 4초간 유지 |
| 덮어쓰는 곳 | `dungeon_ui.gd` `_mark_quest_items()`. `_process` → `_refresh_hud` → `_refresh_quest` 로 매 프레임 호출됨 |
| 결함 | 긴급 요청이 없을 때 (`quests.is_active()` 거짓) 노랑이 아닌 모든 아이템을 흰색으로 되돌림 → 마법 1번 칠이 다음 프레임에 지워짐 |
| 재현 조건 | 긴급 요청 없음 + 바닥에 같은 종류 아이템 존재 + 키 1 (또는 스킬 칸 클릭) |
| 선정 로직 | 정상 (바닥의 같은 종류 아이템 1개 선정, `_find_views` 에 들어감). 표시만 누락 |

## 2. 수정 파일

| 파일 | 변경 |
|---|---|
| `scripts/storage/storage_room.gd` | `is_find_highlighted(v)` 추가 (마법 1번 칠 여부 조회) |
| `scripts/ui_dungeon/dungeon_ui.gd` | `_mark_quest_items` 의 흰색 복구 조건에 `not room.is_find_highlighted(v)` 추가 |
| `tests/integration/test_active_skills.gd` | 강조 중 조회 검증 1줄 추가 |
| `project.godot`, 기획서 머리말 · 변경 기록, `TEST.md`, `aidlc-docs/aidlc-state.md` | `tools/bump_version.py` 로 0.19.31 |

선정 조건, 효과, 쿨타임, 밸런스, 시전 모션은 건드리지 않았다. 노란 칠 값 (기존 규격) 도 그대로다.

## 3. 검증

| 항목 | 결과 |
|---|---|
| 관련 테스트 (`TEST_ONLY=test_active_skills`) | 13 / 실패 0 |
| 전체 자동 테스트 | 712 / 실패 0 (`SCRIPT ERROR` 0) |
| 실제 화면 (노란 강조가 눈에 보이는지, 해제 시점) | **미검증**. 헤드리스 환경이라 화면 캡처 불가 |
| 긴급 요청 중 강조 (요청 물건 표시와 겹칠 때) | 미검증 (코드상 요청 중에는 `_mark_quest_items` 가 노랑을 유지) |
| 반복 시전 · 아이템 이동 · 화면 전환 잔류 | 미검증 (코드 확인만) |

## 4. 미검증 항목 (대표 확인 필요)

1. 실제 플레이에서 마법 1번 사용 시 바닥 대상 아이템이 노랗게 보이고 4초 뒤 원래 색으로 돌아오는지.
2. 노랑 칠 `(1, 0.95, 0.35)` 는 색 곱 방식이라 금빛 아이콘에서는 차이가 작을 수 있다. 눈에 안 띄면 기존 기획 규격 (테두리 등) 확인이 필요하다. 이번 작업에서는 규격을 바꾸지 않았다.

## 5. 대표 확인 필요 여부

**필요.** 위 4번 1 항목을 실제 플레이로 확인해 주세요.

## 6. 병합 권고

- 작업 브랜치 `claude/awesome-hypatia-w8e2op` 에만 push 했다. **master 에는 합치지 않았다** (지시서 5절, 중앙 총괄 승인 전 병합 금지).
- CLAUDE.md 의 "커밋 후 master 합치기" 규칙은 이번 지시서와 충돌하므로 지시서를 따랐다. 승인 후 `tools/ship.sh` 또는 fast-forward 병합을 진행하면 된다.
- 수정 범위가 작고 전체 테스트가 통과했으므로 승인 시 병합에 문제는 없을 것으로 본다.
