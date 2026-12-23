# 프로젝트 규칙 (아공간 관리인)

- 모든 응답은 항상 **한글**로 작성한다. 코드, 명령어, 파일 경로, 기술 용어 원문은 그대로 둘 수 있다.
- 보고는 **표 위주로 짧게** 쓴다 (사용자 요청, 2026-12-10). 바꾼 것 · 결과 · 물어볼 것만 적고, 과정 설명과 같은 내용 되풀이는 뺀다.
- 기획서(`.docs/design/아공간_관리인_최종_게임_기획서_Godot_개발명세서.md`)는 한글 기준으로 작성·수정한다.


## 문서 관리 규칙 (DOC-POLICY-01)

- 공식 프로젝트 문서는 `.docs/` 아래에서 관리한다. 정책 원문 (단일 원본): [`.docs/policies/DOC-POLICY-01.md`](.docs/policies/DOC-POLICY-01.md). 색인과 예외 경로: [`.docs/README.md`](.docs/README.md).
- 신규 문서를 만들기 전에 기존 문서를 확인하고, 저장소 루트나 소스 코드 디렉토리에 업무 문서를 임의로 만들지 않는다.
- 기능을 바꾸면 해당 문서도 같이 고쳐 구현과 문서를 맞춘다.
- 예외 경로 (`CLAUDE.md`, `TEST.md`, 라이선스 고지 등) 는 `.docs/README.md` 의 유지 사유를 따른다.
- 공통 정책 (공식 등록): QA 검증 정책 [`.docs/policies/QA-POLICY-01.md`](.docs/policies/QA-POLICY-01.md), 밸런스 합연산 정책 [`.docs/policies/BALANCE-POLICY-01.md`](.docs/policies/BALANCE-POLICY-01.md). 개발 · 검증 · 밸런스 작업에는 최신 승인 정책을 적용한다.

## 코드 작성 전 최신화 규칙

- 코드를 만들거나 고치기 **전에 항상 master 최신을 받는다**: `git fetch origin master` 후 작업 브랜치에 `git merge origin/master` (또는 master 에서 작업 중이면 `git pull --ff-only origin master`).
- 최신화 후에 작업하고, 충돌이 나면 임의로 덮어쓰지 말고 메모를 남긴다.

## 새 작업 디렉터리 (worktree · clone) 규칙

