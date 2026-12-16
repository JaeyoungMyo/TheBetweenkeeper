# CODEX-01 완료 보고서 — 스킬·증강 도감 최신화

| 항목 | 내용 |
|---|---|
| 기준 master SHA | `ce44dcb` |
| 작업 브랜치 | `claude/codex-01` (master 에서 생성) |
| 완료 SHA | `2b8dab7` (도감 코드 · 테스트 · 버전 · 감사 기록) |
| push 여부 | 완료 (`origin/claude/codex-01` = `2b8dab7`). master 직접 push · 병합 없음 (`origin/master` = `ce44dcb`) |
| 버전 | 0.19.2 → 0.19.3 (패치, `tools/bump_version.py`) |

## 1. 변경 파일과 변경 전후 불일치

| 파일 | 변경 전 | 변경 후 |
|---|---|---|
| `scripts/ui/codex_panel.gd` | 증강 탭이 구형 `data/augments/augments.json` (12종) 을 읽음 | 런타임 V2.2 카드 `AugmentV22Round.cards()` (`augments_v22.json`, 42종) 를 읽음 |
| `scripts/ui/codex_panel.gd` | 증강 그림을 스킬 그림 (`AUGMENT_ICON` 매핑) 으로 빌려 씀 | `art/ui/augment_v22/icons/<id>.png` (오퍼 카드와 같은 폴더) 사용, 없으면 이름만 표시 |
| `scripts/ui/codex_panel.gd` | 구형 ID 기준 획득 판정 | 같은 `codex_augments` 배열을 V2.2 ID 로 판정 (저장 구조 변경 없음) |
| `scripts/ui/debug_menu.gd` | 디버그 도감 채우기가 구형 `augments.json` ID 를 기록 | V2.2 카드 ID 를 기록 (디버그 전용) |
| `tests/unit/test_codex.gd` | 증강 총수 기대값 12 (`augments.json`) | 42 (`augments_v22.json`) |
| `tests/integration/test_codex_screen.gd` | 증강 탭 칸 기대값 12 | 42 |
| `project.godot`, `TEST.md`, `aidlc-docs/aidlc-state.md`, 기획서 | 0.19.2 | 0.19.3 (버전 규칙) |
| `aidlc-docs/audit.md` | — | 요청 기록 1건 추가 (기존 기록 유지) |

## 2. 실제 표시 수량 · 데이터 공급원 · 등급 매핑

| 구분 | 데이터 공급원 | 데이터 수량 | 도감 표시 | 등급 매핑 |
|---|---|---|---|---|
| 영구 스킬 | `data/skills/skills.json` (`MetaService.SKILLS`) | 27 | 27 (변경 없음) | 해당 없음 |
| 증강 V2.2 | `data/augments/augments_v22.json` | 42 | 42 (변경 전 12) | 노말 18 · 레어 12 · 에픽 12 (`RARITY` 매핑 1:1 일치) |
| 증강 계열 | 이동 · 운반 · 정리 · 배송 · 마법 · 위기 | 각 7 | 각 7 | 계열별 노말 3 · 레어 2 · 에픽 2 |

- 증강 최대 레벨: 42종 모두 `max = 1` (데이터 기준).
- 런타임 근거: `scripts/ui_dungeon/dungeon_ui.gd:115` 가 새 게임에서 `EconomyManager.reset_run(true)` 로 V2.2 모드를 켠다. 따라서 V2.2 가 실제 런타임이며 구형 `augments.json` 은 비V2.2 경로 (`economy_manager.gd` 의 `augment_table`) 에만 남는다. 도감은 V2.2 를 기준으로 맞췄다.
- 일반 카드가 레어로 보이는 등급 오류: 데이터와 도감 매핑 (`RARITY`) 에서는 재현되지 않음. 오퍼 카드 프레임 (`augment_offer_card.gd` `FRAMES[card.rarity]`) 도 같은 `rarity` 값을 쓴다. 정적 확인 기준이며 화면 확인은 미실행.

