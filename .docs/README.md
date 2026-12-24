# 공식 문서 색인 (.docs/)

## 1. 공식 정책

| 정책 | 내용 | 등록 |
|---|---|---|
| [DOC-POLICY-01](policies/DOC-POLICY-01.md) | 문서 관리 원칙 (단일 원본) | 2026-12-23 |
| [QA-POLICY-01](policies/QA-POLICY-01.md) | 단계별 검증 · master 병합 전 공식 전체 검증 | 2026-12-23 승인, 2026-12-24 등록 |
| [BALANCE-POLICY-01](policies/BALANCE-POLICY-01.md) | 복수 능력치 효과 합연산 | 2026-12-23 승인, 2026-12-24 등록 |

## 1-1. 대표 실기 검수 관리대장

- 운영 규칙 및 판정 기준: [qa/representative/README.md](qa/representative/README.md)
- 관리대장 (판정 원본): [qa/representative/checklist.md](qa/representative/checklist.md)
- 미검수 색인: [qa/representative/pending.md](qa/representative/pending.md)
- 날짜별 검수 이력: [qa/representative/history/](qa/representative/history/) (미확인 날짜 기록: `history/undated.md`)

## 2. 공식 기획서 · 밸런스 기준

- 공식 게임 기획서 (개발 명세 포함): [아공간_관리인_최종_게임_기획서_Godot_개발명세서.md](design/아공간_관리인_최종_게임_기획서_Godot_개발명세서.md)
- 밸런스 페르소나 규칙: [persona-rules.md](balance/persona-rules.md)

## 3. 디렉토리별 목적

| 디렉토리 | 목적 | 주요 내용 |
|---|---|---|
| `policies/` | 공통 개발 · QA · 밸런스 정책 | DOC-POLICY-01, QA-POLICY-01, BALANCE-POLICY-01 |
| `design/` | 게임 기획 및 시스템 설계 | 공식 기획서, 메인 메뉴 · 스킬 책 설계, inception 요구사항 · 스토리, 엔딩 · 튜토리얼 · 레이아웃 설계 |
| `architecture/` | 기술 설계 및 코드 구조 | construction (빌드 · 테스트 로그 포함) |
| `balance/` | 밸런스 · 페르소나 · 시뮬레이션 | 날짜별 밸런스 결과, BAL 보고서, 페르소나 규칙 |
| `art/` | 아트 및 에셋 제작 기준 | ART_INDEX · ART_TASK, 폰트 설계 · 검증 자료 (`art/font/`) |
| `audio/` | 음악 및 효과음 설계 | `audio/sound/` 사운드 수정 · 검증 보고서 |
| `qa/` | 테스트 계획 · 검수 기준 · 보존 결과 | `qa/verification/`, `qa/play/`, `qa/review/`, 수동 검증 근거 |

## 공식 검증 (QA-PERF-01)

- 병렬 검증 결과 · 기본 워커 수 (4) 근거 · 격리 · 동등성: [tasks/QA-PERF-01/QA-PERF-01_result.md](tasks/QA-PERF-01/QA-PERF-01_result.md)
- 일반 회귀 병렬 실행기: `tools/verify_parallel.sh` (`VERIFY_WORKERS`, 기본 4). 공식 게이트는 `tools/verify_all.sh` 이며 판정 시험은 `tools/tests/parallel_verify_test.sh`

## 통합 QA (현행 기준)

- 통합 테스트 케이스 (현행 게임, 158건): [qa/integrated/test_cases.md](qa/integrated/test_cases.md)
- 운영 규칙 · 판정 기준: [qa/integrated/README.md](qa/integrated/README.md)
- 자동화 계획 (기존 테스트 대응 · 추가 후보): [qa/integrated/automation_plan.md](qa/integrated/automation_plan.md)
- 케이스 설계 결과 보고서: [tasks/INTEGRATED-QA-01/INTEGRATED-QA-01-CASE-RENEW_result.md](tasks/INTEGRATED-QA-01/INTEGRATED-QA-01-CASE-RENEW_result.md)
| `tasks/` | 업무 지시서 및 진행 기록 | PROJECT_CONTROL, `tasks/def/`, `tasks/backlog/`, 업무별 지시서 · 결과 |
| `reports/` | 업무별 보고서 | 업무 ID 하위 디렉토리 (3절 참고) |
| `release/` | 배포 · 출시 · 라이선스 증빙 | `release/operations/` 배포 · 성능 문서 |
| `archive/` | 대체 · 폐기된 과거 문서 | `archive/skill27/` (적용 완료 스크립트 · 백업) |

`.docs/.gdignore` 가 있어 Godot 은 이 폴더를 게임 리소스로 읽지 않는다. 배포 패키지에도 포함되지 않는다.

## 4. 보고서 및 업무 탐색

- 현재 중앙 현황: [`tasks/PROJECT_CONTROL.md`](tasks/PROJECT_CONTROL.md)
- 업무별 보고서: `reports/<업무ID>/` 아래. 예: `reports/DOC-CLEANUP-01/`, `reports/PLAY-FIX-01/`, `reports/MAP-LAYOUT-01/`
- 최종 보고서 기본 경로: `reports/<업무ID>/<업무ID>_final_report.md` (기존 파일명은 일괄 변경하지 않았으므로 업무마다 파일명이 다를 수 있다)
- 단계별 진행 문서: `tasks/<업무ID>/`
- 업무 ID 로 검색: 저장소에서 업무 ID (예: `DOC-CLEANUP-01`) 를 검색한다
- 업무 ID 가 없는 보고서 2건은 `reports/aidlc/` 에 남아 있다 (`마을_판매_문구_정리_최종보고서.md`, `설정창_해상도_확인버튼_수정_결과보고서.md`)
  - 보존 예외 (대표 승인 2026-12-24, 안건 3 1안): 업무 ID 신규 부여, 추가 이력 조사, 이동, 내용 통합을 하지 않고 기존 위치와 파일명을 유지한다. 미완료 항목으로 집계하지 않는다.

## 5. 첨부 자료 보존 기준

| 종류 | 처리 |
|---|---|
| 라이선스 · 출처 증빙 | 보존. 폰트 ZIP 의 `licenses/` 포함 |
| 공식 검수 증빙 (보고서가 참조하는 ZIP · 로그) | 보존. 참조하는 보고서와 같은 폴더에 둔다 |
| 제작 원본 · 복구 자료 | 보존 |
| 다른 공식 문서와 완전 중복 | 참조 · 보존 의무가 없고 원본이 명확할 때만 정리 |
| 명백한 임시 산출물 | 참조 및 보존 의무가 없음을 확인한 경우에만 정리 대상. 삭제는 대표 결정 후 |

현재 첨부 ZIP 11개 (`art/font/` 10, `qa/play/` 1) 와 로그 1개 (`architecture/construction/build-and-test/logs/`) 는 모두 보존 대상이다. 조사 근거는 DOC-CLEANUP-01-R01 결과 보고서를 본다.

## 6. 기존 위치 유지 문서와 사유

| 경로 | 유지 사유 |
|---|---|
| `CLAUDE.md` | 개발 도구가 저장소 루트에서 읽는 규칙 파일 |
| `TEST.md` | `tools/ship.sh`, `tools/bump_version.py` 가 루트 경로로 테스트 수 · 버전을 갱신 |
| `audio/LICENSE_NOTICE.md`, `fonts/Maplestory/LICENSE_NOTICE.md`, `assets/art/environment/floor/License.txt` | 외부 라이선스가 요구하는 고지 위치 |
| `audio/bgm/source/README.md`, `assets/art/**/README*.md` | 같은 폴더 에셋의 출처 · 배치 설명 |
| `tools/**/README.md`, `tools/coverage/PC_VERIFY.md` | 도구 사용법은 도구와 함께 둔다 |
| `screenshots/**/REPORT.md` | 같은 폴더의 캡처 PNG 를 상대 경로로 참조 |

## 7. 문서 작성 및 갱신 규칙

1. 새 문서를 만들기 전에 이 색인과 `git grep` 으로 같은 주제 문서가 있는지 확인한다.
2. 파일명은 영문 소문자 snake_case 를 기본으로 하고, 업무 ID · 정책 ID 는 기존 대문자 식별자를 유지한다.
3. 업무 문서에는 업무 ID, 작성일, 기준 버전 · SHA, 상태를 적는다.
4. 확정 · 제안 · 미검증 사항을 구분해서 적는다.
5. 기능을 바꾸면 해당 문서도 같이 고친다.
6. `final`, `final2`, `real_final` 같은 복사본을 만들지 않는다.
7. 감사 기록과 과거 승인 이력은 삭제하거나 임의로 고치지 않는다. 과거 기록의 옛 경로 표기도 그대로 둔다.
8. 임시 캡처 · 검수용 ZIP · 로그는 저장소 밖에 두는 것을 원칙으로 한다. 이미 저장소에 있는 증빙은 5절 기준을 따른다.
9. 문서 이동은 `git mv` 로 하고, 이동 대응표를 남긴다. 상대 링크는 이동 후 위치 기준으로 다시 계산한다.

## 8. 예정 경로 (후속 업무, 이번 업무에서 생성하지 않음)

- `REP-QA-REGISTER-01` 관리대장 및 검수 이력은 DOC-CLEANUP-01 종결 이후 별도 지시에 따라 착수한다. 예정 위치: `qa/` 아래 해당 업무 ID 디렉토리. 이번 업무에서는 파일을 만들거나 이관하지 않는다.

## 9. 미해결 사항

| 항목 | 상태 |
|---|---|
| `.docs/art/ART_TASK.md` 의 `main_bg.png` 링크 | 해소 (2026-12-24, 안건 1 1안). 메인 메뉴 코드가 쓰는 `assets/art/ui/main_menu/background/main_bg.png` 로 연결 |
| 옛 경로 표기가 있는 과거 보고서 본문 | 감사 기록으로 보존. 변경하지 않음 |
