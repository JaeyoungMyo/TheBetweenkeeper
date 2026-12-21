# ART-CLEANUP-01 STEP 05-R01 결과 보고서

작성일: 2026-12-21 · 작업 브랜치: `claude/art-cleanup-01-step04` · 상태: **중앙 검토 대기** (master 병합 없음)

## 1. 기준 SHA

| 구분 | SHA | 내용 |
|---|---|---|
| 시작 기준 (STEP05 완료) | `918ae433` | 지시서 시작 시점 HEAD |
| 구현 커밋 | `f5a6bec4` | R01-01~04 구현 (art_source 삭제, .gdignore, shelf/sprites 이동, 참조 갱신) |
| master 합류 (merge, 병합 아님) | `ec3d9608` | origin/master 를 작업 브랜치로 받아옴 (14개 파일, 아트 충돌 없음) |
| 문서 · uid 커밋 | `093bf058` | ART_INDEX 현행화, master 테스트 `.uid` 공유 |
| 보고서 커밋 | 본 파일을 담은 커밋 (SHA 는 최종 메시지에 기재) | 이 문서 |

- 버전 변경 없음 (`project.godot` 그대로). master 병합 · 강제 push · 원격 브랜치 삭제 없음.

## 2. R01 항목별 결과

| ID | 항목 | 결과 |
|---|---|---|
| R01-01 | `art_source/` 전체 삭제 | 완료. 10개 원본 + `.gdignore` 삭제. 복구 SHA · 경로는 4절 |
| R01-02 | `aidlc-docs/`, `docs/`, `screenshots/` 에 `.gdignore` | 완료. 파일 삭제 없음, Git 추적 유지. PCK 제외 확인 (12절) |
| R01-03 | `overlay_A~F.png` → `overlay_a~f.png` | 완료. 임시 이름 경유, 이미지 내용 동일 (`.import` 와 `.ctex` 도 갱신) |
| R01-04 | `shelf/source/` → `shelf/sprites/` | 완료. preload · ART_INDEX 갱신. 과거 보고서는 미수정 |
| R01-05 | 최초 import 파싱 오류 | **수정하지 않음**. 별도 인계 (14절) |
| R01-06 | `.import` · `.uid` 정책 | 완료. uid 재발급 0건, 중복 0건 (7절) |
| R01-07 | PCK 전후 비교 | 완료. 43.46% 감소 (11절) |
| R01-08 | 회귀 · 이미지 · 화면 비교 | 회귀 898/0 · 이미지 493/0 · 화면 20쌍 중 19쌍 동일 + 1쌍 재캡처로 확인 (8~10절). PC실기 **미실행** (13절) |

## 3. 삭제 파일 목록

| 경로 | 비고 |
|---|---|
| `art_source/floor/delivery_zone/source/closed_provided.png` | Git 추적 파일 |
| `art_source/floor/delivery_zone/source/open_provided.png` | Git 추적 파일 |
| `art_source/floor/room/source/ref_floor_sheet.png` | Git 추적 파일 |
| `art_source/floor/room/source/ref_isometric_sheet.png` | Git 추적 파일 |
| `art_source/ui/dungeon_bar/source/dungeon_bars_sheet.png` | Git 추적 파일 |
| `art_source/ui/main_menu/source/main_bg_provided.png` | Git 추적 파일 |
| `art_source/ui/menu_button/source/buttons_provided.png` | Git 추적 파일 |
| `art_source/ui/settings/source_sheet_v1.png` | Git 추적 파일 |
| `art_source/ui/settings/source_sheet_v2.png` | Git 추적 파일 |
| `art_source/ui/skill/source/skill_sheet_provided.png` | Git 추적 파일 |
| `art_source/.gdignore` | 빈 파일 |
| `art/` 하위 `.import` 267개 | Git 미추적 잔여물 (PNG 없음, 고아 메타데이터). 작업 폴더에서만 삭제. 백업: `scratchpad/bk/orphan_art_import.tar` (440,320 B) |

## 4. 원본별 복구 SHA · 경로

