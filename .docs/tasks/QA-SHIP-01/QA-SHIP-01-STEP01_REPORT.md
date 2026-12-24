# QA-SHIP-01-STEP01 — 공식 검증·병합 절차 원인 조사 보고

- 업무 ID: QA-SHIP-01 / STEP01 (읽기 전용 조사)
- 작성일: 2026-12-24
- 담당: 개발 Claude (2팀장 지누 · 중앙 총괄 비니 전달용)
- 상태: 조사 완료, **제품 · 도구 코드 변경 없음**, master 병합 없음
- 확정 · 추정 구분: 아래 "확정" 은 저장소 파일 · git 기록을 직접 확인한 것, "가설" 은 재현하지 않은 것이다.

## 0. 기준 확인

| 항목 | 값 |
|---|---|
| 최신 origin/master | `ca08c747` (QA-PERF-01 종결 커밋) |
| 게임 버전 (`project.godot`) | `0.44.0` |
| 작업 브랜치 | `claude/zen-archimedes-iqecmf` = `ca08c747` (변경 없음) |
| 참고 | `fetch` 시 `origin/master` 추적값이 `c0bc24d` 에서 `ca08c747` 로 강제 갱신됨. 원격 이력 재작성 여부는 확인하지 못함 |
| 기본 워커 수 | `DEFAULT_WORKERS=4` 유지 (`tools/verify_parallel.sh`) |

## 1. 요약

| 항목 | 한 줄 결론 | 확정도 |
|---|---|---|
| P01 import 누락 | `isolated_run.sh` 는 `.godot` 폴더 존재만 보고 import 를 건너뜀. 공식 게이트는 워커 전에 import 하므로 막히지만, dev 모드 `ship.sh` 경로는 막히지 않음 | 확정 (코드), 가설 (5건 실패 재현) |
| P02 SHA 불일치 | 문서의 "검증 대상 6efb8c01" 은 git 기록과 맞지 않음. 실제 검증 기준은 `f757b159` 로 보임. 6efb8c01 에는 `.uid` 4개가 추가됨 | 확정 (기록 불일치), 미확정 (4차 실행 상태) |
| P03 결과 집계 | 일반 회귀는 파일 대조 · 워커 판정이 있음. 저장 안전 · 재시작 · scene 체인은 파일 대조가 없고, 건수 기준선 비교도 없음 | 확정 |
| P04 시간 측정 | 검증 · 병합 · push 시간을 출력하는 곳이 없음 (일반 회귀 벽시계만 일부 출력) | 확정 |
| P05 중복 검증 | 같은 SHA 를 불필요하게 다시 돌리는 가장 큰 원인은 **검증 중 생긴 `.uid` 가 record 커밋에 들어가 재검증 루프를 만드는 것** (최대 3회 전체 검증) | 확정 (코드 흐름), 가설 (1~3차 실제 원인) |
| R01 Windows | 공식 검증 · 병합 스크립트가 전부 bash 전용이고 `.cmd` 래퍼가 없음 | 확정 |
| R02 장기 반복 | 반복 측정 근거는 3~4회뿐. 같은 SHA 반복은 정책과 충돌 가능 | 확정 |
| R03 가중치 표 | 170개 중 4개 미등록 (평균값 배정). 갱신은 수동, 자동 경고 없음. 판정에는 영향 없음 | 확정 |

## 2. P01 — 신규·변경 리소스 import 누락

