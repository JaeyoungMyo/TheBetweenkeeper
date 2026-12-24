# QA-SHIP-01-STEP01-R01-FIX — Linux/Windows 줄바꿈 안정화 수정 결과 보고

- 업무 ID: QA-SHIP-01-STEP01-R01-FIX (하위: EOL-CHECK-01 · EOL-DEC-01~04)
- 작성일: 2026-12-24
- 착수 기준 SHA: origin/master `07a4715` (지시 시점 기준 `ca08c74` 에서 갱신됨)
- 최종 작업 SHA: `ff2ead1` (본 보고서 커밋은 별도)
- 게임 버전: `0.44.0` (변경 없음)
- 작업 브랜치: `claude/eol-fix-qa-ship-01` (최신 master 기준 신규). 기존 `claude/zen-archimedes-iqecmf` 는 보존
- master 병합: **하지 않음** (별도 승인 대기)
- 표기: **PASS** / **FAIL** / **PARTIAL** / **NOT RUN** (실행하지 않은 항목은 PASS 로 쓰지 않음)

## 1. 커밋 구성

| 순서 | SHA | 내용 | 실질 내용 변경 |
|---|---|---|---|
| 1 | `e5ce011` | F01 `.gitattributes` 추가 (인덱스 미변경) | 없음 (신규 파일) |
| 2 | `026a01e` | F02 추적 파일 정규화 (CSV 5 · `coverage.cmd` 1) | 0 (CR 무시 비교) |
| 3 | `ff2ead1` | F03·F04 TSV 읽기 CR 호환 · 잘못된 값 차단 · 신규 시험 12건 | 로직 변경 (3절) |

기준 대비 변경 파일 9개: `.gitattributes` 추가, 정규화 6개, 러너 1개, 시험 1개. 바이너리 blob 변경 0.

## 2. F01 — `.gitattributes`

| 규칙 | 값 | 근거 |
|---|---|---|
| `* text=auto eol=lf` | 기본 LF | 인덱스가 이미 LF. Windows `autocrlf` 와 무관하게 LF 로 받음 |
| `*.cmd`, `*.bat` `text eol=crlf` | 작업 트리 CRLF | cmd.exe 요구. 인덱스는 LF |
| `*.gd` `*.uid` `*.import` `*.tscn` `*.tres` `text eol=lf` | LF 고정 | 줄바꿈이 바뀌면 Godot 재import 판정에 영향 (재현 확인) |
| `*.sh` `*.tsv` `text eol=lf` | LF 고정 | bash 와 TSV 파서 |
| `*.png` `*.ogg` `*.wav` `*.mid` `*.ttf` `*.zip` `binary` | 바이너리 | 저장소에 실제 존재하는 확장자 전수 조사 결과 |

조사 사항:
- Git LFS: 사용 안 함 (filter 속성 없음, LFS 추적 파일 0)
- 기존 `filter` · `diff` · `merge` 속성: 없었으므로 훼손 없음
- 텍스트의 바이너리 오분류 없음: `.gdshader` `.json` `.py` `.log` 등 텍스트는 전부 `text`. `assets/art/environment/floor/License.txt` 는 CR 전용 줄바꿈이라 git 이 이미 바이너리로 보고 있었고, 규칙 적용 후에도 변경 없음 (확인함)
- 하위 `.gitattributes`: 없음

## 3. F02 — 추적 파일 정규화

| 파일 | 줄바꿈 (인덱스 이전 → 이후) | 실질 내용 변경 (CR 무시 diff 줄 수) |
|---|---|---|
| `.docs/balance/BAL-01-05_raw/runs.csv` | CRLF → LF | 0 |
| `.docs/reports/ART-CLEANUP-01/ART-CLEANUP-01_inventory.csv` | CRLF → LF | 0 |
| `.docs/reports/ART-CLEANUP-01/ART-CLEANUP-01_path_mapping.csv` | CRLF → LF | 0 |
| `.docs/reports/DOC-CLEANUP-01/DOC-CLEANUP-01_path_mapping.csv` | CRLF → LF | 0 |
| `.docs/tasks/DOC-CLEANUP-01/DOC-CLEANUP-01-R01_path_mapping.csv` | CRLF → LF | 0 |
| `tools/coverage.cmd` | CRLF → LF (작업 트리는 CRLF 유지) | 0 |

- 예상 대상 6개와 일치. 추가 대상 없음.
- 바이너리 blob 변경 0 (`*.png *.ogg *.wav *.mid *.ttf *.zip` 기준)
- `.import` 351 · `.uid` 317 · `.gd` 312 · `.sh`: 인덱스 변경 없음 (이미 LF)
- 착수 시 작업 트리 클린. `git reset --hard` · 강제 체크아웃 · `.godot` 삭제 없음
- 표시만 `M` 인 `.import` 351개는 **커밋하지 않음** (커밋 대상 0 확인)

## 4. F03 — 가중치 표 읽기 안정화

수정 전 문제 (수정 전 스크립트 재현):
- CRLF 표에서 `ms` 가 `1096\r` 이 되어 산술 오류 (PC 실측: `PASS=1 FAIL=11`)
- 마지막 줄에 개행이 없으면 `while read` 가 그 줄을 조용히 버려 예상 합계가 틀림 (기준 245,250 대 실제 243,792 ms)
- 숫자가 아닌 `ms`, 빈 값, 중복, 탭 없는 항목이 평균값으로 바뀌거나 통과됨

수정 후 동작:

| 입력 | 처리 |
|---|---|
| LF 표 | 기존과 동일 |
| CRLF 표 | 줄 끝 CR 제거 후 동일 배정 (파일별 배정 결과 LF 와 동일 확인) |
| 마지막 줄 개행 없음 | 읽음. 예상 합계 기준과 동일 확인 |
| `res://` 로 시작하지 않는 줄 (주석 · 헤더 · 빈 줄) | 건너뜀 |
| 숫자가 아닌 `ms` · 빈 `ms` · 중복 · 탭 없음 | **게이트 실패** (`가중치 표 오류 ...`). 평균값으로 치환하지 않음 |
| 등록되지 않은 테스트 파일 | 기존대로 평균값 배정 |

유지: `DEFAULT_WORKERS=4`, LPT 배정, 테스트 파일 목록 대조 (누락 · 중복 · 추가 0), 워커 판정, 실패 시 공식 게이트 차단. 가중치 재측정 · 기본 워커 수 변경 없음.

## 5. F04 — 자동화 회귀 테스트

`tools/tests/parallel_verify_test.sh`

| 구분 | 건수 | 결과 |
|---|---|---|
| 기존 시험 (삭제 · 완화 없음) | 12 | PASS 12 |
| 신규 TSV 시험 (이번 추가) | 12 | PASS 12 |
| 합계 | 24 | **PASS 24 / FAIL 0** |

신규 시험: LF 기본 4워커 통과 · CRLF 통과 · CRLF 배정이 LF 와 동일 · 개행 없는 마지막 줄 통과 · 합계 일치 · 등록 항목 제거 시 미등록 평균 배정 · 숫자 아님 차단 · 빈 값 차단 · 중복 차단 · 탭 없음 차단 · 기본 4워커 유지 · 워커 1 통과.

시험 방식: 저장소 파일은 건드리지 않고 임시 복사본에서 표만 바꿔 실행.

**역검증 (시험이 버그를 잡는지)**: 수정 전 스크립트 (`origin/master` 버전) 에 같은 시험을 실행하면 **신규 FAIL 7건** (CRLF 통과 실패, CRLF 배정 불일치, 개행 없는 표 합계 불일치, 숫자 아님 미차단, 빈 값 미차단, 중복 미차단, 탭 없음 미차단). 수정 후 24/24 통과.

게이트 모의 시험 `tools/tests/ship_gate_test.sh`: **PASS 13 / FAIL 0** (임시 bare 저장소 사용, 실제 원격 변경 없음 확인).