복구 명령: `git restore --source=<SHA> -- <당시 경로>`. 각 항목은 복구 커밋의 해시가 삭제 전 파일과 일치함을 확인했다 (SHA-256 앞 8자리 표기).

| 삭제 전 경로 | 크기 (B) | SHA-256 | 복구 커밋 | 당시 경로 |
|---|---|---|---|---|
| `art_source/floor/delivery_zone/source/closed_provided.png` | 2,009,409 | 3cd067e0… | `36fa36dd` | 동일 |
| `art_source/floor/delivery_zone/source/open_provided.png` | 1,575,151 | c68d575e… | `36fa36dd` | 동일 |
| `art_source/floor/room/source/ref_floor_sheet.png` | 2,035,792 | d078e353… | `36fa36dd` | 동일 |
| `art_source/floor/room/source/ref_isometric_sheet.png` | 1,765,840 | bd036cf9… | `36fa36dd` | 동일 |
| `art_source/ui/dungeon_bar/source/dungeon_bars_sheet.png` | 1,689,016 | 0cd3d137… | `36fa36dd` | 동일 |
| `art_source/ui/main_menu/source/main_bg_provided.png` | 2,011,916 | 5b810f8c… | `04b44c26` | `art/main_bg/source/main_bg_provided.png` |
| `art_source/ui/menu_button/source/buttons_provided.png` | 1,482,380 | 991dec79… | `36fa36dd` | 동일 |
| `art_source/ui/settings/source_sheet_v1.png` | 1,583,292 | 8ed0ad6b… | `f58d03e2` | `art/ui/settings/source_sheet_v1.png` |
| `art_source/ui/settings/source_sheet_v2.png` | 1,160,461 | 78fbdbfa… | `1d064a92` | `art/ui/settings/source_sheet_v2.png` |
| `art_source/ui/skill/source/skill_sheet_provided.png` | 1,775,629 | 2f45c7be… | `cb62a609` | `art/ui/skill/source/skill_sheet_provided.png` |
| `art_source/.gdignore` | 0 | — | `36fa36dd` | 동일 |

- `36fa36dd`: "아트 원본 12개 art_source/ 분리 (ART-R04~06)". `master` 의 조상 커밋.
- 삭제 보류 조건 (활성 참조 · 복구 불가) 해당 없음. 게임 · 도구 코드의 `res://art_source` 참조 0건 (문서 주석만 존재).

## 5. 디렉터리 구조 전 / 후

| 위치 | 전 (918ae433) | 후 (093bf058) |
|---|---|---|
| `art_source/` | 원본 10개 + `.gdignore` | 없음 |
| `assets/art/environment/shelf/source/` | 선반 본체 · 오버레이 (`overlay_A~F.png`) | 없음 |
| `assets/art/environment/shelf/sprites/` | 없음 | 선반 본체 · 오버레이 (`overlay_a~f.png`), README · r02 · layout.json |
| `aidlc-docs/`, `docs/`, `screenshots/` | 파일 있음 | 파일 그대로 + `.gdignore` (빈 파일) |
| `art/` (작업 폴더) | `.import` 267개 잔여물 | 없음 |

## 6. 변경 파일 · 참조 갱신

| 파일 | 변경 내용 |
|---|---|
| `scripts/storage/storage_facility.gd` | preload 14줄 경로 `shelf/source/` → `shelf/sprites/`, 오버레이 `overlay_[a-f].png` (소문자). 주석 경로 갱신. 로직 변경 없음 |
| `assets/art/environment/shelf/sprites/*.import` (7개) | `source_file`, `dest_files`, `path` 만 변경. uid 와 import 옵션 (선반 `mipmaps/generate=true` 포함) 은 그대로 |
| `.gitignore` | `art_source` 관련 규칙 제거 (폴더 삭제됨) |
| `docs/ART_INDEX.md` | 현행 경로 · 개발 자료 제외 기준 반영. 2절 · 2-1절 (이동 기록) 은 당시 경로 유지 |
| `aidlc-docs/.gdignore`, `docs/.gdignore`, `screenshots/.gdignore` | 신규 (빈 파일) |
| `tests/integration/test_settle_failure_flow.gd.uid` | master 에 있는 테스트의 uid 가 누락돼 있어 공유 대상으로 추가 (`093bf058`) |

