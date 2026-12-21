# CODEX-01-R03 완료 보고서 — 스킬 자산 폴더 최종 통합

| 항목 | 내용 |
|---|---|
| 기준 master SHA | `39a0b3c` |
| R02 병합 여부 | 미병합이었음 (`claude/codex-01-r02` = `111d06b`). R02 변경을 보존한 채 그 위에서 진행 |
| 작업 브랜치 | `claude/codex-01-r03` (R02 기반) |
| 제품 SHA (검증 대상) | `cb62a60` (스킬 자산 통합 · HUD 공통 공급원 · 버전 0.19.5) |
| 보고서 커밋 | 본 파일 커밋 (문서만, 제품 변경 없음) |
| 원격 push | 작업 브랜치 push 완료 (아래 6번) |
| master 병합 전 SHA | `39a0b3c` |
| master 병합 후 SHA | 6번 참조 |

## 1. 최종 폴더 구조

| 폴더 | 내용 | 원본 |
|---|---|---|
| `art/ui/skill/icons/` | 스킬 그림 `node00~26.png` (24) + `icon_sleep_time`, `icon_time_stop`, `icon_auto_sort_cd` (3) | `skill_book/` |
| `art/ui/skill/states/` | `empty`, `filled`, `learned`, `available`, `locked`, `selected`, `max` (스킬북) + `node_learned`, `node_locked`, `node_open`, `node_selected`, `pip_on`, `pip_off` (`skill_screen/`) | 두 폴더 |
| `art/ui/skill/panels/` | `background`, `category`, `title`, `detail` + `detail_panel`, `column_divider` | `skill_screen/book/`, `skill_screen/` |
| `art/ui/skill/buttons/` | `action`, `back`, `disabled` | `skill_screen/book/` |
| `art/ui/skill/source/` | `skill_sheet_provided.png` (제작 원본 후보) | `skill_screen/source/` |
| `art/ui/skill/prompt.md` | 제작 프롬프트 기록 (내용 보존, 상단에 이전 경로 안내 1단락 추가, 옛 경로 표기 갱신) | `skill_screen/prompt.md` |

- 이동 107개 항목 (PNG + `.import`). `git mv` 사용. 두 옛 폴더는 비어서 제거됨.
- 이름 충돌 0건, 동일 내용 (MD5) 중복 0건. 따라서 삭제한 자산 없음.

## 2. 이동 · 삭제 · 유지 (근거)

| 구분 | 파일 | 처리 | 근거 |
|---|---|---|---|
| 이동 | 두 옛 폴더의 전체 자산 (107 항목) | `art/ui/skill/` 로 이동 | 사용 중인 자산은 모두 이동 |
| 삭제 | 없음 | — | 이번 조사에서 중복 자산 0건 (MD5 및 이름). R02 에서 이미 구형 41개 삭제 |
| 유지 (미사용, 현행 폴더 소속) | `states/selected.png`, `states/max.png` | 보존 | 참조 0 이지만 스킬북 상태 세트의 일부. 설백 확인 대상 |
| 유지 (미사용) | `icons/node10.png`, `node12.png`, `node20.png` | 보존 | `ICON_NUMBERS` 에 번호가 있으나 `ICON_FILES` 가 우선해 런타임 미사용. 번호 매핑 유지를 위해 보존 |
| 유지 (범위 밖) | `art/ui/active_skill/` 4개 (`icon_dash`, `icon_find_same`, `icon_pickup_skill`, `icon_shelf_sort`) | 보존 | 이번에 HUD 참조 해제 (참조 0). 스킬북 그림과 MD5 상이 (중복 아님). 다른 폴더라 정리하지 않음. **판단 요청** |
| 유지 (문서 역사) | `art_source/ui/active_skill/prompt.md`, `docs/skill27/*`, `CODEX-01*` 보고서, `aidlc-docs/audit.md` | 수정 안 함 | 역사 기록. 현행 문서만 경로 갱신 |

## 3. 참조 · UID · import

| 항목 | 결과 |
|---|---|
| 코드의 `skill_screen` · `skill_book` 경로 | 없음 (`skill_book_node.gd` · `test_skill_screen_apply.gd` 는 스크립트 이름이라 유지) |
| `art/ui/active_skill/` 참조 | 없음 (HUD 가 `SkillPanel.icon_path` 사용) |
| UID | 샘플 확인: `icons/node01` = `uid://2xtlhvb4fakw` (이동 전과 동일), `states/empty`, `panels/background`, `buttons/action`, `source/...` 모두 새 `source_file` 로 갱신 |
| `godot --import` | 성공 (exit 0, 오류 0) |
| `.import` 추적 | `.gitignore` 대상이라 추적되지 않는 파일이 많음. 전수 UID 비교는 불가, 디스크 파일 이동으로 보존 |