## 6. F05 — Linux 검증

### 6.1 체크아웃 조건 2종 (새 clone)

| 항목 | LF 체크아웃 | `core.autocrlf=true` 체크아웃 (Windows 기본 재현) |
|---|---|---|
| `tools/*.sh` 줄바꿈 | LF (10개) | LF (10개) |
| `tools/*.cmd` 줄바꿈 | CRLF (7개) | CRLF (7개) |
| `check-attr eol` (`verify_all.sh`, `verify_weights.tsv`, `godot.cmd`, `urgent_alarm.ogg`) | lf · lf · crlf · binary | 동일 |
| `bash -n` (`tools/*.sh`, `tools/tests/*.sh`) | 전부 통과 | 전부 통과 |
| 체크아웃 직후 `git status` | 0 | 0 |

이전 문제였던 CRLF `.sh` 는 `autocrlf=true` 체크아웃에서도 LF 로 받는다.

### 6.2 Godot import 및 urgent_alarm

| 조건 | LF 체크아웃 | autocrlf 체크아웃 |
|---|---|---|
| cold import (`.godot` 없음) | rc 0, 27.4s, 오류 0, git status 0 | rc 0, 29.0s, 오류 0, git status 0 |
| warm import (캐시 있음) | rc 0, 5.8s, git status 0 | rc 0, 5.7s, git status 0 |
| `urgent_alarm` (격리 래퍼) | 7/7 PASS | 7/7 PASS |

- 측정 조건: 같은 SHA (`ff2ead1`), 같은 머신, 격리 래퍼, 캐시 상태를 조건별로 분리.
- 이전 참고값 (LF 5s · CRLF 21s) 과 비교: warm 5.7s 는 LF 참고값과 같은 수준. autocrlf 체크아웃에서도 CRLF 재import 가 일어나지 않음.
- import 후 `git status`: 0 (Windows 식 체크아웃에서도 351개 `M` 표시 없음)

### 6.3 공식 전체 검증 `tools/verify_all.sh` (Linux, autocrlf 체크아웃)

- 결과: **VERIFY OK, 종료 코드 0 — PASS**
- 일반 회귀: 파일 170/170 실행, 누락 0, 중복 0, 워커 4개, 벽시계 89s, **tests=1080 failed=0**
- 저장 안전: tests=104 failed=0
- 프로세스 재시작: 6 프로세스 전부 종료 코드 0
- scene 체인: tests=19 failed=0
- 검증 후 `git status`: 0 (검증 중 생성된 `.uid` 없음)

### 6.4 P01 재판정 (캐시 누락 시나리오)

| 조건 | 결과 |
|---|---|
| 캐시 있음, `urgent_alarm.ogg` 의 import 결과만 삭제, `--import` 없이 실행 | **FAIL 5 / 7** (`Cannot open file ... oggvorbisstr`) |
| 같은 조건에서 명시적 `--import` 후 실행 | **PASS 7 / 7** |

판정: 실패 원인은 **캐시 상태**이며 줄바꿈과 무관. 이전 보고된 5건과 같은 패턴을 재현. 따라서 캐시가 있어도 신규 리소스가 빠졌을 수 있으므로 **테스트 전 import 단계가 필요** (dev 모드 `ship.sh` 권고 유지). `isolated_run.sh` 가 `.godot` 폴더 존재만 보는 한 이 실패는 계속 가능.

## 7. F06 — Windows PC 검증

**NOT RUN (PC 에서 실행 필요).** Linux 결과로 Windows 결과를 추정하거나 대체하지 않음.
- 지시서: `.docs/tasks/QA-SHIP-01/QA-SHIP-01-STEP01-R01-FIX_PC_CHECKLIST.md`

## 8. 기존 작업 트리 안전 갱신 (Windows)