## 3. 획득 기록 · 미획득 표시 정책

| 항목 | 결과 |
|---|---|
| 기존 획득 기록 (`codex_augments`) | 삭제 · 변환 · 해금 없음. 저장 키와 배열 그대로 유지 |
| 구형 ID 기록 (`speed`, `shelf_add`, `bag_add` 등 12종) | 저장에는 그대로 남지만 도감 칸이 없어 표시되지 않음. **팀장 확인 필요** (아래 4번) |
| V2.2 ID 기록 (`M01`~`R07`) | `record_augment` 로 저장된 ID 가 도감 칸과 바로 연결됨 |
| 미획득 `?` 표시 | `_cell` 의 `got` 분기 그대로 유지 |
| 공개 정책 | 변경 없음 |

## 4. 검증

| 검증 | 결과 | 구분 |
|---|---|---|
| 데이터 정합 (Python 으로 JSON 직접 확인) | 증강 42 / 고유 ID 42 / 계열 6×7 / 등급 18·12·12 / 스킬 27 / 스킬 레벨 · 효과 개수 일치 | 정적 확인 (실행) |
| V2.2 증강 아이콘 파일 존재 | 42/42 존재 (`art/ui/augment_v22/icons/`) | 정적 확인 (실행) |
| GDScript 문법 (`godot --check-only`) | 자동 로드 (`MetaService`, `EconomyManager`) 가 검사 모드에서 식별되지 않아 완전 검증 불가. `AugmentV22Round` 식별 오류는 나지 않음 | 부분 (미완) |
| 도감 단위 · 통합 테스트 (`test_codex.gd`, `test_codex_screen.gd`) | **미실행**. DEF-05 격리 미확인. `tests/run_tests.gd` 는 `settings.cfg` 만 격리하고, 도감 테스트가 쓰는 `MetaService` 의 `user://meta.cfg` 는 격리하지 않음 (`reset_all`, `load_meta` 호출) | 미실행 |
| Godot 화면 실행 · 캡처 | **미실행** (수동 확인 필요) | 미실행 |
| 전체 테스트 · `tools/ship.sh` | **미실행**. 병합 금지 지시에 따라 ship.sh 는 돌리지 않음 | 미실행 |

## 5. 미존재 아이콘 목록 (임의 제작 안 함)

영구 스킬 중 `art/ui/skill_screen/icon_<id>.png` 가 없는 13종 (도감은 이름 칸으로 표시):

| 없는 아이콘 스킬 ID |
|---|
| sp_gain, light_step, swift_delivery, boss_time, guard, time_stop, sort_master, auto_sort, auto_sort_cd, temp_store, auto_pick, auto_pick_count, auto_pick_cd |

V2.2 증강 아이콘은 42종 모두 존재하므로 누락 없음.

## 6. 남은 결함 · 제약 · 병합 가능 여부

| 번호 | 내용 | 조치 |
|---|---|---|
| 1 | 구형 12종 기록은 저장돼 있으나 도감에서 안 보임. 구형 기록을 V2.2 로 옮기지 않은 것은 지시 (기록 변환 금지) 에 따른 것 | 팀장 판단 필요 |
| 2 | 도감 테스트 미실행 (DEF-05 격리 미확인). 테스트 러너의 `MetaService` 저장 경로 격리가 먼저 필요 | 중앙 총괄 · DEF-05 판단 |
| 3 | 화면에서 V2.2 증강 칸 잘림 · 줄바꿈 · 스크롤 확인 안 됨 | 실기 확인 필요 |
| 4 | 스킬 아이콘 13종 없음 | 별도 제작 요청 필요 (임의 제작 금지) |
| 5 | `data/augments/augments.json` 은 비V2.2 게임 경로와 `test_augment_rarity.gd` 가 계속 사용 | 정리는 CLEAN-01 · 별도 판단 |

**병합 가능 여부**: 코드 정적 정합은 완료. 테스트와 화면 확인이 미실행이므로 **병합 보류 권장**. 병합은 중앙 총괄 승인 후 별도 진행.