| 항목 | 내용 |
|---|---|
| 확인된 현상 | 기존 `.godot` 캐시가 있을 때 신규 리소스 (예: `urgent_alarm.ogg`) 관련 테스트가 실패하고, 같은 SHA 에서 import 후 통과했다는 보고 (중앙 지시문 기준). 근거 문서는 저장소 `.docs` 에서 찾지 못함 |
| 실제 원인 (확정, 코드) | `tools/isolated_run.sh` 는 `[ ! -d .godot ]` 일 때만 `--import` 를 실행한다. 폴더가 있으면 캐시가 불완전해도 그대로 실행한다. `tools/isolation_lib.sh` 도 import 를 다루지 않는다 |
| 실제 원인 (가설, 미재현) | 캐시 폴더는 있으나 신규 `.import` · `.uid` 가 반영되지 않은 상태에서 테스트를 돌리면 리소스 로드 실패가 난다. 재현 실행은 하지 않았다 |
| 공식 게이트 경로 | `tools/verify_parallel.sh` 가 워커 시작 전에 `--import` 를 1회 실행하고 `ERROR` 줄이 있으면 중단한다. 따라서 `verify_all.sh` 경로에서는 이 누락이 직접 나지 않는다 |
| 영향 경로 | dev 모드 `ship.sh` 의 `TEST_CMD` (`isolated_run.sh` 사용, import 단계 없음), 수동 실행 도구, `tools/isolated_run.cmd` 도 같은 존재 검사 (Windows 에서도 동일 구조) |
| 근거 파일 | `tools/isolated_run.sh` 15~20행, `tools/isolated_run.cmd` 20~26행, `tools/verify_parallel.sh` import 구간, `tools/ship.sh` dev 모드 `TEST_CMD` |
| 관련 기록 | `.docs/balance/BAL-01-03-R01_Implementation_Report.md` 172~176행 (캐시 문제로 `--import` 재실행, 새 체크아웃에서 같은 증상 가능) |
| 수정 권고안 | (a) dev 모드 `ship.sh` 에서 테스트 전에 격리 루트로 `godot --import` 1회 실행, 실패 시 중단 (게이트 기준 불변). (b) `isolated_run.sh` 의 존재 검사를 "import 완료 표식" 검사로 바꾸는 안 (검토 필요). 전체 캐시 삭제는 권고하지 않음 |
| 정책 충돌 | 없음 (검증 기준 불변). 단 `ship.sh` 흐름 변경이므로 승인 필요 |
| 영향 범위 | dev 모드 테스트 신뢰도, 신규 리소스 추가 작업 |
| 검증 계획 | 격리 복사본에서 캐시 생성 후 신규 `.ogg` 를 추가해 실패 재현 → (a) 적용 후 dev 모드 PASS 확인. 가짜 godot 시험 (`tools/tests/ship_gate_test.sh`) 에 import 실패 케이스 추가 |
| 추가 결정 필요 | 예. (a) 적용 여부, (b) 캐시 표식 방식 |

추가 확인:
- 추적 중인 `.gd` 312개 중 `.uid` 없는 테스트 파일은 0개. `.docs/reports/PLAY-FIX-01/` 하위 `capture_hud.gd` 2개는 게임 테스트 대상이 아님.
- `audio/alarm/urgent_alarm.ogg.import` 는 git 에 추적됨. `.docs/qa/verification/PLAY-FIX-01-P12-02` 의 "`.import` 는 gitignore 대상" 설명과 맞지 않음 (정정 대상, 영향 낮음).
- 이 컨테이너에는 `.godot` 가 없음 (재현 환경으로 쓸 수 있음).

## 3. P02 — 검증 SHA 기록 불일치

