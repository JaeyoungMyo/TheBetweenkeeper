# CODEX-01-R02 완료 보고서 — 스킬 아이콘 참조 통합

| 항목 | 내용 |
|---|---|
| 기준 master SHA | `39a0b3c` (착수 시점, CODEX-01 병합 이후) |
| 작업 브랜치 | `claude/codex-01-r02` (최신 master 기반). `claude/codex-01` 은 이미 master 에 병합되어 있었음 |
| 완료 SHA | `65b0377` |
| 원격 push | 작업 브랜치 `claude/codex-01-r02` = `65b0377` push 완료 |
| master 병합 | **미완료**. master push 가 자동 승인 분류기에 의해 거부됨. master 는 `39a0b3c` 그대로. 승인 시 `65b0377` fast-forward (조상 확인 완료, 충돌 없음) |
| 버전 | 0.19.3 → 0.19.4 (패치) |

## 1. 조사 결과 (art/ui/skill_screen · art/ui/skill_book27)

| 구분 | 내용 | 판정 |
|---|---|---|
| 스킬북 현행 그림 | `skill_book27/node00~26.png` (27종 전부, 번호는 `ICON_NUMBERS`) | 기준 |
| 스킬북 특수 그림 | `skill_book27/icon_sleep_time`, `icon_time_stop`, `icon_auto_sort_cd` (`ICON_FILES`, 번호보다 우선) | 유지 |
| 도감 구형 그림 | `skill_screen/icon_<id>.png` 14종. 스킬북과 **다른 그림** (동일 스킬의 중복) | 도감을 스킬북 기준으로 통합 후 참조 0 → 삭제 |
| 증강 카드 fallback | `augment_offer_card.gd` 가 `skill_screen/icon_*` 를 참조 (증강 그림이 없을 때만 쓰임) | 같은 공급원으로 통합 후 참조 제거 |
| 구형 스킬북 노드 | `skill_screen/book/node00~20.png` 21종. 코드 참조 없음 (주석만 옛 경로를 가리킴) | 참조 0 → 삭제 |
| 구형 스킬북 상태 | `skill_screen/book/{empty,filled,learned,available,locked,selected}.png` 6종. 현행 스킬북은 `skill_book27` 의 같은 이름 파일을 씀 | 참조 0 → 삭제 |
| 다른 UI 자산 | `skill_screen/book/{background,category,title,disabled,action,back,detail}.png`, `skill_screen/{column_divider,detail_panel,node_locked,node_open,node_selected,pip_on,pip_off}.png`, `prompt.md`, `source/` | 유지 (배경 · 패널 · 버튼 등) |

## 2. 변경 내역

| 파일 · 경로 | 변경 |
|---|---|
| `art/ui/skill_book27/` → `art/ui/skill_book/` | `git mv` 이동 (파일 37개) |
| `scripts/ui/skill_panel.gd` | `NEW_BOOK` 경로 변경. 공통 공급원 `static func icon_path(id)` 추가 (`ICON_FILES` 우선, 없으면 `ICON_NUMBERS` 번호). `_icon` 이 이를 사용. `ICON_FILES` 3종 경로 변경 |
| `scripts/ui/codex_panel.gd` | `_png` 가 `SkillPanel.icon_path` 사용. 옛 `ART` 상수 제거 |
| `scripts/ui/augment_offer_card.gd` | `ICONS` 를 스킬 ID 기준으로 바꾸고 `SkillPanel.icon_path` 사용. `SKILL_ICON_DIR` 제거 |
| `art/ui/skill_screen/prompt.md` | 아이콘 저장 경로 안내를 `skill_book` 으로 갱신 |
| `skill_screen/icon_*.png` (14) + `.import` | 삭제 (참조 0) |
| `skill_screen/book/node00~20.png` (21) + `.import` | 삭제 (참조 0) |
| `skill_screen/book/{empty,filled,learned,available,locked,selected}.png` (6) + `.import` | 삭제 (참조 0) |
| `skill_screen` 폴더 | 다른 UI 자산이 남아 있으므로 **폴더 유지** |
| `TEST.md`, `project.godot`, `aidlc-docs/aidlc-state.md`, 기획서, `aidlc-docs/audit.md` | 버전 0.19.4 · 감사 기록 |

