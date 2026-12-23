# 컴포넌트 의존성 (Component Dependency) — v1.3

## 의존 방향 (화살표 = 호출 · 참조)

```
씬 노드 (StorageRoom, DungeonUi, PauseMenu, MainMenu, SkillPanel, GrowthUi, CodexPanel)
   │ 호출 (명령)           ▲ 신호 (결과)
   ▼                      │
오토로드 (DungeonManager, EconomyManager, ItemManager, MetaService, SaveService)
   │ 소유 · 호출
   ▼
순수 클래스 (DungeonFlow, QuestController, QuestRules, VillageFlow, VillageRules, AugmentPool, CarryRules, SaveData)
   │ 읽기
   ▼
데이터 (data/*.json, data/*.tres)
```

규칙:
- 순수 클래스는 씬 노드를 참조하지 않는다 (PBT 대상 유지). 단, `VillageFlow` · `EconomyManager.buy_offer` 의 `room` 인자는 기존 호환을 위해 허용한다.
- 씬 노드는 오토로드의 신호를 받아 표시만 한다.
- `EconomyManager` 만 SP 를 바꾼다 (NFR-03).
- `MetaService` 는 영구 값만 가진다. 판 값은 `EconomyManager` 가 가진다.

## 의존성 매트릭스 (호출 가능 여부)

| 호출 측 → 대상 | DungeonManager | EconomyManager | ItemManager | MetaService | SaveService | VillageFlow | QuestController |
| --- | --- | --- | --- | --- | --- | --- | --- |
| DungeonUi | 호출 | 호출 | 호출 | 호출 | 호출 | 호출 | - |
| StorageRoom · PlayerController | 호출 | - | 호출 | - | - | - | - |
| PauseMenu · MainMenu · SkillPanel | - | - | - | 호출 | 호출 | - | - |
| CodexPanel | - | - | - | 읽기 | - | - | - |
| DungeonManager | - | 호출 | 호출 | 호출 | 호출 | - | 호출 |
| EconomyManager | - | - | 호출 | 호출 | - | - | - |
| QuestController | - | - | - | - | - | - | - |
| VillageFlow | - | 호출 (SP 추가) | - | - | - | - | - |

## 통신 패턴

- **명령**: 씬 → 오토로드 (메서드 호출)
- **결과 알림**: 오토로드 → 씬 (신호: `quest_started`, `delivery_changed`, `delivery_scattered`, `hero_collapsed`, `floor_overflow`, `save_failed`)
- **데이터 흐름 (요청 시작)**:
  `DungeonUi → DungeonManager.start_battle → DungeonFlow.can_start_quest → QuestController.spawn → _begin_quest → (신호) delivery_scattered → DungeonUi._on_delivery_scattered → 바닥 배치`
- **데이터 흐름 (마을 종료)**:
  `DungeonUi._finish_village → VillageFlow.close → SaveService.save_point("village_clear") → DungeonManager.start_dungeon(다음)`
- **데이터 흐름 (판 종료)**:
  `게임오버 또는 클리어 → MetaService.bank(SP + 환생 포인트) → SaveService.delete_save (새 게임 시)`

## 순환 방지

- `EconomyManager` → `MetaService` 는 한 방향 (도감 기록, 적립). `MetaService` 는 `EconomyManager` 를 호출하지 않는다.
- `DungeonManager` → `VillageRules` (설정 읽기) 는 허용. `VillageRules` 는 던전 관리자를 참조하지 않는다.
