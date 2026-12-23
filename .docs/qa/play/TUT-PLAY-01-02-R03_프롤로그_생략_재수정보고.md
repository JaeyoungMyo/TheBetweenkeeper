# TUT-PLAY-01-02-R03 프롤로그 생략 재수정 보고

## 1. 원인

| 항목 | 내용 |
|---|---|
| 증상 | 튜토리얼만 완료한 신규 사용자가 새 게임에서 프롤로그를 건너뜀 |
| 원인 | 튜토리얼 실습이 주운 물건을 `MetaService.record_item()` 으로 도감(`codex_items`)에 기록하고 `meta.cfg` 에 저장한다. `PrologueRoute.read_trace()` 의 `meta` 흔적이 이 기록을 보고 "기존 사용자"로 판정 → 프롤로그 · 튜토리얼 생략 |
| 가설 검증 | 가설 (튜토리얼 완료가 기존 흔적을 남김) 중 도감 기록이 확인됨. 세이브 파일과 정산 상태는 튜토리얼에서 기록되지 않음 (`dungeon_clear` 저장은 실습 던전 클리어 경로가 아님) |

## 2. 수정

| 파일 | 변경 |
|---|---|
| `scripts/prologue/prologue_route.gd` | `meta_is_progress()` 추가. 포인트 0 · 환생 0 · 스킬/증강/주문서 도감 없음 · 도감 물건이 전부 `TUTORIAL_IDS` 이면 기존 이력 아님. `read_trace()` 의 `meta` 키에 사용 |
| `tests/unit/test_prologue_route.gd` | `test_tutorial_only_codex_records_keep_new_user_prologue` 추가. 실제 `MetaService.record_item()` 으로 튜토리얼 물건 5종을 기록(테스트 전용 `user://test_r03_meta.cfg`), 신규 판정 · 비신규 판정 · 포인트 판정 확인 후 원래 상태 복원 |
| `project.godot` · 기획서 · `TEST.md` · `aidlc-state.md` | 버전 0.19.12 → 0.19.13 (`tools/bump_version.py`) |

저장 스키마 · 마이그레이션 · 저장 정책 · 밸런스 · 아트는 변경하지 않음. G01 보정본 등 기존 변경은 그대로 둠.

## 3. 검증

| 항목 | 결과 |
|---|---|
| 프롤로그 판정 단위 테스트 (`TEST_ONLY=prologue_route`) | tests=10 failed=0 |
| 전체 회귀 | tests=673 failed=0 |
| 실제 메뉴 → 튜토리얼 → 메뉴 → 새 게임 흐름 (정상 종료 · ESC 스킵) | **미확인**: 이번 턴에서 Xvfb 실행을 하지 않음. 테스트는 실제 도감 기록 API 를 사용하지만 화면 흐름은 확인하지 않음 |
| 기존 사용자 호환 | 세이브 · 정산 · 포인트 · 환생 · 다른 도감 기록이 있으면 기존 동작 그대로 |

## 4. 중앙 판단 요청

| 항목 | 내용 |
|---|---|
| 정책 | 도감에 튜토리얼 물건 5종만 있고 세이브 · 정산 · 포인트가 전혀 없는 사용자는 신규로 판정함. 실제로 아무 플레이도 하지 않은 사용자에 해당하며, 기존 사용자 호환 정책 변경으로 볼 수 있음 |
| 확인 요청 | 이 판정을 승인할지 여부 |

## 5. Git

| 항목 | 내용 |
|---|---|
| 기준 SHA | c5f2a65 |
| 브랜치 | `claude/tut-play-01-02` |
| master 병합 | 하지 않음 (지시에 따라) |