## 4. 27종 ID별 최종 경로와 화면 적용

모든 스킬 그림은 `SkillPanel.icon_path(id)` 한 곳에서 나온다. 도감 · 스킬트리는 27종 모두 적용, HUD 는 액티브 5종만 (패시브는 HUD 대상 아님 = 해당 없음).

| 스킬 ID | 최종 경로 (`art/ui/skill/`) | 도감 | 스킬트리 | HUD |
|---|---|---|---|---|
| sp_gain | icons/node00.png | ✓ | ✓ | 해당 없음 (패시브) |
| speed | icons/node01.png | ✓ | ✓ | 해당 없음 |
| dash | icons/node07.png | ✓ | ✓ | ✓ (액티브) |
| pickup_skill | icons/node03.png | ✓ | ✓ | 해당 없음 |
| find_same | icons/node05.png | ✓ | ✓ | ✓ (액티브) |
| quest_mark | icons/node02.png | ✓ | ✓ | 해당 없음 |
| light_step | icons/node06.png | ✓ | ✓ | 해당 없음 |
| swift_delivery | icons/node04.png | ✓ | ✓ | 해당 없음 |
| fail_limit | icons/node11.png | ✓ | ✓ | 해당 없음 |
| time_bonus | icons/node09.png | ✓ | ✓ | 해당 없음 |
| floor_skill | icons/node08.png | ✓ | ✓ | 해당 없음 |
| sleep_time | icons/icon_sleep_time.png | ✓ | ✓ | 해당 없음 |
| boss_time | icons/node13.png | ✓ | ✓ | 해당 없음 |
| guard | icons/node14.png | ✓ | ✓ | 해당 없음 |
| time_stop | icons/icon_time_stop.png | ✓ | ✓ | ✓ (액티브, 전용 그림) |
| bag_skill | icons/node15.png | ✓ | ✓ | 해당 없음 |
| shelf_skill | icons/node16.png | ✓ | ✓ | 해당 없음 |
| slot_skill | icons/node19.png | ✓ | ✓ | 해당 없음 |
| sort_master | icons/node21.png | ✓ | ✓ | 해당 없음 |
| auto_sort | icons/node17.png | ✓ | ✓ | ✓ (액티브) |
| auto_sort_cd | icons/icon_auto_sort_cd.png | ✓ | ✓ | 해당 없음 |
| temp_store | icons/node18.png | ✓ | ✓ | 해당 없음 |
| auto_pick | icons/node23.png | ✓ | ✓ | ✓ (액티브) |
| auto_pick_count | icons/node24.png | ✓ | ✓ | 해당 없음 |
| auto_pick_cd | icons/node22.png | ✓ | ✓ | 해당 없음 |
| sell_auto | icons/node25.png | ✓ | ✓ | 해당 없음 |
| reroll_free | icons/node26.png | ✓ | ✓ | 해당 없음 |

- 27종 모두 파일 존재 (정적 확인). 노드 번호 충돌 없음 (24개 고유 번호 + 특수 3종).
- 증강 카드 fallback (`augment_offer_card.gd`): `ICONS` 가 스킬 ID 를 가리키고 `SkillPanel.icon_path` 로 해석. 증강 그림 42종은 모두 존재해 fallback 은 현재 미사용 (R02 상태 유지).

## 5. 변경 파일 · 실기 검증 · 증빙

### 5.1 코드 변경

| 파일 | 변경 |
|---|---|
| `scripts/ui/skill_panel.gd` | 경로 상수를 `ART`, `ICON_DIR`, `STATE_DIR`, `PANEL_DIR`, `BUTTON_DIR` 로 정리. `icon_path` 공급원 유지 |
| `scripts/ui/codex_panel.gd` | `_png` 가 `SkillPanel.icon_path` 사용 (R02 상태 유지) |
| `scripts/ui/active_skill_slot.gd` | 구형 `ICON_PATHS` (`art/ui/active_skill`) 제거, `SkillPanel.icon_path(kind)` 사용. 모르는 종류는 대시 |
| `scripts/ui/active_skill_bar.gd` | `time_stop` 의 아이콘 키를 `dash` → `time_stop` (전용 그림). 활성화 · 쿨타임 로직 불변 |
| `art/ui/skill/prompt.md`, `ART_INDEX.md`, 기획서 (HUD 아이콘 문장 2곳) | 현행 경로 갱신 |

