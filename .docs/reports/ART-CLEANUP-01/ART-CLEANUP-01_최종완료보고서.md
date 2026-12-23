# ART-CLEANUP-01 최종 완료 보고서

작성일: 2026-12-22 · 발신: 개발 담당 Claude · 수신: 중앙 총괄 비니 · 공유: 설백, 에스더, 지누 · 승인: 대표 재영

## 1. 착수 및 최종 master SHA

| 구분 | SHA | 버전 |
|---|---|---|
| 착수 master (STEP 06 시작 시) | `7d96168c` | 0.25.6 |
| 작업 브랜치 착수 HEAD (STEP05-R01 보고서 포함) | `be1b4d99` | 0.25.6 |
| 최종 master | 보고서 커밋 SHA (최종 메시지에 명시) | 0.25.7 |

## 2. 작업 브랜치 및 최종 구현 SHA

| 구분 | SHA | 내용 |
|---|---|---|
| 작업 브랜치 | `claude/art-cleanup-01-step04` | 원격 push 완료 |
| STEP05-R01 구현 | `f5a6bec4` | art_source 삭제, .gdignore, shelf/sprites 이동, 참조 갱신 |
| master 합류 (merge) | `ec3d9608` | origin/master 반영 |
| 문서 · uid | `093bf058` | ART_INDEX 현행화, master 테스트 `.uid` 공유 |
| STEP05-R01 보고서 | `be1b4d99` | 결과 보고서 |
| STEP 06 버전 상승 | `62876d49` | 0.25.6 → 0.25.7 |
| 최종 보고서 | 본 파일을 담은 커밋 | 최종 메시지에 SHA 명시 |

## 3. 최종 버전

| 항목 | 값 |
|---|---|
| 이전 | 0.25.6 |
| 최종 | **0.25.7** (패치 1회 상승) |
| 반영 파일 | `project.godot` `config/version`, 기획서 머리말 · 변경 기록 (0.25.7 절), `TEST.md` 머리말, `aidlc-docs/aidlc-state.md` 현재 버전 |
| 비고 | `tools/bump_version.py` 는 python 실행 불가로 같은 치환을 Perl 로 적용 (동일 대상 4개 파일) |

## 4. STEP 01~06 진행 결과

| STEP | 내용 | 결과 |
|---|---|---|
| 01 | 아트 현황 조사 | 완료 |
| 02 | 미사용 아트 삭제 목록 작성 · 승인 | 완료 (대표 승인) |
| 03 | 미사용 53장 삭제 · 라이선스 없는 제작물 정리 | 완료 |
| 04 | 중앙 정책에 따른 경로 이동 · 참조 갱신 | 완료 |
| 05 | 아트 통합 검증 | 완료 (잔여 항목은 STEP05-R01 로 이관) |
| 05-R01 | 잔여 아트 및 배포 구조 정비 (art_source 삭제, 개발 자료 제외, shelf/sprites, 소문자화) | 완료 · 보고서 `be1b4d99` |
| 06 | 최종 병합 및 종결 (본 보고서) | 완료 (아래 10~14절) |

## 5. 아트 디렉터리 변경 전후 구조

| 위치 | 전 (STEP05 이전) | 후 (최종) |
|---|---|---|
| `art/` | 잔여 `.import` 267개 (PNG 없음) | 없음 |
| `art_source/` | 원본 시트 10종 + `.gdignore` | 없음 (Git 이력에서 복구) |
| `assets/art/environment/shelf/source/` | 선반 본체 · 오버레이 (`overlay_A~F.png`) | 없음 |
| `assets/art/environment/shelf/sprites/` | 없음 | 선반 본체 · 오버레이 (`overlay_a~f.png`), README · r02 · layout.json |
| `assets/art/` 나머지 | characters · environment · icons · illustrations · items · ui | 동일 구조 유지 |
| `aidlc-docs/`, `docs/`, `screenshots/` | 개발 자료 | 그대로 유지 + `.gdignore` (배포 제외) |

## 6. 전체 삭제 및 이동 리소스 수량

| 구분 | 수량 | 비고 |
|---|---|---|
| STEP 03 삭제 (미사용 아트) | 53 | 대표 승인 목록 |
| STEP05-R01 삭제 (art_source 원본) | 10 + `.gdignore` 1 | Git 이력 복구 가능 |
| STEP05-R01 삭제 (art/ 잔여 import) | 267 | Git 미추적 고아 메타데이터, 백업 tar 는 임시 폴더 |
| STEP05-R01 이동 (shelf/source → sprites) | 선반 리소스 7종 (PNG 7 + `.import` 7) | 이름 변경 + 소문자화, uid 유지 |
| 신규 `.gdignore` | 3 | `aidlc-docs/`, `docs/`, `screenshots/` |