| 항목 | 내용 |
|---|---|
| 확인된 현상 | `QA-PERF-01-MERGE_result.md` 는 검증 대상을 `6efb8c01` 로 적음. 그러나 `6efb8c01` 커밋 본문은 `검증 SHA: f757b159` |
| git 사실 (확정) | `6efb8c01` 의 부모 = `f757b159` (병합 커밋). 두 커밋 차이는 `.uid` 4개뿐: `tests/fixtures/runner_selfcheck_{between,deferred,late}.gd.uid`, `tests/integration/test_item_augment_step06.gd.uid`. TEST.md 는 차이에 없음 |
| 스크립트 기준 (확정) | `ship.sh` 는 `verified=$(git rev-parse HEAD)` 를 `commit_all` 직후에 잡는다. 스테이징된 변경이 없으면 새 커밋을 만들지 않으므로 `verified` = `f757b159` 여야 자연스럽다. `6efb8c01` 은 `(검증 기록 갱신)` 커밋이다 |
| 문서 설명과 코드의 불일치 (확정) | 문서는 "이미 있는 커밋을 재사용할 때 본문이 갱신되지 않음" 이라고 설명한다. `commit_all` 은 재사용하지 않고, 변경이 있으면 항상 새 커밋을 만든다. 설명은 코드와 맞지 않음 |
| 정책 충돌 여부 | 게이트 판정 자체는 문서가 말하는 것과 달리 `f757b159` 기준으로 보인다. 현재 `ship.sh` 의 "TEST.md 외 변경" 검사 (`git diff --name-only "$verified" HEAD \| grep -vxE 'TEST.md'`) 는 `.uid` 4개에 걸리므로, **현재 스크립트 로직으로는 이 상태가 push 까지 갈 수 없다.** 실제 4차 실행 로그가 없어 재현하지 못함 (미확정) |
| 실제 원인 | 미확정. 가능성: 4차 실행 시 스크립트 또는 절차가 문서 기술과 달랐음. 로그 보존이 없어 확인 불가 |
| 무효화 조건 (코드 기준) | master 이동, 검증 뒤 TEST.md 외 파일 변경, 실행 코드 변경. 이 중 검증 SHA 를 파일로 남기는 장치는 없고 커밋 본문에만 남음 |
| 영향 범위 | master 에 들어간 트리가 검증된 트리와 4개 파일 차이. 4개 모두 Godot 가 만든 `.uid` 이며 게임 기능에는 영향 없을 것으로 보임 (확인은 안 함) |
| 수정 권고안 | (a) `MERGE_result` §1 · §8 을 git 사실에 맞게 정정 (STEP02 에서). (b) 게이트가 검증 대상 SHA · 병합 SHA · 두 SHA 사이 파일 목록을 로그 파일로 남기게 함. (c) 기록 커밋 본문에 `검증 SHA` 와 실제 검증 트리 일치 여부를 확인하는 단계 추가 |
| 검증 계획 | `tools/tests/ship_gate_test.sh` 에 "검증 뒤 `.uid` 생성 → 재검증 또는 실패" 시나리오 추가. 과거 SHA 6efb8c01 의 파일 차이를 재확인 |
| 추가 결정 필요 | 예. (1) 6efb8c01 의 `.uid` 4개를 그대로 둘지 (기능 무관으로 보고 수용 · 정정만), (2) 4차 실행 로그가 남아 있는지 확인 요청 |

## 4. P03 — 일반 · 저장 안전 · 재시작 · scene 체인 결과 집계

| 단계 | 현재 출력 | 워커 · 파일 단위 구분 | 누락 · 중복 판정 | SKIP 구분 |
|---|---|---|---|---|
| 일반 회귀 | 워커별 종료 코드 · `PBT` 줄 · `RESULT` 줄 수 (로그는 성공 시 삭제) | 가능. 워커별 로그 (실패 시 경로 출력) | **가능**. `FILE_DONE` 과 `TEST_FILES` 대조, 중복 검사 | 없음 (필터로 빠진 파일은 대조에서 잡힘) |
| 저장 안전 | `SAVE_SAFETY tests=N failed=M` 1줄 | 불가 (단일 프로세스, 파일 출력 없음) | 불가 | 없음. `SAVE_SAFETY_ONLY` 환경 변수로 일부만 실행 가능 |
| 프로세스 재시작 | `PROBE_OK <mode>` 6줄 | 모드별 종료 코드와 `PROBE_OK` 줄로 판정 | 건수 개념 없음 | 해당 없음 |
| scene 체인 | `PROBE_DONE tests=N failed=M` 1줄 | 불가 | 불가 | 없음 |