### 5.2 자동 테스트 (DEF-05 격리 래퍼 `tools/isolated_run.sh`)

| 대상 | 결과 |
|---|---|
| 전체 회귀 `tests/run_tests.gd`, 제품 SHA `cb62a60` | **통과 `tests=659 failed=0`, 종료 0, SCRIPT ERROR 없음** |
| 재사용 여부 | 재사용 없음. 제품 SHA 기준 새로 실행 |

### 5.3 실기 화면 검증 (Xvfb + llvmpipe, 실제 Godot 렌더링, 가짜 합성 없음)

테스트 프로필은 메모리 상태만 구성했고 디스크 저장은 하지 않았다 (격리 래퍼 안). 해금 정책 · 수치는 바꾸지 않았다.

| 화면 | 캡처 (증빙 ZIP `after/`) | 확인 내용 |
|---|---|---|
| 도감 스킬 탭 | `A_codex_skill_scroll0.png` (+1, +2) | 27칸 전체, 획득 10 · 미획득 `?`, 아이콘 잘림 없음. 27칸이 한 화면에 들어가 스크롤 없음 (3장 해시 동일) |
| 도감 상세 (획득) | `A_codex_detail_speed.png` | 이름 · 설명 · 레벨 표시 |
| 도감 상세 (미획득) | `A_codex_detail_bag_skill.png` | `???`, "아직 발견하지 못했어요", 공개 정책 유지 |
| 스킬트리 전체 | `C_tree_full_before.png`, `C_tree_full_after.png` | 27노드 아이콘, 습득 · 잠금 상태, SP 표시 |
| 스킬트리 상세 · 구매 전 | `C_tree_detail_before_sp_gain.png` | sp_gain Lv1, 다음 레벨 비용 |
| 스킬트리 상세 · 구매 후 | `C_tree_detail_after_sp_gain.png` | sp_gain Lv2, SP 300 → 296 반영 |
| 인게임 HUD (보관실 우측 하단) | `B_hud_ready.png` | 액티브 5종 칸 (사용 가능) |
| HUD 쿨타임 (dash 사용 직후) | `B_hud_dash_cooldown.png` | 흑백 + 남은 초 (4.55 / 5.0) |
| HUD 쿨타임 (find_same 사용 직후) | `B_hud_find_same_cooldown.png` | 쿨타임 표시 |

- 동일 스킬 ID 의 아이콘 대조: 도감 `find_same` 과 HUD `find_same` 은 같은 돋보기 그림 (node05). 스킬트리 노드도 같은 그림.
- 비교 기준 (master `39a0b3c`) 캡처: 증빙 ZIP `before/`. HUD 아이콘이 구형 `active_skill` 그림에서 스킬북 그림으로, time_stop 이 대시 임시 그림에서 전용 그림으로 바뀐 것을 확인.

### 5.4 증빙 제출

- `CODEX-01-R03_Visual_Evidence.zip` (원본 PNG 21장 + 캡처 로그 2개 + README). 첨부로 제출.
- 저장소에는 증빙을 커밋하지 않음.

## 6. push · 병합 · 충돌

| 항목 | 결과 |
|---|---|
| 충돌 | master (`39a0b3c`) 와 충돌 없음. 작업 브랜치는 `claude/codex-01-r02` 를 포함 |
| 버전 | master 0.19.3 → R02 0.19.4 → R03 0.19.5. 작업 브랜치 기준 중복 없음 |
| 타 부서 변경 | 덮어쓰지 않음. 다른 팀 자산 (`art/ui/active_skill`, `magic_icon` 등) 미변경 |
| 강제 push | 없음 |
| 병합 | 아래 결과 참조 |

## 7. 미검증 · 잔여 위험

| 번호 | 항목 | 상태 |
|---|---|---|
| R1 | HUD 맨 왼쪽 (대시) 칸이 장식 울타리에 가려짐 | 기존 배치 결함 (master 캡처에도 동일). 범위 밖, 보고만 |
| R2 | 실제 던전 진행 중 액티브 사용 (던전 루프 안) | 미검증. 보관실 화면에서 사용 · 쿨타임 확인만 함 |
| R3 | 스킬트리 스크롤 구간 | 트리가 한 화면 (스크롤 없음) 으로 캡처. 별도 스크롤 구간 없음 |
| R4 | 실기 기기 (모바일 · 회사 PC) 해상도 | 미검증. 회사 PC 검증은 발행하지 않음 |
| R5 | `selected`, `max`, `node10/12/20`, `active_skill` 4종 | 미사용 보존. 설백 · 팀장 판단 |
