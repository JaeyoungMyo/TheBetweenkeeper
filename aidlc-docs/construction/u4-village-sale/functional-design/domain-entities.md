# U4 마을 · 판매 — 도메인 엔티티 (v1.3)

| 엔티티 | 주요 속성 | 설명 |
| --- | --- | --- |
| VillageFlow | state (SELL, DONE), time_left, sold, sp, output (DeliverySpace), config | 한 번의 마을 방문 |
| VillageRules | (static) load_config(dungeon_no), reserve_for, keep_text, time_limit | 판매 규칙 계산 |
| SellPolicy (config 의 행) | 분류 → 최소 수량 (sell_reserve_by_category) | 던전 번호별 최소치 |
| DeliverySpace | items | 전달 영역 (U3 와 공유) |
| ItemInstance | state (DELIVERED → SOLD 또는 INCOMING), data.category, data.item_id | 판매 대상 개체 (U1 소유) |
| EconomyManager | run_sp | SP 적립 (U2 소유) |

## 관계
- VillageFlow 1 — 1 DeliverySpace (판매 대상)
- VillageFlow 1 — 1 SellPolicy (던전 번호로 선택)
- VillageFlow → EconomyManager: 판매 SP 추가 (U2 소유 값, U4 는 호출만)