확정 사항:
- 최종 출력 `VERIFY OK` 는 일반 회귀의 집계 한 줄만 보여 준다. 워커별 정보는 `VERIFY_KEEP_LOGS=1` 일 때만 남는다.
- 건수 기준선이 없다. `ship.sh` 의 `update_counts` 는 실행 결과 건수를 TEST.md 에 덮어쓴다. 직전 승인 건수와 비교하지 않으므로 **테스트가 줄어도 통과할 수 있다.**
- 파일 대조의 기준은 `tests/run_tests.gd` 의 `TEST_FILES` 이다. 같은 커밋에서 목록을 줄이면 대조도 같이 줄어든다. 이 목록 자체의 변경을 잡는 장치가 없다.
- 환경 변수 `TEST_CATEGORY` (tutorial) 는 메서드 단위로 건너뛰며, RESULT 줄과 total 이 같이 줄어 대조에서 잡히지 않는다. 게이트 스크립트는 `TEST_CATEGORY`, `TEST_ORDER`, `SAVE_SAFETY_ONLY`, `TEST_LEAK` 을 해제하지 않는다. 상속된 환경에서 실행하면 건너뜀이 생길 수 있다 (이 컨테이너에서 실제 값은 확인하지 않음).

| 항목 | 내용 |
|---|---|
| 수정 권고안 | (a) 직전 승인 SHA 의 단계별 건수를 기록하고 감소 시 실패 (또는 명시 승인 필요). (b) 게이트 시작 시 `TEST_CATEGORY` · `TEST_ONLY` · `TEST_FILE_LIST` · `TEST_ORDER` · `SAVE_SAFETY_ONLY` 가 비어 있지 않으면 실패. (c) `VERIFY OK` 줄에 단계별 건수를 모두 넣음 |
| 정책 충돌 | (a) 는 "테스트 삭제 · 기준 완화 금지" 와 같은 방향이라 충돌 없음. 단 건수 기준 저장 위치는 결정 필요 |
| 영향 범위 | 병합 게이트 전체 |
| 검증 계획 | `tools/tests/parallel_verify_test.sh` 에 `TEST_CATEGORY` 상속 케이스 추가, 건수 감소 모의 케이스 추가 |
| 추가 결정 필요 | 예. 건수 기준 저장 위치 (TEST.md 또는 별도 파일), 감소 시 처리 (실패 또는 승인 필요) |

## 5. P04 — 검증 · 병합 · push 시간 측정

| 항목 | 내용 |
|---|---|
| 확인된 현상 | `verify_parallel.sh` 는 성공 시 일반 회귀 벽시계 (`벽시계 Ns`) 만 출력. `verify_all.sh` · `ship.sh` 에는 시간 출력이 없음. 문서의 130s · 92~96s 는 외부에서 잰 값 |
| 실제 원인 | 시간 기록이 설계에 없음 (확정) |
| 근거 파일 | `tools/verify_parallel.sh` 의 `wall`, `tools/verify_all.sh` 전체, `tools/ship.sh` 전체 |
| 수정 권고안 | 단계마다 시작 · 끝 시각 차이를 한 줄로 출력 (판정과 무관). `ship.sh` 는 "검증 X s · 병합 · push Y s · 총 Z s" 로 분리 출력 |
| 정책 충돌 | 없음 |
| 영향 범위 | 보고 정확성 (QA-PERF · MERGE 문서의 단축률 계산 근거) |
| 검증 계획 | 가짜 godot 로 출력 형식 확인. 판정 결과가 바뀌지 않는지 확인 |
| 추가 결정 필요 | 아니오 (형식 결정만 필요) |

## 6. P05 — 같은 SHA 의 공식 전체 검증 반복

