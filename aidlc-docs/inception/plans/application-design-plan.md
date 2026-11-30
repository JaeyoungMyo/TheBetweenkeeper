# Application Design 계획 (v1.3 반영)

**기준**: `requirements.md` (v1.3 반영, 승인 완료), `execution-plan.md` (승인 완료)
**기존 설계**: `aidlc-docs/inception/application-design/` (v1.0 기준, GameManager · GoldManager 등 v1.3 과 맞지 않는 항목 포함). 이번 단계에서 v1.3 기준으로 다시 쓴다.

## 체크리스트

- [x] 컴포넌트 정의와 책임 (components.md)
- [x] 메서드 시그니처 (component-methods.md)
- [x] 서비스 정의와 오케스트레이션 (services.md)
- [x] 의존 관계와 통신 패턴 (component-dependency.md)
- [x] 설계 완전성과 일관성 검증
- [x] 통합 문서 (application-design.md)

## 변경 대상 (v1.3)

| 영역 | 변경 |
| --- | --- |
| 마을 판매 | 판매 퀘스트 → 마을 판매 (전달 선반, 분류별 최소 수량, 던전마다 증가) |
| 긴급 요청 | 세 번째 전투부터, 남은 전투 시간으로 시작 판정, 후보 부족 시 대기열, 시작 시 전달 영역 흩뿌림 |
| 게임오버 · 쓰러짐 | 바닥 40 기준 (증강 · 스킬로 증가). 요청 실패는 쓰러짐만 |
| 경제 | 골드 · EXP 제거. SP 하나 (EconomyManager). 환생 포인트는 판 종료 때 SP 와 합쳐 영구 포인트로 적립 |
| 도감 | 새 화면. 획득 기록 저장 |
| 저장 | 던전 클리어 시 + 마을 판매 종료 시 |
| 운반 | 기본 1, 증강 · 스킬 합쳐 최대 15 |

## 질문 (Application Design 질문)

각 질문의 [Answer]: 에 알파벳을 적어 주세요. 기타는 X 를 고르고 설명을 붙여 주세요.

## AD1. 마을 판매 컴포넌트의 위치
마을 판매 흐름 (제한 시간, 분류별 최소 수량, 판매 SP) 을 어느 컴포넌트가 맡을지 정해야 합니다.
A) 현재 구현처럼 `VillageFlow` (순수 클래스) 로 두고, 던전 화면 (DungeonUi) 이 시작과 종료를 호출
B) `DungeonManager` 안에 판매 흐름을 둠
C) 새 오토로드 `VillageManager` 로 분리
X) Other (please describe after [Answer]: A (추천 채택: 사용자 "모두 추천으로 진행")

[Answer]:

## AD2. 긴급 요청 시작 판정의 위치
"남은 전투 시간이 제한 시간을 채울 때만 시작" 판정을 누가 할지 정해야 합니다.
A) `DungeonFlow` 가 남은 전투 시간을 계산해 "시작 가능" 을 알려 주고, `QuestController` 는 그 결과대로 시작
B) `QuestController` 가 전투 시간 정보를 받아 스스로 판정
X) Other (please describe after [Answer]: A (추천 채택: 사용자 "모두 추천으로 진행")

[Answer]:

## AD3. 도감 기록의 위치
얻은 아이템 · 스킬 · 증강 기록을 어디에 둘지 정해야 합니다.
A) `MetaService` 안에 둠 (현재 구현, `meta.cfg` 에 저장)
B) 새 오토로드 `CodexService` 로 분리 (같은 파일 또는 별도 파일)
X) Other (please describe after [Answer]: A (추천 채택: 사용자 "모두 추천으로 진행")

[Answer]:

## AD4. 저장 호출의 책임
마을 판매가 끝날 때 저장하는 호출을 누가 맡을지 정해야 합니다.
A) 던전 화면 (DungeonUi) 이 마을 종료 시점에 `SaveService` 를 호출 (현재 던전 클리어 저장과 같은 패턴)
B) 마을 흐름이 종료 신호를 내고, `DungeonManager` 가 저장
X) Other (please describe after [Answer]: A (추천 채택: 사용자 "모두 추천으로 진행")

[Answer]:

## AD5. 요청 대기열의 소유
후보가 모자라 대기 중인 요청을 어디서 보관할지 정해야 합니다. 던전이 끝나면 버립니다 (RQ5 A).
A) `QuestController` 가 보관하고, 던전 시작 때 비움 (현재 구현)
B) `DungeonManager` 가 보관
X) Other (please describe after [Answer]: A (추천 채택: 사용자 "모두 추천으로 진행")

[Answer]:

## AD6. 기존 설계 문서 처리
기존 `application-design/` 의 v1.0 내용 (GameManager, GoldManager 등) 을 어떻게 할지 정해야 합니다.
A) v1.3 기준으로 전부 다시 쓰고, 기존 내용은 `audit.md` 에 요약만 남김 (추천)
B) 기존 파일을 유지하고, v1.3 변경 부분을 새 파일 `application-design-v1.3-delta.md` 로 덧붙임
X) Other (please describe after [Answer]: A (추천 채택: 사용자 "모두 추천으로 진행")

[Answer]:
