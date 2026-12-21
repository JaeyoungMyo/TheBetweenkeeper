# QA-POLICY-01 결과 보고서: master 병합 전 전체 검증 의무화

- 작업 브랜치: `claude/fervent-goodall-eexw8n`
- 착수 기준 master SHA: `9bdc93d0`
- 버전: 변경 없음 (0.25.11 유지)
- master 병합: 하지 않음 (중앙 검토 후 진행)

## 1. 기존 검증 · 병합 절차 조사

| 항목 | 조사 결과 |
|---|---|
| `tools/ship.sh` | 코드 변경이 있으면 모든 커밋에서 `verify_all.sh` 실행. 검증 뒤 master 를 다시 합친 뒤 push. 개발 중 매 커밋 전체 검증 발생 (3.1 위반), 검증 SHA 와 병합 SHA 불일치 가능 (3.3 위반) |
| `tools/verify_all.sh` | 일반 → 저장 안전 → 재시작 6 프로세스 → 장면 체인 순서. 단계마다 종료 코드 · 요약 · 오류 줄 검사. 호출 관계와 종료 코드 전달 정상 |
| Windows | `isolated_run.cmd`, `run_tests.cmd` 만 있음. `ship.sh` · `verify_all.sh` 의 Windows 版 없음 |
| 공통 지침 | `CLAUDE.md` 의 master 합치기 규칙이 `ship.sh` 한 줄 절차를 기준으로 함 |

## 2. 구현 방식 선택 근거

- `ship.sh` 를 기본 (개발) 과 `--master` (최종) 로 나눴다. 기존 호출 습관 (`tools/ship.sh "msg"`) 은 개발 모드로 유지되고, master 에는 `--master` 를 써야 한다.
- 별도 스크립트를 새로 만들지 않고 기존 `ship.sh` 와 `verify_all.sh` 를 그대로 쓴다 (최소 변경).
- 강제 push · 검증 생략 옵션은 만들지 않았다.

## 3. 변경 파일

| 파일 | 변경 |
|---|---|
| `tools/ship.sh` | 개발 모드 (일반 테스트 → 작업 브랜치 push) 와 `--master` 모드 (전체 검증 → 검증 SHA 기록 → 병합 SHA 확인 → master ff push) 로 분리 |
| `tools/tests/ship_gate_test.sh` | 신규. Q01~Q10 을 임시 저장소와 모의 명령으로 검증 (실제 master 무관) |
| `CLAUDE.md` | master 합치기 규칙 · 토큰 절약 규칙의 검증 설명을 새 절차로 갱신 |
| `aidlc-docs/reports/QA-POLICY-01_결과보고서.md` | 본 보고서 |
| `aidlc-docs/audit.md` | 작업 기록 추가 |

## 4. 변경 전후 검증 흐름

| 단계 | 변경 전 (`ship.sh`) | 변경 후 |
|---|---|---|
| 개발 커밋 | 코드 변경 시 `verify_all` 전체 | 일반 테스트만. 코드 변경 없으면 생략 |
| 작업 브랜치 push | 검증 통과 후 | 일반 테스트 통과 후 |
| master 병합 | 같은 명령에서 자동 | `--master` 로만. 전체 검증 필수 |
| 검증 뒤 master 변경 | 확인 없이 병합 | 재검증 (최대 3회) |
| 검증 SHA 확인 | 없음 | 검증 SHA 를 커밋 본문에 기록, 그 뒤 바뀐 파일은 `TEST.md` · `aidlc-state.md` 만 허용 |
| 문서만 변경 | 테스트 생략 후 master 바로 push | master 병합 시에도 전체 검증 (예외 없음) |

## 5. Q01~Q10 검증 결과

모의 저장소 (`tools/tests/ship_gate_test.sh`) 로 실행. 결과: **PASS 13 / FAIL 0**

| ID | 시나리오 | 기대 | 결과 |
|---|---|---|---|
| Q01 | 개발 모드 일반 테스트 통과 | 커밋 · 작업 브랜치 push, master 미변경, 검증 호출 0 | PASS |
| Q01b | 개발 모드 일반 테스트 실패 | 차단 | PASS |
| Q02 | 전체 검증 통과 | master 병합 진행 | PASS |
| Q03 | 일반 테스트 실패 | 차단, master 미변경 | PASS |
| Q04 | 저장 안전 실패 | 차단 | PASS |
| Q05 | 재시작 검사 실패 | 차단 | PASS |
| Q06 | 장면 체인 실패 | 차단 | PASS |
| Q07 | 검증 명령 실행 불가 | 차단 | PASS |
| Q08 | 검증 중 master 변경 | 재검증 후 병합 (검증 호출 2회) | PASS |
| Q09 | 검증 뒤 검증 대상 파일 변경 (SHA 불일치) | 차단 | PASS |
| Q10a | 검증 종료 코드 3 (성공 줄 있음) | 차단 | PASS |
| Q10b | `VERIFY OK` 줄 없음 (종료 코드 0) | 차단 | PASS |
| Q10c | `SCRIPT ERROR` 발생 (성공 줄 있음) | 차단 | PASS |