## 7. 삭제 원본의 Git 복구 SHA 및 경로

복구 명령: `git restore --source=<SHA> -- <당시 경로>`. 상세 표(크기, SHA-256)는 `docs/reports/ART-CLEANUP-01_STEP05-R01_결과보고서.md` 4절.

| 삭제 전 경로 | 복구 커밋 | 당시 경로 |
|---|---|---|
| `art_source/floor/delivery_zone/source/closed_provided.png` | `36fa36dd` | 동일 |
| `art_source/floor/delivery_zone/source/open_provided.png` | `36fa36dd` | 동일 |
| `art_source/floor/room/source/ref_floor_sheet.png` | `36fa36dd` | 동일 |
| `art_source/floor/room/source/ref_isometric_sheet.png` | `36fa36dd` | 동일 |
| `art_source/ui/dungeon_bar/source/dungeon_bars_sheet.png` | `36fa36dd` | 동일 |
| `art_source/ui/main_menu/source/main_bg_provided.png` | `04b44c26` | `art/main_bg/source/main_bg_provided.png` |
| `art_source/ui/menu_button/source/buttons_provided.png` | `36fa36dd` | 동일 |
| `art_source/ui/settings/source_sheet_v1.png` | `f58d03e2` | `art/ui/settings/source_sheet_v1.png` |
| `art_source/ui/settings/source_sheet_v2.png` | `1d064a92` | `art/ui/settings/source_sheet_v2.png` |
| `art_source/ui/skill/source/skill_sheet_provided.png` | `cb62a609` | `art/ui/skill/source/skill_sheet_provided.png` |

## 8. 최종 파일명 및 디렉터리 관리 규칙

| 규칙 | 내용 |
|---|---|
| 위치 | 게임에 쓰는 리소스는 `assets/art/` 만 |
| 이름 | 파일 · 디렉터리 소문자 snake_case (대문자 ID 로 찾는 그림은 코드가 `to_lower()` 처리) |
| 빈 폴더 | 생성하지 않음 |
| 제작 원본 | 별도 백업 폴더를 만들지 않음. 필요하면 Git 이력에서 복구 |
| 개발 자료 | `aidlc-docs/`, `docs/`, `screenshots/` 는 Git 관리, `.gdignore` 로 import · 배포 제외 |
| 구 경로 | `art/`, `art_source/` 는 제거 상태 유지 |

## 9. .import 및 .uid 관리 정책

| 항목 | 정책 | 결과 |
|---|---|---|
| 공유 (Git) | 게임 리소스 원본, `.import`, `.uid` | 적용 |
| 제외 | `.godot/` (변환 결과물), 비게임 개발 자료의 생성 메타데이터 | 적용 |
| 기존 uid | 재발급 금지 | 재발급 0건 |
| uid 중복 | 없음 | 0건 (`assets` 의 `.import` 기준 점검) |
| import 옵션 | 보존 (선반 `mipmaps/generate=true` 포함) | 보존 |
| 고아 메타데이터 | 삭제된 리소스의 것만 제거 | 267개 제거 (art/) |
| 공유 추가 | master 테스트 `.uid` 누락분 추가 | `093bf058` |
| 폰트 `.import` 2개 | 줄바꿈만 다른 생성물, 커밋 제외 | HEAD 상태로 복원 (내용 변화 없음) |

## 10. 전체 자동 회귀 결과 및 종료 코드

| 항목 | 결과 |
|---|---|
| 실행 명령 | `tools\isolated_run.cmd -s res://tests/run_tests.gd` |
| 실행 기준 SHA | `62876d49` (0.25.7 버전 커밋, 코드 동일) |
| 요약 | `PBT seed=20261124 tests=898 failed=0` |
| 전체 테스트 수 | 898 (기준 897 대비 +1: master 에서 합류한 `test_settle_failure_flow.gd`) |
| 실패 수 | 0 |
| `SCRIPT ERROR` 수 | 0 |
| **프로세스 종료 코드** | **0** (이번에 수집) |
| 테스트 로그 | `scratchpad/step06_regression.log` |
| 참고 | 음수 테스트의 `ERROR:` 엔진 로그 (JSON 파싱 실패 등) 는 의도된 오류 로그. 신규 결함 아님 |