| 항목 | 내용 |
|---|---|
| 확인된 현상 | `ship.sh --master` 는 최대 3회까지 `verify_all.sh` 전체를 다시 돈다 (1 회 약 92~96s). MERGE 기록상 1~3차가 이 루프에서 실패했다 |
| 반복 경로 1 (정당) | master 가 검증 중 이동 → 최신을 받아 재검증 (`ship.sh` 의 `is-ancestor` 검사) |
| 반복 경로 2 (정당) | 검증 뒤 TEST.md 외 실행 코드 변경 → 재검증 |
| 반복 경로 3 (부당, 확정 코드 흐름) | 검증 중 Godot 가 새 `.gd` 의 `.uid` 를 만든다 (verify_parallel 의 import). 이 파일은 검증 SHA 뒤에 생겼고, 기록 단계의 `git add -A` 가 이를 커밋한다. "TEST.md 외 변경" 검사에 걸려 **같은 코드를 다시 검증**한다 |
| 반복 경로 4 (확인 필요) | dev 모드 `ship.sh` 의 일반 테스트와 master 모드 `verify_all.sh` 의 일반 회귀는 같은 SHA 에서 연달아 돈다. 범위는 달라 QA-PERF 는 중복이 아니라고 판단. CLAUDE.md 의 "같은 SHA 전체 검증 되풀이 금지" 와 해석 차이 가능 |
| 유효 조건 (현재) | 검증 SHA 가 병합 트리와 TEST.md 외 동일 + 검증 시작 시 master 와 동일 |
| 무효화 조건 (현재) | master 이동, TEST.md 외 파일 변경, 검증 뒤 실행 코드 변경 |
| 캐시 | 없음. 정책상 캐시 금지는 유지 |
| 수정 권고안 | `ship.sh --master` 에서 **검증 전에** import 를 수행하고 생성된 `.uid` 를 검증 전 커밋에 포함. 검증 기준은 그대로이고 부당 재검증만 줄어든다 (P01 (a) 와 같이 적용) |
| 정책 충돌 | 없음 (검증 기준 불변). 단 "같은 SHA 반복" 해석은 결정 필요 |
| 영향 범위 | 병합 시간 (최대 3배), 3회 한도 도달 시 병합 실패 |
| 검증 계획 | 가짜 godot 로 `.uid` 생성 모의 → 재검증 횟수가 1회인지 확인 (`ship_gate_test.sh` 에 케이스 추가) |
| 추가 결정 필요 | 예. (1) 권고 수정안 승인, (2) dev 모드와 master 모드의 일반 회귀 중복 허용 여부 |

## 7. 제 3 장 — 후속 항목 R01~R03

| 항목 | 확인 결과 | 권고 | 결정 필요 |
|---|---|---|---|
| R01 Windows 병렬 검증 | `verify_all.sh` · `verify_parallel.sh` · `ship.sh` · `isolation_lib.sh` 는 bash 전용 (`realpath`, `od`, `pgrep`, `mktemp`, 연관 배열). `tools/*.cmd` 는 `godot`, `isolated_run`, `run_tests`, `coverage`, `run_game`, `setup_fonts`, `isolation_lib` 만 있고 verify · ship 래퍼가 없음. Windows 실행 가능 여부는 **미검증** | Windows 는 WSL 또는 Git Bash 실행 여부를 먼저 확인. 공식 병합을 Windows 에서 하지 않는다면 그 사실을 정책에 명시 | 예. Windows 를 공식 병합 환경에 포함할지 |
| R02 장기 반복 검수 | 병렬 측정은 3~4회 (QA-PERF 문서 명시). 반복 실행 스케줄 없음 | 측정 전용 반복 (같은 SHA) 은 "같은 SHA 반복 금지" 와 충돌 가능. 별도 측정 SHA 를 정해 주 1회 등으로 수집하는 안을 권고 | 예. 반복 측정이 정책상 허용되는지 |
| R03 가중치 표 | `tools/verify_weights.tsv` 는 8e64afd 기준 166개. 현재 `TEST_FILES` 170개 중 **4개 미등록** (평균값 배정): `tests/integration/test_item_augment_step06.gd`, `tests/integration/test_item_category_r01.gd`, `tests/unit/test_dungeon_data_invariants.gd`, `tests/unit/test_village_sell_sp.gd`. 갱신은 헤더 주석에 따른 수동 작업. 자동 경고 없음 | 게이트 출력에 미등록 개수를 표시. 갱신 시점과 기준 SHA 를 TSV 헤더에 유지. 판정과는 무관 (배정 성능만 영향) | 아니오 |

## 8. 추가 관찰 (정책 충돌 여부 표시)

| 항목 | 내용 | 분류 |
|---|---|---|
| 러너의 테스트 간 상태 초기화 | QA-PERF-01 에서 `tests/run_tests.gd` 가 매 테스트 전에 포커스 해제 · 던전 흐름 상태 READY 를 강제한다. 순차 기준선도 이 초기화를 받는다. 테스트 단언은 바꾸지 않았다고 문서에 있음 | 정책 충돌 없음. 단 테스트 간 누수를 러너가 가리는 구조이므로 결정 필요 |
| 커밋 본문 검증 기록 | 검증 SHA · 건수 · 시간이 파일로 남지 않고 커밋 본문에만 있음 | P02 · P04 와 같이 처리 |
| 문서 정정 필요 | `QA-PERF-01-MERGE_result.md` §1 · §8 (검증 SHA 설명), `PLAY-FIX-01-P12-02` (`.import` gitignore 설명) | 정책 충돌 아님. 정정은 STEP02 에서 |

## 9. 중앙에 물을 결정 사항

| 번호 | 질문 | 관련 |
|---|---|---|
| D1 | dev 모드 `ship.sh` 에 import 단계를 추가하고 `.uid` 를 검증 전에 커밋하는 수정을 승인하는가 | P01 (a), P05 |
| D2 | 건수 기준선 (단계별) 을 어디에 저장하고, 감소 시 실패로 할지 | P03 |
| D3 | 6efb8c01 의 `.uid` 4개를 수용하고 문서만 정정할지 | P02 |
| D4 | dev 모드와 master 모드의 일반 회귀 중복을 허용할지 | P05 |
| D5 | Windows 를 공식 병합 환경에 포함할지 | R01 |
| D6 | 같은 SHA 의 반복 측정을 정책상 허용할지 | R02 |
| D7 | 러너의 테스트 간 상태 초기화를 유지할지 | 8절 |

## 10. 검증 계획 (STEP02 이후)

| 단계 | 내용 | 판정 기준 |
|---|---|---|
| 1 | P01 재현: 격리 복사본에서 캐시 생성 후 신규 리소스 추가 시 실패 확인 | 실패 재현 여부 기록 |
| 2 | P05 재현: 가짜 godot 로 `.uid` 생성 모의, 재검증 횟수 확인 | 현재 3회, 수정 후 1회 |
| 3 | P03: 가짜 godot 로 `TEST_CATEGORY` 상속 · 건수 감소 케이스 | 실패로 잡히는지 |
| 4 | P02: 6efb8c01 과 f757b159 차이 재확인, MERGE 문서 정정안 작성 | git diff 기준 |
| 5 | 수정 적용 후 `tools/tests/parallel_verify_test.sh`, `tools/tests/ship_gate_test.sh` 전부 통과 | 시험 실패 0 |

## 11. 변경 사항

- 제품 코드 · 도구 코드 변경: 없음
- 추가 파일: 본 보고서 1개 (`.docs/tasks/QA-SHIP-01/QA-SHIP-01-STEP01_REPORT.md`)
- master 병합: 없음
- 검증 실행: 없음 (읽기 전용 조사. 실행 재현은 STEP02 계획에 포함)
