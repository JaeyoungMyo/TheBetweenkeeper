# ART-CLEANUP-01 STEP 01 조사 보고서 (조사 전용)

- 작성일: 2026-12-21
- 기준: `origin/master` `62f27d63` (버전 0.25.5)
- 작업 브랜치: `claude/art-cleanup-01-step01` (master 미반영)
- 범위: 조사만 수행. 제품 파일 삭제 · 이동 · 이름 변경 · 버전 상승 · master 병합 · 강제 push 없음
- 산출물: `ART-CLEANUP-01_inventory.csv` (전체 528개 이미지), `ART-CLEANUP-01_path_mapping.csv` (이동 제안 182개)

## 1. 기준 상태와 착수 전 확인

| 항목 | 상태 |
|---|---|
| 로컬 변경 | 없음 (`git status` 깨끗함) |
| 이전 작업 | 아트 삭제 커밋 2개(`d4c938f`, `46d8e31`)를 master에서 되돌린 상태 (`62f27d63`). 그래서 `art/main_bg/`, `art/cat_guide/source/`, `art/shelf/License.txt`가 다시 존재 |
| 작업 브랜치 | 원격 `claude/peaceful-mayer-fccer9`는 삭제 실패로 남아 있음. 이 조사는 별도 브랜치에서 진행 |
| 기획서 · 라이선스 기록 | `art/floor/License.txt`, `art/shelf/License.txt` 확인. 선반 라이선스는 제작자 본인 작업이라는 확인이 있었음 |

## 2. 현행 구조와 집계

추적 파일 기준 (이미지 = png · jpg · webp · svg · gif). 용량은 파일 바이트 합.

| 영역 | 이미지 수 | 용량 | 비고 |
|---|---|---|---|
| `art/` | 294 | 154.6 MB | png만 집계 (`art/` 전체 추적 파일 313개) |
| `art_source/` | 6 | 10.6 MB | `.gdignore`로 게임 제외된 원본 |
| `docs/` | 24 | 22.2 MB | 설계 삽화 · 증빙 |
| `aidlc-docs/` | 73 | 25.7 MB | 작업 증빙 |
| `screenshots/` | 131 | 78.0 MB | 검수 캡처 · 증빙 |
| **합계** | **528** | **291.1 MB** | |

`art/` 하위 주요 폴더 (파일 수): `ui/augment_v22`(42 icons + 8), `ui/skill`(50), `ui/settings`(41), `ending`(41, 82.4 MB), `cat_player`(16), `ui/codex_ending`(15).

## 3. 분류 집계 (art/ 294장)

| 분류 | 수 | 용량 | 기준 |
|---|---|---|---|
| KEEP | 93 | 115.9 MB | 코드 · 씬 · 데이터의 `res://` 경로 또는 파일명 정적 참조 확인 (`icon_*` 3장 포함) |
| KEEP-DYN | 144 | 26.4 MB | 동적 경로 조합으로 로드 (아래 4절). 코드를 읽어 확인 |
| DELETE-CANDIDATE | 53 | 5.78 MB | 정적 · 스템 · 동적 경로 모두 미발견 또는 로드 목록에 없음 |
| ARCHIVE-CANDIDATE | 4 | 6.53 MB | 원본 제공 시트 (런타임 참조 0). 삭제보다 보관 권장 |
| REVIEW | 0 | - | 모든 항목 판정 완료 |

`art_source/` 6장은 `.gdignore`로 제외된 원본 시트 (ARCHIVE-CANDIDATE, 10.6 MB).

**DELETE-CANDIDATE 53장 세부**

| 폴더 | 수 | 용량 | 근거 |
|---|---|---|---|
| `art/ui/settings/` | 30 | 0.33 MB | 설정 UI는 `dirty_dot`, `slider_grabber*`, `scroll_*`만 로드. checkbox · dropdown · icon · key_cap · lock · radio · tab · slider_fill/track · settings_panel_bg · scrollbar_vertical 미사용 |
| `art/ui/skill/states/` | 8 | 0.20 MB | 상태 로드는 `empty`, `filled`, `learned`, `available`, `locked`만 |
| `art/ui/skill/panels/` | 3 | 0.29 MB | 판 로드는 `background`, `category`, `title`만 |
| `art/floor/` · `art/floor/room/` | 6 | 0.004 MB | `storage_floor`는 `floor_b02_wood` 사용. `wall_*` 로드 코드 없음 (`storage_room.gd:311` 주석만 있음) |
| `art/ui/title_logo.png` | 1 | 1.66 MB | 로고는 `logo/logo_%s`만 로드 |
| `art/ui/tutorial/request_panel.png` | 1 | 0.001 MB | 참조 0 |
| `art/main_bg/main_bg.png` | 1 | 1.22 MB | 메인 메뉴는 `art/main_menu/background/main_bg.png` 사용 |
| `art/main_bg/source/placeholder_procedural.png` | 1 | 0.02 MB | 절차 생성 플레이스홀더 |
| `art/cat_guide/source/` (`guide_ref`, `guide_green_ref`) | 2 | 2.10 MB | 가이드 그림 제작 원본. 런타임 참조 0 |