## 3. 27종 ID별 최종 아이콘 경로

| 구분 | 스킬 ID | 최종 경로 |
|---|---|---|
| 특수 그림 (3) | sleep_time, time_stop, auto_sort_cd | `art/ui/skill_book/icon_{id}.png` |
| 노드 번호 (24) | 나머지 24종 | `art/ui/skill_book/node{NN}.png` (NN = `ICON_NUMBERS`) |

- 27종 전부 파일 존재 확인 (정적). 노드 번호 충돌 없음 (24개 고유 번호).
- 스킬북과 도감과 증강 카드 fallback 은 모두 `SkillPanel.icon_path` 를 거치므로 같은 그림을 참조한다.
- 도감의 스킬 그림은 이전 `skill_screen/icon_*` 에서 스킬북 그림으로 바뀌었다 (지시에 따른 의도된 변경).

## 4. 참조 · UID · 이전 경로

| 항목 | 결과 |
|---|---|
| 코드 · 테스트의 `skill_book27` 잔존 | 없음 |
| 코드의 `skill_screen/icon_` · `skill_screen/book/node` 잔존 | 없음 |
| `.import` 의 UID | 이동 파일은 `git mv` 와 파일 이동으로 보존. `node01.png.import` UID 유지 확인. 다만 `.import` 는 `.gitignore` 대상이라 git 추적이 없는 파일이 많아 전수 비교는 불가 |
| `--import` 재생성 | 성공 (exit 0). `.import` 의 `source_file` 이 `skill_book/` 로 갱신됨 |
| 이전 경로 남은 곳 (역사 기록, 의도적으로 미수정) | `docs/skill27/apply.py`, `docs/skill27/skill_panel.gd.bak`, `CODEX-01_Completion_Report.md`, `aidlc-docs/audit.md`, `ART_INDEX.md` 의 폴더 단위 참조 |

## 5. 검증

| 구분 | 항목 | 결과 |
|---|---|---|
| 수행 | 27종 ID → 경로 정적 확인 (파이썬, skills.json 과 skill_panel.gd 파싱) | 통과 |
| 수행 | 전체 회귀 `tools/isolated_run.sh` (`tests/run_tests.gd`) | 통과 `tests=659 failed=0`, 종료 0 |
| 수행 | `godot --import` (메타데이터 재생성) | 성공 |
| 수행 | 삭제 대상 참조 0 재검사 (코드 · 씬 · 리소스 · 테스트 · 설정, 전체 경로 기준) | 통과 |
| 미실행 | 스킬북 · 도감 · 증강 카드 **화면 실행 · 캡처** (그림 교체 확인, 칸 크기 · 잘림) | 미검증 (모바일 환경) |
| 미실행 | 실제 사용자 저장 무접촉 확인 | 미확인 |

테스트는 DEF-05 격리 래퍼로만 실행했다. 화면 확인이 없으므로 그림 교체와 레이아웃은 통과로 보지 않는다.

## 6. 잔여 위험 · 충돌 · 병합

| 번호 | 항목 | 내용 |
|---|---|---|
| R1 | 도감 스킬 그림이 스킬북 그림으로 바뀜 | 의도된 변경. 화면에서 확인 필요 |
| R2 | 미사용 상태 파일 `skill_book/selected.png`, `skill_book/max.png` | 참조 0 이지만 현행 스킬북 폴더 소속이라 보존 (판단 보류). 설백 확인 |
| R3 | `skill_book/node10.png`, `node12.png`, `node20.png` | `ICON_NUMBERS` 에는 있으나 `ICON_FILES` 가 우선해 런타임에 쓰이지 않음. 번호 매핑 유지를 위해 보존 |
| R4 | `skill_screen` 의 미사용 패널 · 노드 상태 · pip 파일 | 코드 참조 0 이지만 다른 UI 자산이라 보존 |
| R5 | 병합 | master 와 충돌 없음 (fast-forward 가능). **master push 가 자동 승인 분류기에 의해 거부되어 미완료** |

**병합 대기 항목**: 승인 시 `claude/codex-01-r02` (`65b0377`) 를 master 에 fast-forward 하면 된다.
