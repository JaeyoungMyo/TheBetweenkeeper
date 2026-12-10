# U3 던전 · 요청 — 도메인 엔티티 (v1.3)

| 엔티티 | 주요 속성 | 설명 |
| --- | --- | --- |
| DungeonFlow | dungeon_no, battle_total, battle_index, quest_battles, state (READY, IN_BATTLE, 완료, 게임오버) | 던전 한 개의 진행 |
| DungeonConfig (DungeonTable) | battle_min, battle_max, intake_min, intake_max, intake_kinds, quest_count, quest_quantity, quest_reward_sp, quest_time_limit_sec, intake_potion_ratio, boss_* · midboss_* (line_max 는 0.12.0 에 없앰) | `dungeons.json` 의 한 행 |
| Quest | lines [{item_kind, required, delivered}], time_limit, reward_sp, status (진행, 성공, 실패) | 긴급 요청 한 개 |
| QuestController | quest, pending (대기열), delivery | 요청 진행과 대기열 |
| DeliverySpace | items | 전달 영역 아이템 |
| ItemInstance | instance_id, data (ItemData), state (INCOMING, STORED, CARRIED, DELIVERED, SOLD), world_position | 아이템 개체 (U1 소유, U3 가 읽고 상태 변경) |
| ItemData | item_id, category, weight, display_name | 아이템 종류 (U1 소유) |
| FailureCounter | count | 쓰러짐 횟수 (게임오버 판정에는 쓰지 않는다) |

## 관계
- DungeonFlow 1 — N 전투. 전투마다 입고 N 개 아이템 (ItemInstance).
- QuestController 1 — 0..1 진행 중 Quest, N 대기 spec.
- Quest 1 — N 줄. 줄 → ItemData 의 item_id 로 연결.
- DeliverySpace 는 ItemInstance 를 보관 (상태 DELIVERED).