## 11. 이미지 로딩 검증 결과

| 항목 | 결과 |
|---|---|
| 검사 수 | 493 |
| 실패 | 0 |
| PNG 전수 | 237 (`assets/art`) |
| 증강 · 도감 · 스킬 · 아이템 | 42 · 15 · 27 · 77 |
| 선반 본체 · 오버레이 a~f | 확인 |
| 로그 | `scratchpad/step06_verify_art.log` (종료 코드 0) |

## 12. 화면 비교 결과 및 잔여 위험

| 항목 | 결과 |
|---|---|
| 대상 | 10 화면 × 2 해상도 (1280×720, 1536×864) × 2 상태 (base, final) |
| 결과 | 20쌍 중 19쌍 바이트 동일. main_menu 1280×720 1쌍의 최초 차이는 재캡처 두 번에서 재현되지 않음 |
| 재캡처 | base 2회 동일, final 재캡처 base 와 동일 |
| 미확정 | 최초 차이 원인 (캡처 중 다른 Godot 프로세스 부하로 추정, 미확인) |
| 중앙 수용 | 재캡처 정상 확인으로 수용 (지시서 5절) |
| 방법 | Windows 실제 창, `--windowed --fixed-fps 60`. 자동 캡처이며 실제 플레이 검증 아님 |

## 13. PCK 용량 전후 비교 및 절감률

| 항목 | 정리 전 (`918ae433`) | 정리 후 (최종) | 차이 |
|---|---|---|---|
| PCK 크기 | 224,879,084 B | **127,150,792 B** | −97,728,292 B |
| 절감률 | — | — | **−43.46%** |
| 항목 수 | 1,760 | 1,258 | −502 |

- 최종 master 기준 측정: 동일 export 설정 (`Windows Desktop`, `--export-pack`), 작업 트리 기준 127,150,792 B. 이전 측정과 동일하여 master 반영에 따른 추가 변화 없음.
- 추가 압축 · 이미지 품질 변경 · 리소스 삭제는 하지 않음.

## 14. 개발 자료 배포 제외 검증

| 폴더 | PCK 포함 항목 | 확인 |
|---|---|---|
| `art_source/` | 0 | 통과 |
| `art/` | 0 | 통과 |
| `aidlc-docs/` | 0 | 통과 |
| `docs/` | 0 | 통과 |
| `screenshots/` | 0 | 통과 |
| 개발 자료의 변환 리소스 (`.godot/imported`) | 0 | 통과 (256개 `.godot/imported` 는 모두 게임 리소스) |
| `assets/` 게임 리소스 | 238 파일 | 정상 포함 |

## 15. 미검증 항목 및 후속 이관 목록

| 항목 | 상태 | 이관 |
|---|---|---|
| PC 실기 플레이 (Q01~Q13, 1280×720 · 1536×864) | 미실행 | 전체 게임 통합 QA |
| Windows 실행 파일 export | 미실행 | 출시 QA |
| PCK 내 테스트 코드 포함 (`tests/` 342 항목, 컴파일본) | 포함 상태 유지 (지시서 8절에 따라 정책 변경 금지) | 출시 빌드 최적화 |
| Linux 최초 import 파싱 오류 19건 | 미수정 (Windows 에서는 0건) | 별도 개선 업무 |
| 과거 보고서 · 감사 기록의 구 경로 | 미수정 | DOC-CLEANUP-01 |
| 삭제 실패 원격 브랜치 | 이번 작업 제외 | — |
| 폰트 `.import` CR 줄바꿈 차이 | 내용 동일, 커밋 제외 | 재 import 시 재발 가능 |

## 16. master 병합 방식 및 최종 상태

| 항목 | 내용 |
|---|---|
| 방식 | 작업 브랜치 `claude/art-cleanup-01-step04` 의 최종 커밋을 master 에 fast-forward push |
| 선행 조건 | master 가 작업 브랜치의 조상 (`7d96168c` → 작업 브랜치, 충돌 없음) |
| 강제 push | 없음 |
| 이력 재작성 | 없음 |
| 원격 작업 브랜치 삭제 | 없음 |
| 병합 후 확인 | `origin/master` 의 최종 SHA · 버전을 push 후 직접 확인하여 최종 메시지에 명시 |
| 최종 상태 | 작업 트리 깨끗함, 테스트 898/0, 종료 코드 0, PCK 127,150,792 B |
