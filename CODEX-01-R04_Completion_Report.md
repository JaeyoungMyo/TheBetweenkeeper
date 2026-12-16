# CODEX-01-R04 완료 보고서 (액티브 스킬 칸 가림 수정)

## 1. 요약

| 항목 | 결과 |
|---|---|
| 작업 대상 | 하단 HUD 우하단 액티브 스킬 칸 (Dash 아이콘, "Shift" 라벨) 이 던전 진행 바 장식에 가려지던 문제 |
| 수정 방식 | CanvasLayer 우선순위만 변경 (스킬 바를 레이어 3 으로 분리). 좌표·크기 불변 |
| 기준 SHA | R03 브랜치 `321b8cb` (master `39a0b3c`) |
| 제품 SHA | `d3b9e28` (branch `claude/codex-01-r04`) |
| 버전 | 0.19.6 (패치) |
| 전체 회귀 | `tests=659 failed=0`, 종료 0 (`d3b9e28`, DEF-05 wrapper) |
| 병합 | **완료** (2026-12-16, master `39a0b3c` → `8c901b6` fast-forward push, 강제 push 없음) |
| 병합 범위 | R04 브랜치 전체 (R02 `111d06b`, R03 `321b8cb` 포함, 브랜치 체인으로 함께 반영) |

## 2. HUD 변경 전후

| 항목 | 변경 전 | 변경 후 |
|---|---|---|
| 스킬 바 CanvasLayer | 1 (HUD 기본) | 3 (`ActiveSkillLayer`) |
| 던전 진행 바 CanvasLayer | 2 | 2 (불변) |
| 우하단 기준점 RIGHT_BOTTOM | (1268, 710) | (1268, 710) 불변 |
| 칸 크기 / 간격 | 44px / 4px | 44px / 4px 불변 |
| 진행 바 아트 | — | 불변 |
| Dash 칸 가림 | 진행 바 장식에 가려짐 (before 캡처 확인) | 아이콘·"Shift" 전부 보임 (`B_hud_ready_5`) |

## 3. 변경 파일

| 파일 | 내용 |
|---|---|
| `scripts/storage/storage_room.gd` | 스킬 바 전용 CanvasLayer(3) 추가, 마지막 요청 중 숨김 시 레이어와 자식 칸 모두 숨기고 `_last_request_hidden` 에 기록해 복원 |
| `aidlc-docs/audit.md` | R04 기록 추가 (기존 기록 수정 없음) |
| 버전 파일 (`project.godot`, 기획서 머리말·변경 기록, TEST.md, aidlc-state.md) | 0.19.6 |
| `CODEX-01-R04_Completion_Report.md` | 본 보고서 |

커밋 이력: `cd15da9` (레이어 수정·버전·감사) → `5b543e6` (회귀 수정 1) → `d3b9e28` (회귀 수정 2, 최종)

## 4. 회귀 수정 이력

| 커밋 | 실패 테스트 | 결과 |
|---|---|---|
| `cd15da9` | `test_last_request_input.gd::test_system_menus_stay_visible_and_hud_is_hidden` ("active skill bar hidden") | 스킬 바가 메시지 레이어에서 빠져 발생 |
| `5b543e6` | 위 테스트 해결 시도 (메시지 레이어 분기에 스킬 레이어 포함) | 여전히 실패 |
| `5b543e6` | `test_last_request_scene.gd::test_hud_hidden_on_enter_and_restored_on_exit` ("general HUD layers hidden") | 미해결 |
| `d3b9e28` | 두 테스트 모두 | 스킬 레이어를 일반 HUD 레이어처럼 숨기고 자식도 기록·복원 → 659/0 통과 |

테스트 파일은 수정하지 않았다.

## 5. 캡처 목록 (27 ID 매핑 포함)

캡처는 `tools/qa_r04/capture.gd` (게임 씬 `res://scenes/game/game.tscn` 경로), 메모리상 테스트 프로필만 사용. 실제 저장·실제 해금 기록 미접근.

| 캡처 | 확인 내용 | before | after |
|---|---|---|---|
| A1_codex_partial_unacquired | 도감 일부 습득, 미습득 "?" | 있음 | 있음 |
| A1_codex_detail_unacquired_last | 미습득 상세 | 있음 | 있음 |
| A2_codex_all27_acquired | 27개 전체 습득 | 있음 | 있음 |
| A2_codex_detail_time_stop / sleep_time | 상세 (아이콘 매핑 확인) | 있음 | 있음 |
| C_tree_full_before / after | 스킬 트리 전체 | 있음 | 있음 |
| C_tree_detail_before / after_sp_gain | 구매 전후 (Lv 1→2, 포인트 300→296) | 있음 | 있음 |
| C_tree_detail_locked_guard | 잠금 가드 상세 | 있음 | 있음 |
| B_hud_ready_5 | HUD 준비 완료 (5칸) | 가림 있음 | 가림 없음 |
| B_hud_cooldown_dash / find_same / auto_pick / time_stop | 쿨다운 표시 | 있음 | 있음 |
| B_hud_cooldown_auto_sort | 쿨다운 표시 | 있음 | 있음 (**쿨다운 미시작**, 아래 7절) |

27 ID → 아이콘 매핑: `SkillPanel.icon_path(id)` 단일 공급원. `icons/node00`–`node26` + `icon_sleep_time` / `icon_time_stop` / `icon_auto_sort_cd` 로 27 ID 모두 기존 PNG 에 연결 (R03 기준 유지).

## 6. 증빙 ZIP

`CODEX-01-R04_Visual_Evidence.zip` (scratchpad: `/tmp/claude-0/s/338049958424/scratchpad/CODEX-01-R04_Visual_Evidence.zip`)
- `before/` 16장 + 로그, `after/` 16장 + 로그, README
- 원본 PNG 만 포함, 1536x864, 파일별 SHA-256 앞 12자리: `B_hud_ready_5` after `cac793a5ae4b`, before `302994230b78`

## 7. 검증 결과 / 미검증

| 항목 | 상태 |
|---|---|
| 전체 회귀 659 / 실패 0 | 검증 완료 (`d3b9e28`) |
| 게임 씬 실캡처 before/after | 검증 완료 (Xvfb, gl_compatibility) |
| 우하단 HUD Dash·Shift 가림 해소 | 시각 확인 완료 |
| auto_sort 쿨다운 시작 | **미검증**: 캡처 중 `[0.0, 40.0]` 로 시작 안 됨 (발동 조건 미충족 추정). 원인 미확정, 수정 안 함 |
| 실기기 (모바일) 표시 | **미실행** |
| 회사 PC 검증 | **미실행** (R04 지시서상 추가 검증 발행 없음) |

## 8. 잔여 리스크

| 항목 | 내용 |
|---|---|
| 좌측 칸 가림 | 던전 HUD 쪽 기존 가림은 master 에도 있던 현상. 이번 수정 범위 밖 |
| `art/ui/active_skill/` | 참조 없이 남김 (중복 아님, 삭제 안 함) |
| 미사용 중 selected/max/node10/12/20 | 다른 용도 또는 상태 아이콘이라 유지 |

## 9. 병합 결과

| 항목 | 값 |
|---|---|
| 병합 전 master | `39a0b3c` |
| 병합 후 master | `8c901b6` (보고서 커밋, 제품 SHA `d3b9e28` 포함) |
| push 결과 | 성공 (fast-forward) |
| 반영된 R02·R03 | master 에 함께 포함됨 (별도 승인 범위 확인 필요 시 알려 주세요) |