- `shelf/sprites/layout.json` 의 `source_crop` 키는 데이터 필드 이름이라 변경하지 않음.
- 과거 보고서 · `aidlc-docs/audit.md` · 변경 기록의 구 경로는 수정하지 않음 (지시서 제약).
- 기획서 · code-map · PROJECT_CONTROL · TEST.md 의 활성 참조는 grep 결과 0건.

## 7. Import · UID 결과

| 점검 | 결과 |
|---|---|
| 추적 `.import` 수 (전 / 후) | 256 / 256 |
| 이동한 shelf `.import` 7개 uid | 전후 동일 (7/7) |
| 신규 uid 발급 | 0건 |
| `.import` 와 `.uid` 간 uid 중복 | 0건 |
| 클린 재 import (`w_final`, `w_base`) 후 변경 파일 | 폰트 `.import` 2개만 차이. 내용은 CR 제거 시 동일 (줄바꿈 차이, 양쪽 상태 모두 기존 현상) |
| 재 import 후 불필요한 diff | 위 폰트 2개 외 없음. 폰트 2개는 커밋하지 않음 |

## 8. 전체 회귀

| 항목 | 결과 |
|---|---|
| 실행 | `tools\isolated_run.cmd -s res://tests/run_tests.gd` (작업 기준 `ec3d9608` + 미추적 uid) |
| 요약 | `PBT seed=20261124 tests=898 failed=0` |
| `SCRIPT ERROR` | 0건 |
| 기준 대비 수 변화 | 897 → 898 (+1). master 에서 합류한 `tests/integration/test_settle_failure_flow.gd` 의 테스트 1개 |
| 프로세스 종료 코드 | 이 실행에서 수집하지 않음 (로그의 엔진 종료 메시지만 확인) |
| 참고 | 음수 테스트의 `ERROR:` 엔진 로그 (JSON 파싱 실패 등) 는 기존 동작 |

- `093bf058` 은 코드 변경이 없고 문서와 uid 만 추가하므로 테스트 결과는 그대로 유효.

## 9. 이미지 로딩 검증

| 항목 | 결과 |
|---|---|
| 검사 수 | 493 |
| 실패 | 0 |
| 대상 | 선반 본체 · 오버레이 a~f, 증강 42, 도감 15, 스킬 27, 마법 아이콘, 플레이어 모션, 아이템 77, 프롤로그, 엔딩 · 에필로그, `assets/art` PNG 전수 (237) |
| 참고 | 첫 실행의 거짓 양성 3건은 검사 목록 오류 (삭제된 `states/max.png`, `states/selected.png` 포함, playback.json 설명문의 `<…>` 자리표시자). 목록을 고친 뒤 재실행 |

## 10. 화면 캡처 비교 (10 화면 × 2 해상도 × 2 상태)

| 화면 | 1280×720 | 1536×864 |
|---|---|---|
| main_menu 제외 9화면 (settings, skill_book, codex, prologue, tutorial, game_storage, augment_card, ending_h01, ending_t00 등) | 9쌍 동일 (바이트 = 픽셀 동일) | 10쌍 동일 |
| main_menu (최초 캡처) | 최초 1회 base 와 차이 발견 (105,154 픽셀, 최대 채널 차 252) | 동일 |
| 재캡처 base ×2 | 두 번 모두 바이트 동일 | — |
| 재캡처 final ×1 | base 와 바이트 동일 | — |

- 결론: 최초 final 캡처 1장만 달랐고, 같은 조건으로 다시 찍으면 base 와 동일. 원인은 확정하지 못함 (추정: 캡처 시점에 작업 폴더의 다른 Godot 프로세스 부하). 재현되지 않았으므로 아트 변경에 의한 차이로 보지 않음. 위험 항목 15절에 기재.
- 캡처 방식: Windows 실제 창, `--windowed --fixed-fps 60`, 시드 20261221. Xvfb 는 사용하지 않음 (Windows 환경).

## 11. PCK 전 / 후 비교