- 새로 만든 worktree · clone 에는 `.godot` 클래스 캐시가 없어 테스트 · 실행이 파싱 오류 (`ScrollEffects` 등 not declared) 와 `ISOLATION_FAIL` 로 실패한다. `tools/isolated_run.sh` · `tools\isolated_run.cmd` 는 `.godot` 가 없으면 `--import` 를 자동으로 먼저 돌린다. 자동 import 가 0 이 아닌 종료 코드로 끝나면 요청한 명령을 실행하지 않고 격리 루트를 정리한 뒤 해당 종료 코드를 반환한다. Godot 을 이 래퍼 없이 직접 돌릴 때만 `godot --headless --path . --import` 를 먼저 한 번 돌린다.
- Windows 에서는 `tools\isolated_run.cmd -s res://tests/run_tests.gd` (godot 인자 앞부분은 godot.cmd 가 붙임) 를 쓴다. `isolated_run.sh` 는 Linux 전용이다 (Windows 의 user:// 는 APPDATA 라서 격리 확인이 실패함).

## 버전 규칙

- 정식 출시 전이라 **0.x.y** 를 쓴다. 지금 버전은 `project.godot` 의 `config/version` 과 기획서 머리말 · 변경 기록의 맨 위 버전이다 (둘을 같이 고친다).
- **큰 변경** (새 조작 방식 · 새 시스템 · 화면 구성 개편 등) 은 **minor** 를 올린다 (0.2.0 → 0.3.0).
- **패치 작업** (버그 수정 · 값 조정 · 문구 · 그림 교체 등) 은 **patch** 를 올린다 (0.2.0 → 0.2.1).
- 2026-12-07 까지의 작업은 모두 0.1.0, 2026-12-08 보자기 창 · 마우스 조작은 0.2.0 이다.
- 버전은 `python3 tools/bump_version.py <새 버전> "<요약>" ["<변경 줄>" ...]` 로 올린다 (project.godot · 기획서 머리말 · 변경 기록 새 절 · TEST.md 를 한 번에). 파일을 하나씩 열어 고치지 않는다.
- 버전을 올리면 기획서 변경 기록에 새 버전 절 (`### 0.x.y (날짜): 요약`) 을 맨 위에 만든다. 기획서 파일 이름에는 버전을 넣지 않는다.

## master 합치기 규칙

- 작업을 커밋 · push 한 뒤에는 **항상 master 에도 합친다** (사용자 요청, 2026-12-08). 작업 브랜치에만 두고 끝내지 않는다.
- 순서: `git fetch origin master` → 작업 브랜치에 `git merge origin/master` → 테스트 통과 확인 → `git push origin HEAD:master` (fast-forward). master 가 앞서 있어 fast-forward 가 안 되면 다시 받아 합친 뒤 push 한다. 강제 push 는 하지 않는다.
- **개발 중 (STEP별)** (QA-POLICY-01, 2026-12-23 개정, 신규 · 진행 중인 모든 업무): 전체 검증은 의무가 아니다. 변경 기능의 단위 테스트 · 관련 통합 테스트 · 영향 범위의 회귀 테스트만 `TEST_ONLY=<파일 이름 일부>` 로 돌리고, 통과하면 **작업 브랜치에만** 직접 commit · push 한 뒤 다음 STEP 으로 간다. 코드 변경이 없으면 테스트를 건너뛴다. STEP 보고에는 실행한 테스트 범위 · 결과 · 미검증 범위를 적는다.
- `tools/ship.sh "<커밋 메시지>"` (`--master` 없이) 는 일반 테스트를 모두 돌린 뒤 작업 브랜치에 올린다. 일반 테스트 전체가 필요할 때만 쓴다. master 는 건드리지 않는다. TEST.md 테스트 수 자동 갱신, Co-Authored-By 줄 자동. audit.md 기록은 그 전에 붙인다.
- 같은 SHA 의 전체 검증은 불필요하게 되풀이하지 않는다. 다만 master 병합의 공식 검증은 우회하지 않는다. 테스트 삭제 · 검증 기준 완화 · 허위 PASS 처리는 금지한다.
- **master 병합 (최종)**: `tools/ship.sh --master "<커밋 메시지>"` 만 쓴다. 최신 master 반영 → `tools/verify_all.sh` 전체 (일반 · 저장 안전 · 재시작 · 장면 체인) → 검증 SHA 를 커밋 본문에 기록 → 검증 뒤 바뀐 파일이 기록 문서 2개뿐인지 확인 → master fast-forward push. 검증 중 master 가 바뀌면 다시 받아 재검증한다 (최대 3회). 전체 검증이 통과하지 않으면 master 에 올리지 않는다. 문서만 바뀐 경우도 예외 없이 전체 검증한다.
- 예외 병합은 대표의 명시적 승인 없이 금지한다. 검증을 실행할 수 없는 환경에서는 미실행을 PASS 로 처리하지 않고 실행 가능한 환경으로 넘긴다.
- 병합 게이트 시나리오 (Q01~Q10) 는 `tools/tests/ship_gate_test.sh` 로 모의 저장소에서 확인한다 (실제 master 와 무관).
- 다른 세션 · 브랜치의 작업이 master 에 안 합쳐져 있으면 (예: `claude/...`, `ccr-...` 브랜치) 사용자에게 알리고 합친다. 충돌은 임의로 덮어쓰지 말고 메모를 남긴다.

## 토큰 절약 규칙 (2026-12-10 사용자 요청)

- 코드를 찾을 때는 큰 파일을 통째로 읽기 전에 `grep -n` 으로 필요한 함수 위치를 찾고, 해당 줄 범위만 읽는다.
- 고치는 중에는 관련 테스트만 돌린다: `TEST_ONLY=<파일 이름 일부> tools/isolated_run.sh godot --headless --path . -s res://tests/run_tests.gd`. 전체 검증은 master 병합 전에 한 번 (`tools/ship.sh --master` 가 `verify_all.sh` 를 돌린다).
- 테스트 · 시뮬레이션 출력은 요약 줄만 본다 (`grep "tests=\|FAIL\|SCRIPT ERROR"`).

## 테스트 운영 정책

- CI 없음. 커버리지 · 변이 검증 · 순서 섞기 실행은 필요할 때만 수동으로 하고 하한선을 강제하지 않는다. 테스트 작성은 검증 가치로 판단하며 거짓 통과를 금지한다. 전문 · 최종 Baseline: `TEST.md` 의 "테스트 운영 정책".

## 밸런스 시뮬레이션 규칙

- 밸런스 시뮬레이션 (패르소나 캠페인) 은 **저장소의 고정 시뮬레이터** 로 돌린다 (2026-12-10 사용자 결정, 토큰 절약): `PERSONA=<beginner|regular> CAMPAIGNS=5 tools/isolated_run.sh godot --headless --path . -s res://tools/balance/run_balance.gd`. 사용법은 `tools/balance/README.md`.
- 서브에이전트를 띄우거나 시뮬레이션 스크립트를 새로 짜지 않는다. 명령을 돌려 나온 요약 표만 쓴다.
- 패르소나 규칙이 바뀌면 `tools/balance/personas.json` (값) 과 `.docs/balance/persona-rules.md` 를 같이 고친다. 게임 코드가 바뀌어 화면 쪽 흐름 (`dungeon_ui.gd` · `storage_room.gd`) 이 달라지면 `tools/balance/balance_sim.gd` 의 같은 자리를 고친다.
- 토큰이 들기 때문에 **자주 돌리지 않는다**: 큰 변경 (minor 버전) 때 사용자에게 먼저 묻고 돌린다. 숙련도는 항상 적용한다.
- 결과는 `.docs/balance/<날짜>/` 아래 문서에 기록한다.


## 수동 테스트 관리

[TEST.md의 수동 테스트 관리 규칙](TEST.md#향후-수동-테스트-관리-규칙)을 기능, 버그 수정, UI 변경을 마칠 때 적용한다. 사람의 확인이 필요한 항목과 미검증 조건은 TEST.md에 누적한다.

TEST.md 감사 시 AUTO_PASS, AGENT_PASS, HUMAN_REQUIRED, PARTIAL, FAIL, BLOCKED, NOT_TESTED, OUT_OF_SCOPE를 원문 ID 및 실행 근거와 함께 저장한다. 원본 체크는 사용자가 직접 확인할 때까지 유지한다.