**ARCHIVE-CANDIDATE 4장**: `art/main_bg/source/main_bg_provided.png`(2.0 MB), `art/ui/settings/source_sheet_v1.png`(1.6 MB), `source_sheet_v2.png`(1.2 MB), `art/ui/skill/source/skill_sheet_provided.png`(1.8 MB).

**중복**
- `art/` 안 동일 해시 파일: 없음.
- `aidlc-docs/reports/`와 `screenshots`의 동일 해시 쌍 4그룹 9장 (`DEBUG-DUNGEON-01` 3장, `PLAY-FIX-01-P05-01/02` 3쌍). 문서 증빙이므로 삭제 대상 아님, 참고용.
- 시각적 유사 후보: `art/main_bg/main_bg.png` vs `art/main_menu/background/main_bg.png` (해시 다름, 이름만 같음). 두 파일은 별도로 취급.

## 4. 참조 조사 방법과 동적 로드 확인

| 로드 방식 | 해당 폴더 | 확인 결과 |
|---|---|---|
| `"%02d"` 포맷 | `ui/dungeon_bar/bar_01~10` | `dungeon_progress_bar.gd` THEME_PATH로 10장 모두 사용 |
| ID 키 조회 | `ui/augment_v22/icons/*` (42장), `ui/codex_ending/*` (15장), `ui/magic_icon/*` | 증강 ID · 도감 키 · 효과 맵으로 사용. 전부 코드 데이터와 대응 확인 |
| 문자열 조합 | `ui/skill/icons/node*`, `states/`, `panels/`, `buttons/` | `skill_panel.gd`의 `STATE_DIR`, `PANEL_DIR`, `BUTTON_DIR`, `icon_path()`. `ICON_FILES`의 `icon_time_stop` · `icon_sleep_time` · `icon_auto_sort_cd`는 우선 사용 |
| 문자열 조합 | `ui/menu_button/*` | `ui_style.gd`가 `menu_button/%s.png` (normal · focus · disabled) |
| 문자열 조합 | `main_menu/*`, `ui/settings/*` 일부 | `main_menu.gd`의 `ART + path`, `settings_panel.gd`의 `ART + 이름`, `key_scroll_bar.gd`의 `DIR + 이름` |
| 디렉터리 · 시퀀스 | `cat_player/walk`, `dash`, `magic` | `player_controller.gd`가 폴더 경로와 프레임 이름으로 로드 |
| 데이터 참조 | `ending/`, `prologue/`, `items/` | `data/endings/playback.json`, `data/prologue/timeline.json`, `data/items/*.tres` |

검색 범위: 코드 · 씬 · 리소스 · JSON · CSV · 테스트 · 도구 (`git ls-files` 기준). 문서(`docs/`, `aidlc-docs/`)와 `screenshots/`는 참조 판단에서 제외.

## 5. 현행 구조 문제점

1. **.gitignore와 추적 파일 충돌**: `.gitignore`는 `*.import`, `*.uid`를 제외하지만 `.import` 14개, `.uid` 229개가 추적 중. 정책 결정 필요.
2. **삭제 이력 되돌림**: master에 아트 삭제 커밋 2개를 되돌린 상태라 삭제 대상 일부가 다시 존재. 조사 기준이 현재 master라 DELETE 목록에 포함.
3. **주석 · 문서 stale**: `storage_room.gd:311`(벽 타일 주석), `docs/ART_INDEX.md`(shelf License · 구형 시트 설명), `PROJECT_CONTROL.md` 138행(`art/main_bg/main_bg.png` 기준 원화), `art/shelf/source/README_SHELF-01-02.md`(구형 설명).
4. **이름 혼동**: `art/main_bg/`(삭제 후보)과 `art/main_menu/background/`(사용 중)에 같은 `main_bg` 이름.
5. **대문자 파일명**: `ui/codex_ending/*.png` 15장(`EPI`, `F01`, `N00` 등), `ui/augment_v22/icons/*.png` 42장(`A01`, `R07` 등). 규칙상 소문자 snake_case로 바꿀 후보. 단 ID 키와 연결돼 있어 변경 시 코드 맵 갱신 필수.
6. **라이선스 기록**: `art/floor/License.txt`, `art/shelf/License.txt`. 제작자 직접 작업으로 확인된 선반 라이선스는 정리 대상. 바닥 라이선스는 확인 필요.