| 항목 | 전 (918ae433) | 후 (작업 상태) | 차이 |
|---|---|---|---|
| PCK 크기 | 224,879,084 B | 127,150,792 B | −97,728,292 B |
| 감소율 | — | — | **−43.46%** |
| 항목 수 | 1,760 | 1,258 | −502 (제거 519, 추가 17) |

| 제외된 항목 | 개수 | 크기 (B) |
|---|---|---|
| `.godot/imported` (개발 문서 이미지 `.ctex`) | 246 | 98,813,008 |
| `aidlc-docs/` | 102 | 38,542 |
| `screenshots/` | 136 | 27,704 |
| `docs/` | 27 | 11,830 |
| `assets` (구 shelf/source 이름) | 8 | 2,913 |

| 추가된 항목 | 개수 | 비고 |
|---|---|---|
| `assets` (sprites) | 8 | 크기 동일 |
| `.godot/imported` (overlay a~f `.ctex`) | 7 | 이름 변경 |
| `tests` (master 테스트 `.gd` · `.uid`) | 2 | 3,451 B |

- 후 상태: `aidlc-docs/`, `docs/`, `screenshots/`, `art_source/`, `art/` 항목 0개. 개발 자료의 `.godot/imported` 0개. `assets` 파일 238개, 그중 ctex 237개.

## 12. 개발 자료 제외 결과

| 폴더 | PCK 항목 (후) | 제외 방식 |
|---|---|---|
| `art_source/` | 0 (폴더 삭제) | — |
| `aidlc-docs/` | 0 | `.gdignore` |
| `docs/` | 0 | `.gdignore` |
| `screenshots/` | 0 | `.gdignore` |
| `art/` (구 경로) | 0 | 작업 폴더 잔여물 삭제 |

## 13. PC 실기 · Q01~Q13 독립 QA 상태

| 항목 | 상태 |
|---|---|
| PC 실기 플레이 | **NOT RUN** (이 환경에서 사람이 수행해야 함) |
| Q01~Q13 독립 QA | **NOT RUN** |

## 14. 최초 import 오류 (R01-05, 별도 인계)

| 항목 | 내용 |
|---|---|
| 이번 작업에서 수정 | 없음 (지시서 제약) |
| Windows 클린 import 결과 | `SCRIPT ERROR` 0건 (base · final 양쪽, 클린 작업 트리 기준) |
| STEP05 (Linux) 기록 | 테스트 실행 중 `Preload file … has no resource loaders` 19건 |
| 구분 | 신규 (STEP05 Linux 기록) 와 기존 (이번 Windows 에서 재현 안 됨) 을 구분해 기록. 원인 · 재현 조건 미확정 |
| 조치 | 별도 후속 작업으로 인계. 원인 · 2차 import 결과 · 신규 · 기존 구분을 다음 작업에서 확인 |

## 15. 잔여 위험 · 중앙 승인 요청

| 구분 | 내용 |
|---|---|
| 위험 | 최초 캡처 1장의 차이 (재현 안 됨, 원인 미확정) |
| 위험 | 폰트 `.import` 2개의 CR 차이 (내용 동일, 커밋 제외). 재 import 때마다 다시 보일 수 있음 |
| 위험 | `.gdignore` 제외는 Godot 4.7.2 의 동작에 의존. 엔진 업그레이드 시 PCK 항목 재확인 필요 |
| 위험 | 과거 보고서 · 감사 기록에는 구 경로가 그대로 있음 (지시서상 수정 금지) |
| 위험 | 원본 복구는 Git 이력 의존. 이력 삭제 · 재작성 시 복구 불가 |
| 위험 | 작업 폴더의 `scratchpad` 백업 (`orphan_art_import.tar`) 은 임시 폴더라 정리될 수 있음 |
| 미실행 | PC 실기, Q01~Q13 독립 QA |
| 중앙 승인 요청 | (1) 구현 · 문서 · 보고서 커밋을 중앙 검토 (2) STEP 06 진행 승인 (3) 최초 import 오류 후속 작업 배정 (4) 이후 master 병합 여부 결정 |
