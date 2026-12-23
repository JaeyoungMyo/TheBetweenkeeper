# BAL-01-03 영구 스킬 대응표

- 기준: `data/skills/skills.json` (27종, 선행 · 비용 · 값 · 효과), 게임 `autoload/meta_service.gd` 및 호출처, 시뮬레이터 `tools/balance/balance_sim.gd` · `tools/balance/personas.json`
- 작성일: 2026-12-16 · 판정 기준: **확인** = 게임 발동 호출처 확인, **메타 계산만 확인** = 수치 계산만 있고 발동 호출처 미확인, **시뮬레이터 참조** = `balance_sim.gd` 안 ID 언급 횟수 (0 이면 시뮬레이터 미반영)

## 1. 전체 대응표 (27종)

| ID | 이름 | 종류 | 선행 | 비용 (레벨별) | 값 (레벨별) | 효과 요약 (데이터) | 게임 발동 경로 | 판정 | 시뮬레이터 참조 |
|---|---|---|---|---|---|---|---|---|---|
| sp_gain | 획득 SP 증가 | passive | - | 1,4,8 | 10,20,30 | 판 종료 대상 SP +10% | storage_room, meta_service | 확인 | 1 |
| speed | 이동 속도 | passive | sp_gain | 4,8,12 | 15,30,45 | 이동 속도 +15% | player_controller, meta_service | 확인 | 1 |
| dash | 대시 (Shift) | active | speed | 8,16 | 5,3 | 대시 쿨타임 5초 | storage_room, meta_service | 확인 | 0 |
| pickup_skill | 줍기 범위 | passive | speed | 4,8,12,16 | 20,40,60,80 | 줍기 범위 +20% | meta_service | 메타 계산만 확인 | 0 |
| find_same | 같은 아이템 찾기 (1) | active | pickup_skill | 8,10,14 | 40,30,20 | 같은 아이템 찾기 · 쿨타임 40초 | storage_room | 확인 | 0 |
| quest_mark | 요청 물건 표시 | passive | find_same | 16 | 1 | 긴급 요청 물건을 노랗게 표시 | dungeon_ui:405 (quest_mark_on) | 확인 | 0 |
| light_step | 경쾌한 발걸음 | passive | dash | 10,20 | 20,20 | 대시 직후 속도 +20% (2초) | player_controller:189,146, meta_service:194 | 확인 (ctx 경로 포함) | 0 |
| swift_delivery | 신속한 배달 | passive | light_step | 6,12,18 | 10,20,30 | 긴급 요청 중 속도 +10% | player_controller ctx, meta_service:196 | 확인 (ctx quest) | 0 |
| fail_limit | 쓰러짐 피해 감소 | passive | sp_gain | 12,24,36 | 40,30,20 | 쓰러짐 시 바닥 낙하 40% (기본 50%) | meta_service | 메타 계산만 확인 | 0 |
| time_bonus | 요청 제한시간 증가 | passive | fail_limit | 6,12,18 | 3,6,9 | 일반 요청 +3초 | meta_service | 메타 계산만 확인 | 0 |
| floor_skill | 게임오버 완화 | passive | fail_limit | 10,20,30 | 5,10,15 | 바닥 한도 +5개 | meta_service | 메타 계산만 확인 | 0 |
| sleep_time | 수면 시간 증가 | passive | floor_skill | 8,16,24 | 10,20,30 | 수면 시간 +10초 | dungeon_flow | 확인 | 0 |
| boss_time | 보스 요청 시간 증가 | passive | time_bonus | 6,9,12,15,18 | 2,4,6,8,10 | 보스 요청 +2초 | meta_service | 메타 계산만 확인 | 0 |
| guard | 기적의 보호막 | passive | sleep_time | 30 | 1 | 판당 최초 긴급 실패 낙하 무효 1회 | dungeon_manager | 확인 | 1 |
| time_stop | 시간 정지 | active | boss_time | 15,25,40 | 3,4,5 | 3초 정지 · 쿨타임 90초 | dungeon_manager, storage_room | 확인 | 1 |
| bag_skill | 가방 확장 | passive | sp_gain | 8,16,24 | 2,4,6 | 손에 드는 개수 +2 | item_manager:35 | 확인 | 0 (ItemManager 경유 간접) |
| shelf_skill | 선반 추가 | passive | bag_skill | 12,24 | 1,2 | 판 시작 시 선반 +1 | storage_room | 확인 | 1 |
| slot_skill | 선반 칸 추가 | passive | shelf_skill | 8,16,24 | 1,2,3 | 모든 선반 칸 +1 (선반당 최대 6칸) | storage_room | 확인 | 1 |
| sort_master | 정리의 달인 | passive | bag_skill | 6,12,18 | 10,20,30 | 조건 달성 시 속도 +10% | meta_service:198, player_controller:146 | 부분 확인 (ctx sort_fast 설정 경로 미확인) | 0 |
| auto_sort | 자동 정리 | active | sort_master | 12 | 40 | 보자기 아이템을 선반에 정리 · 쿨타임 40초 | storage_room | 확인 | 2 |
| auto_sort_cd | 자동 정리 쿨타임 | passive | auto_sort | 8,12,16 | 35,30,25 | 쿨타임 35초 | meta_service | 메타 계산만 확인 | 0 |
| temp_store | 임시 보관함 | passive | slot_skill | 12,24,36 | 3,5,7 | 보관 3개 · 15초 · 쿨타임 120초 | dungeon_manager:250,358,373 | 확인 | 0 |
| auto_pick | 자동 줍기 | active | sp_gain | 12 | 1 | 가까운 바닥 아이템 1개 · 쿨타임 30초 | storage_room | 확인 | 3 |
| auto_pick_count | 자동 줍기 개수 | passive | auto_pick | 10,20,30 | 2,3,4 | 한 번에 2개 | meta_service | 메타 계산만 확인 | 0 |
| auto_pick_cd | 자동 줍기 쿨타임 | passive | auto_pick | 6,10,14,18 | 26,22,18,14 | 쿨타임 26초 | meta_service | 메타 계산만 확인 | 0 |
| sell_auto | 판매 자동화 | passive | sp_gain | 10,20,30 | 2,4,6 | 마을 방문 시 2개씩 자동 판매 | dungeon_ui:971 | 확인 (호출처) | 0 |
| reroll_free | 리롤 무료 | passive | sp_gain | 8,16,24 | 1,2,3 | 판마다 리롤 무료 1회 | meta_service | 메타 계산만 확인 | 0 |