## 6. 제안 디렉터리 구조 (검토용, 강제 적용 안 함)

```text
art/
  characters/keeper/        # cat_player/ → player/, cat_guide/ → guide/
  environment/              # floor/, shelf/ (room · 벽 · 선반)
  items/                    # 현행 유지
  ui/
    main_menu/              # main_menu/
    skill/                  # 현행 유지
    settings/               # 현행 유지 (삭제 후 정리)
    augment/                # augment_v22/ 이름 정리 (내용 변경 없음)
    codex/                  # codex_ending/ 이름 정리
    magic/                  # magic_icon/
    dungeon/                # dungeon_bar/
    tutorial/               # 현행 유지
  illustrations/
    ending/                 # ending/
    prologue/               # prologue/
    background/             # main_bg 계열 (삭제 후 정리)
  source/                   # 원본 시트 · 제공본 (ARCHIVE 대상 모음)
art_source/                 # 현행 유지 (.gdignore)
```

- 현행 구조가 대체로 합리적이라 계층 추가는 최소화. `characters/`, `environment/`, `illustrations/`는 기존 폴더를 묶는 수준.
- 빈 폴더 생성 없음 (이동 후 빈 폴더만 정리).
- 파일별 매핑 182건은 `ART-CLEANUP-01_path_mapping.csv`에 있음. 구분 칸은 모두 "이동(폴더)"이며 파일명 변경 제안은 **없음** (대문자 이름 정리는 별도 승인 항목).

## 7. 집계 요약 (삭제 · 이동 · 이름 변경 분리)

| 구분 | 파일 수 | 용량 | 비고 |
|---|---|---|---|
| 삭제 후보 | 53 | 5.78 MB | DELETE-CANDIDATE. `.import`가 같이 있으면 함께 삭제 (STEP 03) |
| 보관 후보 | 4 + 6 | 17.1 MB (art 6.5 + art_source 10.6) | ARCHIVE (art 4장 + art_source 6장) |
| 이동 후보 | 182 | 141.1 MB | 폴더 이동만. 참조 갱신 필요 |
| 이름 변경 후보 | 57 | 3.3 MB | 대문자 이름 (`codex_ending` 15 · `augment_v22/icons` 42). 별도 승인 항목 |

- 중복 집계 기준: 삭제 · 이동 · 보관은 한 파일에 하나씩만 집계. 이동과 이름 변경이 겹치는 파일은 이름 변경에서 한 번 더 세지 않음 (이동 182장 중 대문자 57장 포함 여부는 STEP 02에서 확정).
- 예상 절감: 삭제 5.78 MB (보관 17.1 MB는 저장소 밖 보관 시 추가 절감).

## 8. 위험 요소

| 위험 | 대응 |
|---|---|
| 동적 경로 누락 | 15개 동적 로드 방식 확인. 실행 시에만 드러나는 경로는 STEP 05 실기 검증 필요 |
| `.uid`/`.import` 불일치 | 정책 결정 후 이동 · 삭제 |
| 원본 보관 실패 | 원본 시트를 삭제 전 별도 보관 |
| 주석 · 문서 오래됨 | STEP 03과 함께 정리 |

## 9. 검증 한계 (미확인)

- Godot 실행이 아닌 정적 분석. 엔딩 · 에필로그 · 디버그 화면은 실행으로 확인하지 않음.
- 데이터 JSON 안의 경로 조합은 정적 검색으로 확인한 범위만 기록.
- 라이선스 실제 내용은 읽지 않음 (존재 여부만 확인).
- 미확인 항목은 추측으로 채우지 않았음.

## 10. 승인 요청 사항

1. 삭제 후보 53장과 `.import` 삭제 여부 (STEP 03 승인 대상)
2. 보관 후보 4장 (art) · 6장 (art_source) 보관 방식 (별도 폴더 이동 vs 저장소 밖)
3. 제안 디렉터리 구조 채택 여부 (6절)
4. 대문자 파일명 소문자 변경 여부 (57장, ID 연결 갱신 필요)
5. `.gitignore`의 `*.import` · `*.uid` 추적 정책 결정
6. 선반 라이선스 · 바닥 라이선스 기록 처리

STEP 02 이후 작업은 승인 전 착수하지 않음.
