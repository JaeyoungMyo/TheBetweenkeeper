# QA-SHIP-01-STEP01-R01-FIX — Windows PC 검증 지시서 (PC Claude 용)

- 대상: 재영 PC (Windows 11, Git for Windows, Git Bash, Godot 4.7.2)
- 작업 브랜치: `claude/eol-fix-qa-ship-01` (최신 `ff2ead1` 이상)
- 목적: Linux 에서 검증한 줄바꿈 수정이 Windows 에서도 동작하는지 확인. Linux 결과로 Windows PASS 를 추정하지 않는다.
- 금지: master 병합, 강제 push, `git reset --hard`, 미커밋 작업 삭제, 가중치 표 재측정, 테스트 삭제 · 완화, 워커 수 변경.
- 결과 판정: PASS / FAIL / PARTIAL / NOT RUN. 실행하지 못한 항목은 NOT RUN 으로 적는다.

## 0. 먼저 할 일: 기존 작업 보존

1. 미커밋 작업 확인: `git status --porcelain`
2. 작업이 있으면 백업한다. 가장 안전한 방법은 **새 폴더에 clone** 하는 것이다.
   - `git clone -b claude/eol-fix-qa-ship-01 <저장소 주소> <새 폴더>`
   - 기존 폴더의 미커밋 파일만 새 폴더로 옮긴다.
3. 기존 폴더를 계속 쓰는 경우 (미커밋 작업 없음):
   - `git fetch origin`
   - `git checkout claude/eol-fix-qa-ship-01` (브랜치 전환. 강제 옵션 금지)
   - 속성 변경은 이미 체크아웃된 파일을 자동으로 다시 쓰지 않는다. 아래 3-1 절차로 갱신한다.

### 3-1. 기존 작업 트리 안전 갱신

1. CR 외 차이만 있는 파일을 확인: `git diff --ignore-cr-at-eol --quiet -- <파일>` (종료 코드 0 이면 CR 외 차이 없음)
2. 그 파일만 다시 받는다: `git checkout -- <파일>` (CR 외 차이만 있을 때만)
3. 실질 차이가 있는 파일은 건드리지 않고 기록한다.
4. 전체를 한 번에 바꾸는 명령 (`git checkout .`, `git reset --hard`) 은 쓰지 않는다.

## 1. 기본 확인

| 번호 | 명령 | 기대 결과 | 판정 |
|---|---|---|---|
| C01 | `git rev-parse --short HEAD` | `ff2ead1` 또는 이후 SHA | 기록 |
| C02 | `git config --show-origin --get core.autocrlf` | `true` (시스템 설정, 변경하지 않음) | 기록 |
| C03 | `git check-attr -a -- tools/verify_weights.tsv tools/verify_all.sh tools/godot.cmd` | eol=lf, eol=lf, eol=crlf | PASS/FAIL |
| C04 | `git ls-files --eol -- '*.sh' '*.tsv' '*.gd' '*.import' '*.uid'` | 작업 트리 `w/lf` (`*.cmd` 제외) | PASS/FAIL |
| C05 | `grep -c $'\r' tools/verify_all.sh` | **0** (종료 코드 1 은 "일치 0건" 이며 실패가 아니다) | PASS/FAIL |
| C06 | `grep -c $'\r' tools/verify_weights.tsv` | **0** (같은 규칙) | PASS/FAIL |
| C07 | `git status --porcelain \| wc -l` | 0 (체크아웃 직후) | PASS/FAIL |

C05·C06 은 Git Bash 에서 `grep -c` 가 0 을 출력할 때 종료 코드가 1 이다. 출력값이 0 이면 PASS 이고, 종료 코드는 판정에 쓰지 않는다.

## 2. 셸 · 시험

