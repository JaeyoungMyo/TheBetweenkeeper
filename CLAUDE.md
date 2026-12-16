# 프로젝트 규칙 (아공간 관리인)

- 모든 응답은 항상 **한글**로 작성한다. 코드, 명령어, 파일 경로, 기술 용어 원문은 그대로 둘 수 있다.
- 보고는 **표 위주로 짧게** 쓴다 (사용자 요청, 2026-12-10). 바꾼 것 · 결과 · 물어볼 것만 적고, 과정 설명과 같은 내용 되풀이는 뺀다.
- 기획서(`아공간_관리인_최종_게임_기획서_Godot_개발명세서.md`)는 한글 기준으로 작성·수정한다.
- 작업이 끝나면 `.claude/hooks/auto-push.ps1` 훅이 변경 사항을 커밋하고 원격 저장소에 push한다. 원격이 설정되지 않은 경우 훅은 건너뛴다.
- 커밋 메시지 끝에는 다음 줄을 붙인다: `Co-Authored-By: Claude Haiku 5.5 <noreply@anthropic.com>`

## 이미지 생성 프롬프트 규칙

- 이미지 (그림 · 아이콘 · 스프라이트) 를 만드는 프롬프트를 쓸 때는 **항상 "배경 없이 (투명 배경) PNG"** 요청을 넣는다. 배경 색 · 바닥 그림자 · 배경 장면은 넣지 않는다.
- 프롬프트 md 의 공통 조건에도 같은 내용을 적는다.

## 코드 작성 전 최신화 규칙

- 코드를 만들거나 고치기 **전에 항상 master 최신을 받는다**: `git fetch origin master` 후 작업 브랜치에 `git merge origin/master` (또는 master 에서 작업 중이면 `git pull --ff-only origin master`).
- 최신화 후에 작업하고, 충돌이 나면 임의로 덮어쓰지 말고 메모를 남긴다.

## 버전 규칙

- 정식 출시 전이라 **0.x.y** 를 쓴다. 지금 버전은 `project.godot` 의 `config/version` 과 기획서 머리말 · 변경 기록의 맨 위 버전이다 (둘을 같이 고친다).
- **큰 변경** (새 조작 방식 · 새 시스템 · 화면 구성 개편 등) 은 **minor** 를 올린다 (0.2.0 → 0.3.0).
- **패치 작업** (버그 수정 · 값 조정 · 문구 · 그림 교체 등) 은 **patch** 를 올린다 (0.2.0 → 0.2.1).
- 2026-12-07 까지의 작업은 모두 0.1.0, 2026-12-08 보자기 창 · 마우스 조작은 0.2.0 이다.
- 버전은 `python3 tools/bump_version.py <새 버전> "<요약>" ["<변경 줄>" ...]` 로 올린다 (project.godot · 기획서 머리말 · 변경 기록 새 절 · TEST.md · aidlc-state.md 를 한 번에). 파일을 하나씩 열어 고치지 않는다.
- 버전을 올리면 기획서 변경 기록에 새 버전 절 (`### 0.x.y (날짜): 요약`) 을 맨 위에 만든다. 기획서 파일 이름에는 버전을 넣지 않는다.

## master 합치기 규칙

- 작업을 커밋 · push 한 뒤에는 **항상 master 에도 합친다** (사용자 요청, 2026-12-08). 작업 브랜치에만 두고 끝내지 않는다.
- 순서: `git fetch origin master` → 작업 브랜치에 `git merge origin/master` → 테스트 통과 확인 → `git push origin HEAD:master` (fast-forward). master 가 앞서 있어 fast-forward 가 안 되면 다시 받아 합친 뒤 push 한다. 강제 push 는 하지 않는다.
- 이 순서는 `tools/ship.sh "<커밋 메시지>"` 한 줄로 한다 (테스트 실패면 멈춤, TEST.md · aidlc-state.md 테스트 수 자동 갱신, Co-Authored-By 줄 자동). audit.md 기록은 그 전에 붙인다. 코드 · 데이터 변경 없이 문서 (md 등) 만 바뀌면 테스트를 건너뛰고 바로 커밋 · push 한다 (2026-12-10 사용자 요청).
- 다른 세션 · 브랜치의 작업이 master 에 안 합쳐져 있으면 (예: `claude/...`, `ccr-...` 브랜치) 사용자에게 알리고 합친다. 충돌은 임의로 덮어쓰지 말고 메모를 남긴다.

