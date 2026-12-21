# GUIDE-CLEANUP-01 완료 보고서 (구형 가이드 그림 정리)

- 작성일: 2026-12-21
- 버전: 0.24.9 (패치)
- 작업 브랜치: `claude/awesome-tesla-s826px`
- 기준 SHA: `7faecd2` (origin/master 최신, 작업 시작 시점. 로컬과 동일)
- 협조: 중앙 총괄 비니 / 2팀장 지누 / 아트 디렉터 설백
- master 병합: **미실행** (지시서에 따라 중앙 승인 후 수행)

## 변경 파일

| 파일 | 변경 |
| --- | --- |
| `scripts/storage/tutorial_guide_pose.gd` | `FALLBACK` (구형 guide.png) 상수 제거. `path_for()` 추가 (존재 확인 주입 가능). G01 까지 없으면 `""` → `texture_for()` 는 `null` 반환 |
| `tests/integration/test_tutorial_guide_pose.gd` | 테스트 2건 추가: G01 누락 시 구형 경로 아님 · 빈 경로 / 호출부 null 텍스처 무오류 |
| `art/cat_guide/guide.png` | 삭제 (git rm) |
| `art/cat_guide/guide.png.import` | 삭제 (로컬 생성물, git 미추적) |
| `ART_TASK.md` | 참고 원화 표와 가이드 문구를 G01~G08 현행 기준으로 갱신, 구형은 이력 표기 |
| `PROJECT_CONTROL.md` | 아트 로드맵의 구형 경로를 G01~G08 로 교체 (삭제 표기) |
| `project.godot`, 기획서, `TEST.md`, `aidlc-docs/aidlc-state.md` | 버전 0.24.8 → 0.24.9 (`tools/bump_version.py`) |
| `aidlc-docs/audit.md` | 작업 기록 추가 |

## 제거한 참조

- `tutorial_guide_pose.gd` 의 `FALLBACK = res://art/cat_guide/guide.png` 및 G01 누락 시 대체 경로
- `ART_TASK.md` 의 `guide.png` 링크 2곳 (표, 가이드 문구)
- `PROJECT_CONTROL.md` 의 `art/cat_guide/guide.png` 경로 1곳
- 씬 `ext_resource`, `preload`/`load` 직접 참조: 저장소 전체 검색 결과 없음 (호출부는 `TutorialGuidePose.texture_for("G01")` 만 사용)

**보존한 이력**: `aidlc-docs/audit.md`, `aidlc-docs/play/`, `aidlc-docs/verification/` 등 과거 기록의 `guide.png` 언급은 수정하지 않았다.

**보존한 다른 자산**: `art/cat_guide/source/guide_ref.png`, `guide_green_ref.png` (코드 참조 없음. 지시서상 "다른 자산은 삭제하지 않는다"에 따라 유지. 삭제 여부는 중앙 판단 필요)

## 테스트 결과

| 항목 | 결과 |
| --- | --- |
| 튜토리얼 가이드 테스트 (정리 전 기준선) | 17건 통과 |
| 튜토리얼 가이드 테스트 (정리 후) | 19건 통과, 실패 0 |
| 전체 자동 회귀 (`tests/run_tests.gd`) | 871건 통과, 실패 0, 종료 코드 0 |
| 8종 표정 로드 (1408 정사각) | 통과 (기존 테스트) |
| 누락 표정 → G01 대체 | 통과 (기존 테스트) |
| G01 누락 → 빈 경로 · null 안전 처리 | 통과 (신규) |
| 호출부 null 텍스처 무오류 | 통과 (신규) |
| 튜토리얼 정상 진행 (첫 입고 G03, 첫 적재 G04, 실패 G06→G01) | 기존 통합 테스트로 통과 |

## 미검증 사항

- 실제 GUI 실행 및 화면 캡처 미실행 (헤드리스 테스트만 수행). 튜토리얼 화면의 가이드 표시는 육안 확인 필요.
- `TEST.md` 테스트 수 (871) 는 `tools/ship.sh` 가 자동 갱신하도록 되어 있으나 ship 을 실행하지 않아 아직 반영되지 않음.
- Windows 실행 (`tools\isolated_run.cmd`) 미검증.
- 전체 회귀의 `SCRIPT ERROR` 출력 (다른 스크립트의 PNG preload 미임포트 경고) 은 이번 변경 이전부터 있던 현상으로, 종료 코드 0 이고 실패 0.

## 병합 권고

- 작업 브랜치 `claude/awesome-tesla-s826px` 에 커밋 후 push. master 병합은 중앙 승인 후 진행을 권고.
- 지시서의 "TUT-V3 브랜치" 는 원격에 존재하지 않아 충돌 여부를 확인하지 못함 (원격 브랜치: master, claude/awesome-tesla-s826px 뿐). 중앙에서 V3 작업 위치를 확인 필요.
- 충돌 가능 지점: `tutorial_guide_pose.gd` 와 그 테스트. V3 가 이 파일을 건드렸다면 `texture_for` 주변에서 충돌할 수 있음.
