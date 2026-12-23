# U3 던전 · 요청 — Functional Design 계획 (v1.3)

**기준**: `unit-of-work.md` (U3), `unit-of-work-story-map.md` (US-11~17, SYS-01 관련), `requirements.md` (FR-14 ~ FR-31)
**목표**: 요청 시작 판정 (`DungeonFlow.can_start_quest`) 과 요청 규칙을 확정하고, 비즈니스 규칙 문서를 만든다.

## 체크리스트
- [ ] 요청 시작 판정 규칙 확정
- [ ] 요청 구성 · 대기열 · 흩뿌림 규칙 확인
- [ ] 게임오버 · 쓰러짐 규칙 확인
- [ ] 산출물 작성 (business-logic-model, business-rules, domain-entities)

## 현재 구현 요약
- 요청은 세 번째 전투부터 전투 시작 때 확인한다. 시간 판정은 없다.
- 구성은 물약 1 + 현존 비잡템 (부족하면 빈 배열, 대기열).
- 흩뿌림은 요청 시작 시 전달 영역을 바닥으로 되돌린다.
- 게임오버는 바닥 아이템 수 (40 + 증강 + 스킬) 기준, 매 프레임 확인.

## 질문

### FD3-Q1. 요청 시작 판정식
"남은 전투 시간이 제한 시간을 채울 때" 를 어떻게 계산할지 정해야 합니다.
A) (현재 전투의 남은 시간) + (남은 전투 수 × 전투 길이) ≥ 제한 시간 (추천)
B) 남은 전투 수 ≥ 2 인 고정 규칙
X) Other (please describe after [Answer]: A (추천 채택: 사용자 "모두추천")

[Answer]:

### FD3-Q2. 전투 길이 값
전투 길이 (초) 의 출처를 정해야 합니다. 현재는 dungeon_ui 의 상수 (16초) 가 있습니다.
A) 상수 16초 사용, 던전마다 같음 (추천)
B) 던전별 설정값으로 분리 (`dungeons.json`)
X) Other (please describe after [Answer]: A (추천 채택: 사용자 "모두추천")

[Answer]:

### FD3-Q3. 요청 시작 확인 시점
요청을 언제 확인해 시작할지 정해야 합니다.
A) 전투가 시작될 때만 확인 (추천: 현재 구조 유지)
B) 전투 중 일정 간격마다 확인
X) Other (please describe after [Answer]: A (추천 채택: 사용자 "모두추천")

[Answer]:

### FD3-Q4. 게임오버 확인 시점
A) 매 프레임 확인 (추천: 현재 유지)
B) 입고와 흩뿌림 직후에만 확인
X) Other (please describe after [Answer]: A (추천 채택: 사용자 "모두추천")

[Answer]:

### FD3-Q5. 요청 대기열의 기한
대기 중인 요청이 던전 끝날 때까지 시작되지 못하면 어떻게 할지 정해야 합니다 (RQ5 A: 버림).
A) 던전 끝나면 버린다. 다음 던전으로 넘기지 않는다 (추천, RQ5 A)
B) 다음 던전 첫 전투까지 유지
X) Other (please describe after [Answer]: A (추천 채택: 사용자 "모두추천")

[Answer]:

## 답변 후 진행
모든 [Answer]: 가 채워지면 모호함을 분석하고, 산출물 (business-logic-model.md, business-rules.md, domain-entities.md) 을 `aidlc-docs/construction/u3-dungeon-requests/functional-design/` 에 만듭니다.