## 토큰 절약 규칙 (2026-12-10 사용자 요청)

- 코드를 찾을 때는 큰 파일을 통째로 읽기 전에 `aidlc-docs/code-map.md` (흐름별 파일 · 함수 지도) 를 먼저 보고, 필요한 함수만 `grep -n` 과 줄 범위로 읽는다. 구조가 바뀌면 code-map.md 도 고친다.
- 고치는 중에는 관련 테스트만 돌린다: `TEST_ONLY=<파일 이름 일부> tools/isolated_run.sh godot --headless --path . -s res://tests/run_tests.gd`. 전체 테스트는 커밋 전에 한 번 (`tools/ship.sh` 가 돌린다).
- 테스트 · 시뮬레이션 출력은 요약 줄만 본다 (`grep "tests=\|FAIL\|SCRIPT ERROR"`).

## 밸런스 시뮬레이션 규칙

- 밸런스 시뮬레이션 (패르소나 캠페인) 은 **저장소의 고정 시뮬레이터** 로 돌린다 (2026-12-10 사용자 결정, 토큰 절약): `PERSONA=<beginner|regular> CAMPAIGNS=5 tools/isolated_run.sh godot --headless --path . -s res://tools/balance/run_balance.gd`. 사용법은 `tools/balance/README.md`.
- 서브에이전트를 띄우거나 시뮬레이션 스크립트를 새로 짜지 않는다. 명령을 돌려 나온 요약 표만 쓴다.
- 패르소나 규칙이 바뀌면 `tools/balance/personas.json` (값) 과 `aidlc-docs/balance/persona-rules.md` 를 같이 고친다. 게임 코드가 바뀌어 화면 쪽 흐름 (`dungeon_ui.gd` · `storage_room.gd`) 이 달라지면 `tools/balance/balance_sim.gd` 의 같은 자리를 고친다.
- 토큰이 들기 때문에 **자주 돌리지 않는다**: 큰 변경 (minor 버전) 때 사용자에게 먼저 묻고 돌린다. 숙련도는 항상 적용한다.
- 결과는 `aidlc-docs/balance/<날짜>/` 아래 문서에 기록한다.

## AI-DLC 감사 기록 (audit.md)

- 이 프로젝트는 AI-DLC 로 진행한다. **사용자 요청 하나마다** (스킬 · 단계 실행이 아닌 일반 수정 요청, 질문, 버그 보고 포함) `aidlc-docs/audit.md` 맨 끝에 기록을 하나 추가한다.
- 기록은 작업을 마친 뒤, 커밋하기 전에 쓴다. 같은 커밋에 audit.md 를 포함한다.
- 기존 기록을 고치거나 지우지 않는다. 항상 뒤에 붙인다.
- 형식:

```
---

## <요청 요약 제목>
**Timestamp**: <ISO 8601, +09:00>
**User Input**: "<사용자 입력 원문 그대로>"
**AI Response**: <무엇을 바꿨는지, 바꾼 파일, 검증 결과 (테스트 수 / 실패 수), 남은 것>
**Context**: <관련 단계 · 문서 (예: TEST.md B-1, 기획서 절 번호) 또는 "일반 수정 요청">
```

- 글머리표 (`- 일시:`, `- 요청:`) 형식은 쓰지 않는다. 시각은 실제 시각을 쓰고 지어내지 않는다.

## 수동 테스트 관리

[TEST.md의 수동 테스트 관리 규칙](TEST.md#향후-수동-테스트-관리-규칙)을 기능, 버그 수정, UI 변경을 마칠 때 적용한다. 사람의 확인이 필요한 항목과 미검증 조건은 TEST.md에 누적한다.

TEST.md 감사 시 AUTO_PASS, AGENT_PASS, HUMAN_REQUIRED, PARTIAL, FAIL, BLOCKED, NOT_TESTED, OUT_OF_SCOPE를 원문 ID 및 실행 근거와 함께 저장한다. 원본 체크는 사용자가 직접 확인할 때까지 유지한다.