## 2. 요약

| 구분 | 개수 | 비고 |
|---|---|---|
| 발동 경로 확인 | 17 | |
| 부분 확인 | 1 | sort_master (ctx 설정 경로 미확인) |
| 메타 계산만 확인 | 9 | pickup_skill, fail_limit, time_bonus, floor_skill, boss_time, auto_sort_cd, auto_pick_count, auto_pick_cd, reroll_free |
| 시뮬레이터 참조 0 (미반영 가능) | 16 | 판정이 '확인'이어도 시뮬레이터가 모델링하지 않으면 미반영 |

## 3. 보고된 누락 3종 확인 결과

| ID | 게임 발동 | 시뮬레이터 | 결론 |
|---|---|---|---|
| temp_store | `dungeon_manager.gd:250` 바닥 한도 판정 직전 자동 보관 (확인) | 0 | 게임에는 구현됨. **시뮬레이터 누락 확정** |
| sort_master | `meta_service.gd:198` 가속 계산은 있으나 `sort_fast` 값이 `player_controller.gd:146` 에서만 전달 (`_sort_left` 설정 경로 미확인) | 0 | 게임 구현 여부 부분 확인, 시뮬레이터 누락 |
| light_step | `player_controller.gd:189` 대시 직후 지속 시간, `meta_service.gd:194` 가속 (확인) | 0 | 게임에는 구현됨. **시뮬레이터 누락 확정** |

## 4. 시뮬레이터 현황

- 구매 순서는 `personas.json` 의 `skills` 목록으로 정한다. 초보 순서는 12종 (`sp_gain`, `fail_limit`, `auto_pick`, `speed`, `floor_skill`, `dash`, `guard`, `time_stop`, `swift_delivery`, `temp_store`, `sort_master`, `light_step`) 이다.
- 27종 중 15종은 초보 순서에도 없다. 전체 해금 측정에는 전체 순서가 필요하다 (BAL-01-03 3.4 캠페인 측정 범위에서 처리).
- 시뮬레이터 `balance_sim.gd` 는 `ID` 기준으로 효과를 모델링하지 않고, 상당수 효과는 게임 `MetaService` 계산을 직접 쓰는지 미확인 (확인 필요).

## 5. 미확인 · 제한 (기록만, 수치 변경 없음)

- 발동 조건 · 쿨타임 · 지속 시간의 실제 적용은 호출처별로 세부 확인하지 않았다.
- 구매 우선순위는 행동 정책이므로 대표 승인 대상으로 분리한다.
- 판정 '확인'은 호출처 존재 확인이며 효과 수치의 정확성 검증이 아니다.
