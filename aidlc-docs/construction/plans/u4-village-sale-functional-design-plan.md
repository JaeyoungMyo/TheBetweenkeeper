# U4 마을 · 판매 — Functional Design 계획 (v1.3)

**기준**: `unit-of-work.md` (U4), `unit-of-work-story-map.md` (US-18 변경, 신규 후보), `requirements.md` (FR-32 ~ FR-38), 기획서 v1.3 6절
**목표**: 마을 판매 규칙 (분류별 최소치, 제한 시간, 판매 SP) 을 확정하고 비즈니스 규칙 문서를 만든다.

## 체크리스트
- [ ] 최소치 표와 판정 기준 확정
- [ ] 제한 시간 공식 확정
- [ ] 판매 SP 와 종료 처리 확정
- [ ] 산출물 작성 (business-logic-model, business-rules, domain-entities)

## 현재 구현 요약
- 던전 종료 후 마을 방문. 전달 선반에 넣은 아이템을 분류별 보유량이 최소치를 넘는 만큼 판다.
- 최소치는 던전 번호별 표 (`village.json` `sell_reserve_by_dungeon`, 10 이후 마지막 값).
- 제한 시간 = 던전 아이템 평균 × 2.5초, 최소 30초, 튜토리얼 120초.
- 판매 아이템 5개마다 SP 1. 종료 시 남은 아이템은 맵으로 복귀.

## 질문

### FD4-Q1. 최소치 판정 기준 (보유량 범위)
"보유량" 을 어디까지 셀지 정해야 합니다.
A) 보관 · 바닥 · 손 · 전달 영역 전체 (추천: 현재 구현)
B) 전달 영역 (판매 대상) 만
X) Other (please describe after [Answer]: tag below)

[Answer]:

### FD4-Q2. 최소치 표
던전별 최소치 표의 값을 어떻게 할지 정해야 합니다 (기획서 6.2).
A) 기획서 6.2 표 그대로 (추천)
B) 표를 바꾼다 (값을 알려 줌)
X) Other (please describe after [Answer]: tag below)

[Answer]:

### FD4-Q3. 제한 시간 공식
A) 아이템 평균 × 2.5초, 최소 30초, 튜토리얼 120초 (추천: 현재 구현)
B) 던전마다 고정 시간
X) Other (please describe after [Answer]: tag below)

[Answer]:

### FD4-Q4. 판매 SP 비율
A) 판매 5개마다 SP 1 (추천: 현재 구현)
B) 판매 가치에 따른 SP
X) Other (please describe after [Answer]: tag below)

[Answer]:

### FD4-Q5. 시간 만료 시 전달 영역 아이템
A) 맵으로 되돌린다 (추천: 현재 구현, 기획서 6.1)
B) 최소치 밖의 아이템만 판매하고 나머지는 전달 영역에 남긴다
X) Other (please describe after [Answer]: tag below)

[Answer]:

## 답변 후 진행
모든 [Answer]: 가 채워지면 모호함을 분석하고, 산출물을 `aidlc-docs/construction/u4-village-sale/functional-design/` 에 만듭니다.
