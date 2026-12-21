# ART-CLEANUP-01 STEP 04 결과 보고서 — 경로 이동 · 참조 갱신

- 작성일: 2026-12-21
- 기준: `origin/master` `62f27d63` (0.25.5) → STEP 03 `ecdf90dd` → STEP 04 `adc52cab`
- 브랜치: `claude/art-cleanup-01-step04` (master 미병합, 버전 미상승)
- 적용 기준: 중앙 결정 (STEP 01 지시서 4절 구조, 소문자 snake_case)

## 1. 결과 요약

| 항목 | 결과 |
|---|---|
| 이동 | 245개 (`art/` → `assets/art/` 241, `art_source/` 4) |
| 이름 변경 (소문자화) | 57개 (`ui/codex` 15, `icons/augment` 42) |
| 삭제 | `art/shelf/License.txt` (직접 제작물, 라이선스 없음) |
| 참조 갱신 | 코드 · 씬 · 데이터 · 테스트 · 도구 107개 파일 |
| `art/` 폴더 | 제거됨 (빈 폴더 없음) |
| 자동 테스트 | 897건 중 실패 1건 → 테스트 기대값 갱신 후 해당 묶음 77건 통과 |

## 2. 새 구조

```text
assets/art/
  characters/keeper/player/   # 구 art/cat_player (walk · dash · magic)
  characters/keeper/guide/    # 구 art/cat_guide (guide.png, tutorial/g01~g08)
  environment/floor/          # 구 art/floor (room · delivery_zone · License.txt)
  environment/shelf/          # 구 art/shelf (source/ 본체 · r02 오버레이)
  items/                      # 구 art/items
  icons/augment/              # 구 art/ui/augment_v22/icons (소문자화)
  icons/skill/                # 구 art/ui/skill/icons
  icons/magic/                # 구 art/ui/magic_icon
  ui/                         # 구 art/ui 나머지 (augment · codex · settings · skill · tutorial · dungeon_bar · menu_button)
  ui/main_menu/               # 구 art/main_menu
  illustrations/ending/       # 구 art/ending (epilogue 포함)
  illustrations/prologue/     # 구 art/prologue
art_source/                   # 게임 제외 (.gdignore)
  ui/main_menu/source/        # main_bg_provided.png
  ui/settings/                # source_sheet_v1 · v2
  ui/skill/source/            # skill_sheet_provided.png
```

| 분류 | 파일 수 |
|---|---|
| characters | 25 |
| environment | 15 |
| icons | 77 |
| illustrations | 48 |
| items | 3 |
| ui | 73 |
| art_source (보관) | 4 |
| **합계** | **245** |

monsters · effects 는 해당 파일이 없어 폴더를 만들지 않음.

## 3. 코드 변경 (경로 외)

| 파일 | 변경 | 이유 |
|---|---|---|
| `scripts/ui/skill_panel.gd` | `ICON_DIR` 를 `res://assets/art/icons/skill/` 로 분리 | 아이콘이 `ui/skill` 밖으로 이동 |
| `scripts/ui/augment_offer_card.gd` | `ICON_DIR + id.to_lower()` | 증강 아이콘 소문자화 |
| `scripts/ui/codex_panel.gd` | `key.to_lower()` | 도감 엔딩 아이콘 소문자화 |
| `scripts/ui_dungeon/fragment_grant_panel.gd` | `id.to_lower()` | 같은 아이콘 폴더 사용 |
| `tests/integration/test_augment_v22_card_b.gd` | 기대 경로를 `id.to_lower()` 로 | 동작은 같고 파일명만 바뀜 |
| `.gitignore` | `assets` 규칙 제거 | 새 자산 폴더가 무시되는 문제 (codex 생성물용 규칙, 현재 해당 파일 없음) |
| `aidlc-docs/code-map.md` | 경로 2줄 갱신 | 코드 지도 규칙 |

## 4. 검증

| 검증 | 결과 |
|---|---|
| 코드 · 데이터의 `res://` 아트 경로 존재 확인 (382개 파일) | 누락 0. 남은 7건은 포맷 문자열 (`%s`, `%02d`) 과 테스트용 의도적 없는 경로 |
| `res://art/` 잔존 참조 (코드 · 데이터) | 0 (문서 · 이력에만 남음) |
| Godot `--import` | 오류 0 |
| 전체 자동 테스트 (`isolated_run.sh`) | 897건, 실패 1 (`test_augment_v22_card_b` 경로 기대값) → 수정 후 augment 묶음 77건 통과, 스크립트 오류 0 |
| 실기 화면 확인 | 미검증 (DISPLAY 없음) |

## 5. 남은 것 · 확인 필요

| 항목 | 내용 |
|---|---|
| 수정 후 전체 재실행 | 미실행. 실패 1건 수정 뒤 augment 묶음만 재확인 |
| 문서의 옛 경로 | `docs/ART_INDEX.md`, `PROJECT_CONTROL.md`, 기획서, `aidlc-docs` 이력은 `art/` 경로 그대로 (이력 보존) |
| `.import` · `.uid` 추적 정책 | 미결정. 추적 중인 `.import` 13개는 함께 이동 |
| 기획서와 코드 불일치 | 기획서는 벽 그림 (`wall_*.png`) 사용으로 적혀 있으나 코드는 쓰지 않음 (STEP 03 에서 삭제) |
| master 병합 | STEP 05 (재임포트 · 전체 회귀 · 실기 · 독립 QA) 와 STEP 06 승인 후 |
| 원격 브랜치 | `claude/peaceful-mayer-fccer9` 삭제 실패 상태 그대로 |
