# 서비스와 오케스트레이션 (Services) — v1.3

Godot 구현에서 서비스는 오토로드와 그 위의 흐름 (순수 클래스) 이 맡는다. 화면은 신호를 받아 표시만 한다.

## S1. 던전 서비스 (DungeonManager)
- **책임**: 던전 시작 → 전투 반복 → 던전 종료 → 마을. 게임오버 판정. 요청 시작 조율.
- **오케스트레이션 (전투 시작)**:
  1. `DungeonFlow.begin_battle()` 으로 이번 전투의 요청 수 확인
  2. 요청마다 `DungeonFlow.can_start_quest(남은 전투 시간, 제한 시간)` 확인 (AD2 A). 불가하면 대기열 유지
  3. 가능하면 `QuestController.spawn(spec, _quest_items(), rng)`
  4. 시작되면 `_begin_quest()`: 알림, 전달 영역 아이템 흩뿌림 (`delivery_scattered`)
  5. 결과 (성공, 실패) 를 화면에 전달
- **오케스트레이션 (전투 종료)**: `DungeonFlow.finish_battle()` → 입고 (`intake_pool`, 물약 고정) → 전투 SP → 던전 클리어 시 `SaveService.save_point("dungeon_clear")`
- **게임오버**: 바닥 (입고 대기) 아이템 수가 `DungeonFlow` 기준 (35 + 증강 + 스킬) 을 넘으면 `game_over` 신호

## S2. 요청 서비스 (QuestController + QuestRules)
- **책임**: 요청 구성, 진행, 성공 · 실패, 대기열
- **규칙**: 구성은 물약 1개 + 현존 비잡템 (수량만큼). 후보 부족이면 구성하지 않고 대기열에 둔다 (수량을 줄이지 않음)
- **실패**: 시간 초과 → 쓰러짐 (게임오버 아님). 쓰러짐 낙하는 DungeonUi 가 처리
- **대기열 (AD5 A)**: 던전 시작 시 비운다 (RQ5 A)

## S3. 마을 판매 서비스 (VillageFlow + VillageRules, AD1 A)
- **책임**: 제한 시간 동안 전달 선반의 아이템을 분류별 최소치 기준으로 판매, SP 계산
- **오케스트레이션**: DungeonUi 가 `open(override, dungeon_no)` 로 시작 → 입력마다 `on_output_changed` → 종료 (시간 만료 또는 Enter) 시 `close()`
- **저장 (AD4 A)**: DungeonUi 가 마을 종료 시 `SaveService.save_point("village_clear")` 호출 (RQ2 B)

## S4. 경제 서비스 (EconomyManager)
- **책임**: 판 SP 의 유일한 변경 지점, 증강 상점 (후보, 가격, 구매, 리롤), 환생 포인트 (증강 등급별)
- **오케스트레이션**: 증강 선택 → 횟수 증가 → 도감 기록 (`MetaService.record_augment`) → 등급별 환생 포인트

## S5. 영구 진행 서비스 (MetaService)
- **책임**: 영구 포인트 (SP + 환생 포인트 합산 적립, 판당 1회), 스킬 구매 · 초기화, 도감 기록 (AD3 A)
- **오케스트레이션**: 판 종료 (게임오버 또는 던전 10 클리어, 환생) → `bank(run_sp, run_id, rebirth_pts)`

## S6. 저장 서비스 (SaveService + SaveData)
- **책임**: 판 저장과 이어하기, 형식 검사, 손상 시 새 게임
- **저장 시점 (RQ2 B)**: 던전 클리어 시, 마을 판매 종료 시
- **저장 안 함**: 진행 중 요청, 대기열, 마을 판매 중 상태 (종료 시 판매 취소 허용, RQ2 B 에서 마을 종료 시 저장하므로 판매 결과는 남는다)
