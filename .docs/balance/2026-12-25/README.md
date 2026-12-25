# 2026-12-25: V4 스킬 트리 기준 페르소나 10캠페인 (SKILL-TREE-01-PERSONA-01)

- 게임 버전 0.45.1 (효과 · 비용 · 선행은 V4 최신 `skills.json`)
- 실행: `PERSONA=<beginner|regular|master> CAMPAIGNS=10 OUT=<파일> tools/isolated_run.sh godot --headless --path . -s res://tools/balance/run_balance.gd` (MODE 기본 `first`, 시드 기본 20261600)
- 서브에이전트 미사용: CLAUDE.md 의 밸런스 시뮬레이션 규칙 (고정 시뮬레이터만 사용) 을 따랐다

| 페르소나 | 클리어 | 클리어까지 환생 중앙값 | 시간 중앙값 | 게임오버 최다 던전 |
|---|---|---|---|---|
| 초보 (cheapest) | 10/10 | 14.0 | 5.96 h | D5 (33) |
| 일반 (balanced) | 10/10 | 9.0 | 4.51 h | D5 (23) |
| 숙련 (efficient) | 10/10 | 4.0 | 2.43 h | D5 (14) |

- 상세 표: `persona-*-10camp.md`
- 이 결과는 V4 구조 (0.45.1) 기준 기록이다. 과거 결과 (`2026-12-*`) 와 직접 비교하는 수치 (환생 · 시간) 는 버전 차이가 섞여 있어 같은 기준이 아니다.
- 시뮬레이터 상태 확인용 기록이며 밸런스 수치 변경 판단 근거가 아니다.
