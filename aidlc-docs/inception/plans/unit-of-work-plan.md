# Unit of Work 계획 (v1.3 반영, Part 1 Planning)

**기준**: `requirements.md` (v1.3, 승인), `execution-plan.md` (승인), `application-design/` (v1.3 설계, 승인 요청 중)
**기존 unit (v1.0)**: U1 창고 · 조작, U2 성장 · 경제, U3 던전 · 요청, U4 상점, U5 저장 · 플랫폼. v1.3 에서 U4 와 U5 의 범위가 바뀌었다.

## 체크리스트

- [x] unit 목록과 소유 범위 확정
- [x] 기능 요구사항 (FR-01~FR-59) 을 unit 에 배정
- [x] 스토리 (US) 를 unit 에 배정 (v1.3 에서 바뀐 스토리 표시)
- [x] 의존성과 구현 순서 확정
- [x] Functional Design 대상 unit 확정

## 변경 요약

| 기존 unit | v1.3 범위 | 변경 |
| --- | --- | --- |
| U1 창고 · 조작 | 이동, 줍기, 선반, 칸 적재, 무게, 여러 개 꺼내기, 드롭 | 이름 유지. 마우스 입력 제거 (키보드 전용) |
| U2 성장 · 경제 | SP, 증강 12종 (상점, 가격, 리롤), 스킬 10종, 환생 포인트 합산, 스킬 초기화 | 골드 · EXP · 레벨업 제거. 도감 추가 (Q1) |
| U3 던전 · 요청 | 던전 흐름, 입고 (물약 고정), 긴급 요청 (시기, 구성, 대기열, 흩뿌림), 게임오버, 쓰러짐 | 요청 구성과 시기 판정 재설계 |
| U4 상점 | 판매 퀘스트 | **마을 판매** (VillageFlow, 분류별 최소치) 로 대체. 이름을 "마을 · 판매" 로 바꿈 |
| U5 저장 · 플랫폼 | 저장, 웹 빌드, 해상도 · 언어 | 웹 제외 (RQ3 A). 이름을 "저장 · 설정" 으로 바꿈 (Q2) |

## 질문

각 질문의 [Answer]: 에 알파벳을 적어 주세요. 추천 기본값은 각 질문 끝에 표시했습니다.

## UG-Q1. 도감의 소속
도감 (CodexPanel, 기록) 을 어느 unit 에 둘지 정해야 합니다.
A) U2 성장 · 경제 에 포함 (추천: 기록이 MetaService 에 있고 영구 진행과 묶여 있다)
B) 별도 unit U6 도감
X) Other (please describe after [Answer]: A (추천 채택: 사용자 "모두 추천으로 진행")

[Answer]:

## UG-Q2. U5 의 이름과 범위
웹 빌드가 빠졌으므로 U5 를 어떻게 할지 정해야 합니다.
A) "저장 · 설정" 으로 이름을 바꾸고 저장과 설정 (해상도, 언어, 튜토리얼 완료 표시) 만 남긴다 (추천)
B) U5 를 없애고 저장은 U1 과 U3 에 나눈다
X) Other (please describe after [Answer]: A (추천 채택: 사용자 "모두 추천으로 진행")

[Answer]:

## UG-Q3. 구현 순서
이미 대부분 구현되어 있어서, unit 순서를 어떻게 잡을지 정해야 합니다.
A) 현재 구현 순서 유지 (U1 → U2 → U3 → U4 → U5), 각 unit 은 "검증과 변경" 중심으로 진행 (추천)
B) 던전 · 요청 (U3) 을 먼저 처리하고, 그 다음 마을 · 판매 (U4)
X) Other (please describe after [Answer]: A (추천 채택: 사용자 "모두 추천으로 진행")

[Answer]:

## UG-Q4. Functional Design 대상
기능 설계를 어느 unit 에 적용할지 정해야 합니다. 조건부 단계입니다.
A) U3 던전 · 요청 (요청 시기 판정, 구성, 대기열) 과 U4 마을 · 판매 (분류별 최소치 표) 만 (추천: 규칙이 가장 복잡한 두 unit)
B) 전체 unit
X) Other (please describe after [Answer]: A (추천 채택: 사용자 "모두 추천으로 진행")

[Answer]:

## UG-Q5. 구현 상태의 반영 방식
unit 을 "새로 만들기" 로 볼지, "이미 있는 코드의 검증과 변경" 으로 볼지 정해야 합니다.
A) 검증과 변경으로 본다. 각 unit 에 "이미 구현된 것" 과 "남은 변경" 을 나눠 적는다 (추천)
B) 처음부터 새로 쓰는 것처럼 unit 을 정의한다
X) Other (please describe after [Answer]: A (추천 채택: 사용자 "모두 추천으로 진행")

[Answer]:

## 다음 단계 (승인 후)

답변을 채우면 답변을 분석하고, 필요하면 후속 질문을 드립니다. 모호함이 없으면 unit 산출물 (unit-of-work.md, unit-of-work-dependency.md, unit-of-work-story-map.md) 을 만듭니다.