| 번호 | 명령 | 기대 결과 | 판정 |
|---|---|---|---|
| S01 | `bash -n tools/verify_all.sh && echo OK` | OK | PASS/FAIL |
| S02 | `bash -n tools/verify_parallel.sh && echo OK` | OK | PASS/FAIL |
| S03 | `bash tools/tests/parallel_verify_test.sh` | 마지막 줄 `parallel_verify_test: PASS=24 FAIL=0`, 종료 코드 0 | PASS/FAIL |
| S04 | `bash tools/tests/ship_gate_test.sh` | `결과: PASS 13 / FAIL 0`, 종료 코드 0 | PASS/FAIL |

S03 에서 "기존 12건 + 신규 TSV 12건" 이 보고되어야 한다. 실패가 있으면 로그 전체를 저장하고 그대로 보고한다 (재실행으로 가리지 않는다).

## 3. Godot import 및 줄바꿈 (작업 트리)

| 번호 | 명령 (저장소 루트) | 기대 결과 | 판정 |
|---|---|---|---|
| G01 | `git status --porcelain \| wc -l` (import 전) | 기록 | 기록 |
| G02 | Godot 로 import 1회 실행 (Windows 표준 래퍼 `tools\isolated_run.cmd godot --headless --path . --import`) | 종료 코드 0, 오류 줄 없음 | PASS/FAIL |
| G03 | `git status --porcelain \| wc -l` (import 후) | 0 이어야 한다 (표시만 M 이 생기면 FAIL, 원인 기록) | PASS/FAIL |
| G04 | `git ls-files --eol -- '*.uid'` (import 후) | 전부 `w/lf` | PASS/FAIL |
| G05 | import 후 새로 생긴 `.uid` 확인 (`git status` 의 `??` 항목) | 있다면 줄바꿈 `file <경로>` 로 기록 | 기록 |
| G06 | `TEST_ONLY=test_urgent_alarm tools\isolated_run.cmd godot --headless --path . -s res://tests/run_tests.gd` | `PBT ... tests=7 failed=0 ... result=PASS` | PASS/FAIL |

Windows 에서 `TEST_ONLY=...` 가 안 되면 `set TEST_ONLY=test_urgent_alarm` 후 실행하고, 설정 방식을 기록한다.

## 4. 공식 전체 검증 (1회)

| 번호 | 명령 | 기대 결과 | 판정 |
|---|---|---|---|
| V01 | `bash tools/verify_all.sh` (Git Bash, 저장소 루트) | 마지막 줄 `VERIFY OK: ...`, 종료 코드 0 | PASS/FAIL |
| V02 | 실행 후 `git status --porcelain \| wc -l` | 0 (검증 중 생성 파일 없음) | PASS/FAIL |
| V03 | 일반 회귀 줄 `병렬 대조 OK: 파일 170/170 ...` 와 워커 4개 확인 | 기록 | PASS/FAIL |

V01 이 실패하면 로그 위치 (`워커 로그 보존: ...`) 와 실패 줄을 그대로 기록한다. 로그를 지우지 않는다.

## 5. 결과 기록 형식

결과 파일: `.docs/tasks/QA-SHIP-01/QA-SHIP-01-STEP01-R01-FIX_PC_RESULT.md` (PC 에서 작성 후 전달)

| 항목 | 기록할 내용 |
|---|---|
| 환경 | Windows 버전, Git for Windows 버전, bash 버전, Godot 버전 |
| 확인 SHA | `git rev-parse HEAD` |
| C01~C07 | 값과 판정 |
| S01~S04 | 실제 출력의 마지막 줄 과 판정 |
| G01~G06 | 실제 출력 요약과 판정, 새 `.uid` 줄바꿈 |
| V01~V03 | 마지막 줄, 종료 코드, 판정 |
| 기존 작업 트리 갱신 | 사용한 절차 (0 · 3-1 중 무엇인지), 미커밋 작업 보존 여부 |
| 미실행 항목 | NOT RUN 과 사유 |

## 6. 완료 후 중앙 보고

- 보고 대상: 중앙 총괄 비니, 2팀장 지누
- 제출 파일: 5절 결과 파일 1개
- 이 지시서의 모든 항목을 PASS 로 바꾸기 위해 결과를 고치거나 재실행으로 가리지 않는다.