속성 추가는 이미 체크아웃된 파일을 자동으로 다시 쓰지 않는다. 절차:
1. 미커밋 작업이 있으면 먼저 백업 (`git stash push -u` 또는 별도 폴더 복사).
2. 가장 안전한 방법: 새 폴더에 clone 후 필요한 미커밋 파일만 옮긴다.
3. 기존 폴더를 쓰는 경우: CR 외 차이가 없는 파일만 `git checkout -- <파일>` 로 다시 받는다 (`git diff --ignore-cr-at-eol --quiet -- <파일>` 통과 조건). `git reset --hard` 는 쓰지 않는다.

## 9. P01~P05 · R01~R03 영향

| 항목 | 이번 수정 후 상태 |
|---|---|
| P01 캐시 누락 | 원인 재확인 (캐시 상태, 줄바꿈 무관). 사전 import 필요성 유지 (6.4) |
| P02 검증 SHA 기록 | 과거 SHA 를 확정하지 않음. `6efb8c01` 의 `.uid` 4개 문제는 미결 |
| P03 결과 집계 | 변경 없음 (별도 업무 유지). 가중치 표 오류는 이제 명확히 실패로 나온다 |
| P04 시간 측정 | import 시간 비교 (6.2) 를 후속 측정 근거로 전달 |
| P05 불필요한 재import · 재검증 | CRLF 재import 제거 확인 (warm 5.7s, git status 0). `.uid` 로 인한 재검증 루프는 미해결 |
| R01 Windows 병렬 검증 | TSV CR 문제는 Linux 에서 해결 및 시험 (24/24). **Windows 실행은 F06 대기** |
| R02 장기 반복 | 변경 없음 |
| R03 가중치 표 | 형식 안정화 완료. 재측정 · 갱신은 범위 밖 (미등록 4개 유지) |

## 10. 미확정 및 미검증 사항

| 번호 | 항목 | 상태 |
|---|---|---|
| U1 | Windows 전체 검증 (`verify_all.sh`) | NOT RUN (F06) |
| U2 | Windows Godot 가 생성하는 `.uid` 줄바꿈 | NOT RUN (F06) |
| U3 | 재영 PC 기존 작업 트리에서 안전 갱신 절차 실측 | NOT RUN (F06) |
| U4 | `tests/run_tests.gd` 의 매 테스트 전 상태 초기화 (STEP01 D7) | 본 업무 범위 밖, 유지 |
| U5 | 가중치 표에 없는 테스트 파일 4개 (미등록) | 유지 (R03 범위 밖) |
| U6 | `6efb8c01` 의 `.uid` 4개 및 MERGE 문서 정정 (STEP01 D3) | 본 업무 범위 밖, 미결 |
| U7 | 장기 반복 안정성 | 미실행 (R02) |

## 11. master 병합 및 승인 범위

- 본 승인은 줄바꿈 안정화 수정에 한정. master 병합 및 STEP01 D1~D7 일괄 승인 아님.
- master 병합 직전에는 `ship.sh --master` 공식 절차로 최신 master 기준 `verify_all.sh` 를 다시 실행해야 함. 이번 검증은 `07a4715` 기준 작업 브랜치 상태.
- 이번 작업에서 `TEST.md` 건수 갱신은 하지 않음 (master 병합 단계에서 수행).
- 강제 push · 기준 완화 · 테스트 삭제 · 검증 우회 없음. 기본 4워커 유지.

## 12. 판정 요약

| 항목 | 판정 | 근거 |
|---|---|---|
| F01 `.gitattributes` | PASS | 2절 |
| F02 정규화 | PASS | 3절 (실질 변경 0, 바이너리 0) |
| F03 TSV 읽기 | PASS (Linux) | 4절, 5절 (역검증 7건 실패 → 수정 후 통과) |
| F04 회귀 테스트 | PASS | 24/24 (기존 12 + 신규 12) |
| F05 Linux 검증 | PASS | 6.1–6.4 (verify_all VERIFY OK, 1080건) |
| F06 Windows 검증 | **NOT RUN** | PC 이관 (7절) |
