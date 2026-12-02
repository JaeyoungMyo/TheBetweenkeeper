# Application Design 통합 문서 — v1.3

**기준**: `requirements.md` (v1.3 반영, 승인 완료), `plans/application-design-plan.md` (AD1~AD6 추천 채택)
**구성**: `components.md`, `component-methods.md`, `services.md`, `component-dependency.md`

## 1. 설계 방향

- 기존 구조 유지: 오토로드 (전역 상태) + 순수 클래스 (규칙, PBT 대상) + 씬 노드 (화면과 입력).
- v1.3 변경은 다음 다섯 곳에 집중한다.
  1. **마을 판매**: 판매 퀘스트 대신 `VillageFlow` (분류별 최소치, 던전마다 증가)
  2. **긴급 요청**: 시작 판정 (`DungeonFlow.can_start_quest`), 구성 (`QuestRules`), 대기열 (`QuestController`), 시작 시 흩뿌림 (`DungeonManager._begin_quest`)
  3. **게임오버 · 쓰러짐**: 바닥 35 기준, 요청 실패는 쓰러짐만
  4. **경제**: SP 하나 (`EconomyManager`), 환생 포인트 합산 적립 (`MetaService.bank`)
  5. **도감과 저장**: 도감 기록 (`MetaService`, `CodexPanel`), 저장 시점 (던전 클리어 + 마을 종료)

## 2. 확정된 설계 결정 (AD1~AD6)

| 코드 | 결정 |
| --- | --- |
| AD1 A | 마을 판매는 `VillageFlow` (순수 클래스). DungeonUi 가 시작과 종료를 호출 |
| AD2 A | 요청 시작 판정은 `DungeonFlow.can_start_quest` 가 한다. QuestController 는 결과대로 시작 |
| AD3 A | 도감 기록은 `MetaService` 안에 둔다 (`meta.cfg`) |
| AD4 A | 마을 종료 시 저장은 DungeonUi 가 `SaveService.save_point("village_clear")` 로 호출 |
| AD5 A | 요청 대기열은 `QuestController` 가 가진다. 던전 시작 시 비운다 |
| AD6 A | 기존 설계 문서 (v1.0) 는 이번 문서로 대체한다. 요약은 audit.md 에 남긴다 |

## 3. 구현 차이 (설계 → 구현 작업 목록)

| 항목 | 현재 코드 | 설계 목표 | 작업 |
| --- | --- | --- | --- |
| 요청 시작 판정 | 세 번째 전투부터 (시간 판정 없음) | `DungeonFlow.can_start_quest` 추가 | 신규 메서드 |
| 운반 개수 | 기본 2, 최대 12 (`CarryRules.MAX_BAG`, `ItemManager.bag_size`) | 기본 1, 증강 · 스킬 합쳐 최대 15 | 상수와 초기값 변경, 테스트 갱신 |
| 저장 시점 | 던전 클리어 시 | + 마을 종료 시 (`village_clear`) | DungeonUi._finish_village 에 호출 추가 |
| 요청 구성 | 구현 완료 (물약 1 + 현존 비잡템, 부족 시 빈 배열) | 동일 | 없음 |
| 대기열 | 구현 완료 (`deferred`) | 동일 | 없음 |

## 4. 검증 기준

- 요청 시작 판정은 순수 함수이므로 PBT 로 검증한다 (남은 시간 ≥ 제한 시간이면 시작, 아니면 시작 안 함).
- 요청 구성은 PBT 로 검증한다 (수량 초과 없음, 물약 1개 포함, 잡템 없음, 부족 시 빈 배열).
- 저장 왕복 (SaveData capture → restore) 은 PBT 로 검증한다.
- 판 적립 중복 방지는 PBT 로 검증한다.