실제 master 에는 고의 결함을 넣지 않았다. 원격 저장소는 임시 디렉터리의 빈 저장소다.

## 6. 플랫폼 지원

| 플랫폼 | 상태 |
|---|---|
| Linux (bash 4 이상) | 지원. 전체 검증 · 정책 시나리오 실행 확인 |
| Windows | 미지원. `ship.sh` · `verify_all.sh` 는 bash 전용. 필요하면 PC 환경에서 실행 (3.5 이관 절차) |

## 7. 전체 검증 결과 (2026-12-22, 작업 브랜치 기준)

| 단계 | 결과 |
|---|---|
| 일반 회귀 | tests=900, failed=0 |
| 저장 안전 | tests=91, failed=0 |
| 재시작 검사 | 6 프로세스 통과 |
| 장면 체인 | tests=19, failed=0 |
| `verify_all.sh` 종료 코드 | 0 (`VERIFY OK`, 실행 3분 14초) |

## 8. 검증 SHA 와 병합 대상 SHA 일치 확인 방식

1. 병합 전 최신 master 를 작업 브랜치에 합치고, 그 HEAD 를 검증 SHA 로 기록.
2. `verify_all.sh` 를 그 HEAD 에서 실행.
3. 검증 뒤 생긴 커밋 (테스트 수 갱신) 의 커밋 본문에 `검증 SHA: <sha>` 를 기록.
4. 다시 master 를 받아 master 가 검증 SHA 이후에 바뀌지 않았는지 확인. 바뀌었으면 재검증.
5. 검증 SHA 부터 병합 SHA 까지 바뀐 파일이 `TEST.md`, `aidlc-docs/aidlc-state.md` 뿐인지 확인. 다른 파일이 있으면 차단.
6. 통과하면 master fast-forward push (강제 push 없음).

## 9. 공통 개발 지침 반영 내역

| 파일 | 처리 |
|---|---|
| `CLAUDE.md` | 반영 (master 합치기 규칙, 토큰 절약 규칙의 검증 설명) |
| `AGENTS.md` | 저장소에 없음. 생성하지 않음 |
| `PROJECT_CONTROL.md` | 중앙 관리 문서라 변경하지 않음. 중앙 검토 때 반영 요청 |
| `TEST.md` | 변경하지 않음. 게이트 시나리오 Q01~Q10 은 `tools/tests/ship_gate_test.sh` 에 있음 |
| 신규 지시서 | 최종 master 병합 전 전체 검증 조건을 적용하도록 CLAUDE.md 에 명시 |

## 10. 잔여 위험 및 미검증 사항

| 항목 | 내용 |
|---|---|
| 정책 시나리오 자동화 | `ship_gate_test.sh` 는 `verify_all.sh` 에 포함되지 않음. 게이트 자체가 바뀌면 수동으로 실행해야 함 |
| 모의 검증 | Q01~Q10 은 모의 명령으로 검증. 실제 `verify_all.sh` 의 단계 판정은 기존 검증으로만 확인 |
| 문서만 변경 시간 | 문서만 바뀌어도 master 병합 때 전체 검증 (약 3분 이상). 예외 없음 |
| 테스트 명령 덮어쓰기 | `TEST_CMD` · `VERIFY_CMD` 환경 변수로 명령을 바꿀 수 있음 (모의 실행용). 실제 병합 전 환경에 설정되어 있지 않은지 확인 필요 |
| `.sh` 변경 판정 | 개발 모드는 `.sh` 파일만 바뀌면 테스트를 건너뜀. 본 커밋은 `.sh` 변경이므로 `ship_gate_test.sh` 로 검증 |
| git 경고 | 전역 설정 `push.negotiate=true` 로 로컬 push 때 `fatal: expected 'acknowledgments'` 경고가 나지만 push 는 성공 (rc 0). 이 환경의 설정 문제 |
| Windows | 미지원 (6절) |
| 재검증 상한 | master 가 3회 연속 바뀌면 병합 중단. 다시 실행 필요 |

## 11. 최종 작업 브랜치 SHA

최종 SHA 는 커밋 후 `git log -1` 로 확인. 채팅 보고에 기재.
