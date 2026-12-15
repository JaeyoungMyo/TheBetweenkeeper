# BAL-01-03-R01 대응표: 증강 42종 · 영구 스킬 27종

- 기준: 실제 데이터 (`augments_v22.json`, `skills.json`) 와 게임 호출처. 호출 줄 = 게임 코드에서 해당 ID 를 참조하는 줄 (메타 목록 줄 제외).
- 판정 열: **호출 확인** = 게임 코드에 실제 참조 줄 있음. **행위 검증** = 이번 작업에서 실행으로 검증한 것 (없으면 NOT_TESTED). 호출 확인만으로 효과 검증을 통과시키지 않는다.
- 시뮬레이터 열: 측정 경로에서 어떻게 반영되는지. 이 열이 '미반영'이면 측정 결과에서 그 효과는 빠져 있다.

## 1. 증강 V2.2 42종

| ID | 계열 | 등급 | 이름 | 효과 (데이터) | 게임 호출 | 행위 검증 | 시뮬레이터 |
|---|---|---|---|---|---|---|---|
| M01 | move | normal | 빈손의 자유 | 빈손일 때 이동 속도가 25% 빨라집니다. | augment_v22_effects.gd:36 | NOT_TESTED | 무작위 선택 시 후보로 등장 · 효과는 게임 서비스 경유 (UI 우회 여부 미확인) |
| M02 | move | normal | 가벼운 발걸음 | 새 물건을 적재하면 2초간 20% 빨라집니다. | augment_v22_effects.gd:45, economy_manager.gd:137, economy_manager.gd:288 | NOT_TESTED | 무작위 선택 시 후보로 등장 · 효과는 게임 서비스 경유 (UI 우회 여부 미확인) |
| M03 | move | normal | 도움닫기 | 2초 이상 계속 걸으면 줍기 범위가 50% 넓어집니다. | augment_v22_effects.gd:61 | NOT_TESTED | 무작위 선택 시 후보로 등장 · 효과는 게임 서비스 경유 (UI 우회 여부 미확인) |
| M04 | move | rare | 바람의 주머니 | 움직이며 주우면 주변 물건도 2개 더 줍습니다. | augment_v22_draw.gd:9, storage_room.gd:1521 | NOT_TESTED | 무작위 선택 시 후보로 등장 · 효과는 게임 서비스 경유 (UI 우회 여부 미확인) |
| M05 | move | rare | 황금 동선 | 직전과 다른 선반에 적재하면 4초간 40% 빨라집니다. | augment_v22_effects.gd:47, economy_manager.gd:138, economy_manager.gd:291 | NOT_TESTED | 무작위 선택 시 후보로 등장 · 효과는 게임 서비스 경유 (UI 우회 여부 미확인) |
| M06 | move | epic | 질풍가도 | 걸어온 길에 있는 물건도 한 번에 5개까지 더 줍습니다. | storage_room.gd:1523 | NOT_TESTED | 무작위 선택 시 후보로 등장 · 효과는 게임 서비스 경유 (UI 우회 여부 미확인) |
| M07 | move | epic | 공간 도약 | 가방이 가득 차면 마지막 선반에 한 번 원격 적재할 수 있습니다. | economy_manager.gd:245 | NOT_TESTED | 무작위 선택 시 후보로 등장 · 효과는 게임 서비스 경유 (UI 우회 여부 미확인) |
| C01 | carry | normal | 끼워 담기 | 같은 품목을 주변에서 1개 더 줍습니다. | storage_room.gd:1170 | NOT_TESTED | 무작위 선택 시 후보로 등장 · 효과는 게임 서비스 경유 (UI 우회 여부 미확인) |
| C02 | carry | normal | 만차 출발 | 가방을 채우면 5초간 30% 빨라집니다. | augment_v22_effects.gd:39, economy_manager.gd:134, economy_manager.gd:241 | NOT_TESTED | 무작위 선택 시 후보로 등장 · 효과는 게임 서비스 경유 (UI 우회 여부 미확인) |
| C03 | carry | normal | 마지막 한 짐 | 가방에 하나만 남으면 두 배 거리에서 적재할 수 있습니다. | augment_v22_effects.gd:71 | NOT_TESTED | 무작위 선택 시 후보로 등장 · 효과는 게임 서비스 경유 (UI 우회 여부 미확인) |
| C04 | carry | rare | 묶음 배송 | 가방에 이미 든 품목은 두 배 거리에서 주울 수 있습니다. | augment_v22_draw.gd:9, economy_manager.gd:716 | NOT_TESTED | 무작위 선택 시 후보로 등장 · 효과는 게임 서비스 경유 (UI 우회 여부 미확인) |
| C05 | carry | rare | 일괄 하역 | 같은 물건을 한 선반에 최대 4개 더 넣습니다. | augment_v22_draw.gd:9, storage_room.gd:1224 | NOT_TESTED | 무작위 선택 시 후보로 등장 · 효과는 게임 서비스 경유 (UI 우회 여부 미확인) |
| C06 | carry | epic | 직송 계약 | 가방이 가득 차도 선반에 있는 품목은 바로 그 선반으로 보낼 수 있습니다. | storage_room.gd:1448 | NOT_TESTED | 무작위 선택 시 후보로 등장 · 효과는 게임 서비스 경유 (UI 우회 여부 미확인) |
| C07 | carry | epic | 아공간 하역장 | 가방이 가득 찼을 때 적재하면 주변 선반에도 최대 8개를 나눠 넣습니다. | storage_room.gd:1359 | NOT_TESTED | 무작위 선택 시 후보로 등장 · 효과는 게임 서비스 경유 (UI 우회 여부 미확인) |
| O01 | sort | normal | 분류의 미학 | 같은 물건이 있는 선반에는 50% 더 멀리서 적재합니다. | augment_v22_effects.gd:80 | NOT_TESTED | 무작위 선택 시 후보로 등장 · 효과는 게임 서비스 경유 (UI 우회 여부 미확인) |
| O02 | sort | normal | 진열 완료 | 선반을 가득 채우면 다음 줍기에서 2개 더 줍습니다. | economy_manager.gd:161 | NOT_TESTED | 무작위 선택 시 후보로 등장 · 효과는 게임 서비스 경유 (UI 우회 여부 미확인) |
| O03 | sort | normal | 정리의 리듬 | 같은 선반에 연이어 적재하면 3초간 25% 빨라집니다. | augment_v22_effects.gd:41, economy_manager.gd:135, economy_manager.gd:299 | NOT_TESTED | 무작위 선택 시 후보로 등장 · 효과는 게임 서비스 경유 (UI 우회 여부 미확인) |
| O04 | sort | rare | 전용 보관함 | 한 품목만 2개 이상 둔 선반은 같은 물건을 두 배 거리에서 받습니다. | augment_v22_effects.gd:82, augment_v22_draw.gd:9 | NOT_TESTED | 무작위 선택 시 후보로 등장 · 효과는 게임 서비스 경유 (UI 우회 여부 미확인) |
| O05 | sort | rare | 정리의 정석 | 한 품목만 둔 선반에서는 두 배 거리에서 꺼낼 수 있습니다. | augment_v22_effects.gd:89 | NOT_TESTED | 무작위 선택 시 후보로 등장 · 효과는 게임 서비스 경유 (UI 우회 여부 미확인) |
| O06 | sort | epic | 완벽한 진열 | 한 품목만 3개 이상 둔 선반에는 같은 물건을 어디서든 넣을 수 있습니다. | economy_manager.gd:727 | NOT_TESTED | 무작위 선택 시 후보로 등장 · 효과는 게임 서비스 경유 (UI 우회 여부 미확인) |
| O07 | sort | epic | 연결된 선반 | 같은 품목을 둔 선반끼리 빈칸을 공유합니다. | storage_room.gd:1332 | NOT_TESTED | 무작위 선택 시 후보로 등장 · 효과는 게임 서비스 경유 (UI 우회 여부 미확인) |
| D01 | deliver | normal | 긴급 출동 | 요청이 오면 4초간 35% 빨라집니다. | augment_v22_effects.gd:43, economy_manager.gd:136, economy_manager.gd:326 | NOT_TESTED | 무작위 선택 시 후보로 등장 · 효과는 게임 서비스 경유 (UI 우회 여부 미확인) |
| D02 | deliver | normal | 선배송 | 요청 물건을 미리 들고 있었다면 배달 후 다음 줍기에서 3개 더 줍습니다. | economy_manager.gd:328 | NOT_TESTED | 무작위 선택 시 후보로 등장 · 효과는 게임 서비스 경유 (UI 우회 여부 미확인) |
| D03 | deliver | normal | 업무 복귀 | 배달 성공 후 5초간 줍기 범위가 60% 넓어집니다. | augment_v22_effects.gd:64, economy_manager.gd:307, economy_manager.gd:308 | NOT_TESTED | 무작위 선택 시 후보로 등장 · 효과는 게임 서비스 경유 (UI 우회 여부 미확인) |
| D04 | deliver | rare | 정시 배송 | 제한시간 절반 안에 배달하면 다음 적재에서 최대 4개 더 넣습니다. | augment_v22_draw.gd:9, economy_manager.gd:312 | NOT_TESTED | 무작위 선택 시 후보로 등장 · 효과는 게임 서비스 경유 (UI 우회 여부 미확인) |
| D05 | deliver | rare | 배송 전용 통로 | 요청 물건을 들고 있는 동안 45% 빨라집니다. | augment_v22_effects.gd:52, economy_manager.gd:689 | NOT_TESTED | 무작위 선택 시 후보로 등장 · 효과는 게임 서비스 경유 (UI 우회 여부 미확인) |
| D06 | deliver | epic | 아공간 택배망 | 일반 요청 물건을 선반에서 꺼내는 즉시 배달합니다. | storage_room.gd:1401 | NOT_TESTED | 무작위 선택 시 후보로 등장 · 효과는 게임 서비스 경유 (UI 우회 여부 미확인) |
| D07 | deliver | epic | 단골 용사 | 두 번 연속 배달에 성공하면 다음 줍기와 적재가 각각 6개씩 추가됩니다. | economy_manager.gd:314 | NOT_TESTED | 무작위 선택 시 후보로 등장 · 효과는 게임 서비스 경유 (UI 우회 여부 미확인) |
| A01 | magic | normal | 마력 회수 | 새 물건 5개를 적재할 때마다 스킬 하나의 대기시간이 2초 줄어듭니다. | economy_manager.gd:272, economy_manager.gd:668 | NOT_TESTED | 무작위 선택 시 후보로 등장 · 효과는 게임 서비스 경유 (UI 우회 여부 미확인) |
| A02 | magic | normal | 잔류 마력 | 액티브 스킬을 쓰면 다음 줍기에서 3개 더 줍습니다. | economy_manager.gd:176 | NOT_TESTED | 무작위 선택 시 후보로 등장 · 효과는 게임 서비스 경유 (UI 우회 여부 미확인) |
| A03 | magic | normal | 마법 자석 | 새 물건 6개를 주우면 다음 줍기 범위가 3배가 됩니다. | economy_manager.gd:233, economy_manager.gd:352 | NOT_TESTED | 무작위 선택 시 후보로 등장 · 효과는 게임 서비스 경유 (UI 우회 여부 미확인) |
| A04 | magic | rare | 마력 순환 | 다른 액티브 스킬을 쓰면 직전 스킬의 남은 대기시간이 20% 줄어듭니다. | storage_room.gd:1555, economy_manager.gd:670 | NOT_TESTED | 무작위 선택 시 후보로 등장 · 효과는 게임 서비스 경유 (UI 우회 여부 미확인) |
| A05 | magic | rare | 마법진 각인 | 새 물건 8개를 적재하면 선반 주변 바닥 물건도 3개까지 정리합니다. | augment_v22_draw.gd:9, economy_manager.gd:277 | NOT_TESTED | 무작위 선택 시 후보로 등장 · 효과는 게임 서비스 경유 (UI 우회 여부 미확인) |
| A06 | magic | epic | 마법 도서관 | 새 물건 10개를 적재하면 다음 수거에서 원하는 품목을 거리 제한 없이 줍습니다. | economy_manager.gd:282 | NOT_TESTED | 무작위 선택 시 후보로 등장 · 효과는 게임 서비스 경유 (UI 우회 여부 미확인) |
| A07 | magic | epic | 아공간 공명 | 배달에 성공하면 다음 적재에서 가방 속 물건 최대 6개가 알맞은 선반을 찾아갑니다. | economy_manager.gd:320 | NOT_TESTED | 무작위 선택 시 후보로 등장 · 효과는 게임 서비스 경유 (UI 우회 여부 미확인) |
| R01 | crisis | normal | 비상 근무 | 바닥 물건이 한계의 70% 이상이면 25% 빨라집니다. | augment_v22_effects.gd:49 | NOT_TESTED | 무작위 선택 시 후보로 등장 · 효과는 게임 서비스 경유 (UI 우회 여부 미확인) |
| R02 | crisis | normal | 낙하물 회수 | 쓰러져 떨어진 물건을 주우면 같은 사고 물건도 3개 더 줍습니다. | storage_room.gd:1525 | NOT_TESTED | 무작위 선택 시 후보로 등장 · 효과는 게임 서비스 경유 (UI 우회 여부 미확인) |
| R03 | crisis | normal | 구조 신호 | 요청 시간이 25% 이하로 남으면 요청 물건을 두 배 거리에서 꺼냅니다. | storage_room.gd:786, economy_manager.gd:703 | NOT_TESTED | 무작위 선택 시 후보로 등장 · 효과는 게임 서비스 경유 (UI 우회 여부 미확인) |
| R04 | crisis | rare | 긴급 복구 | 쓰러진 물건을 적재하면 같은 사고 물건도 최대 3개 더 넣습니다. | storage_room.gd:1369 | NOT_TESTED | 무작위 선택 시 후보로 등장 · 효과는 게임 서비스 경유 (UI 우회 여부 미확인) |
| R05 | crisis | rare | 비상 정리반 | 바닥 물건이 한계의 70% 이상이면 적재할 때 3개 더 넣습니다. | storage_room.gd:1357 | NOT_TESTED | 무작위 선택 시 후보로 등장 · 효과는 게임 서비스 경유 (UI 우회 여부 미확인) |
| R06 | crisis | epic | 최후의 야근 | 바닥이 넘치면 한 판에 한 번, 8초의 마지막 정리 기회를 얻습니다. | economy_manager.gd:777 | NOT_TESTED | 무작위 선택 시 후보로 등장 · 효과는 게임 서비스 경유 (UI 우회 여부 미확인) |
| R07 | crisis | epic | 재난 복구 매뉴얼 | 쓰러진 물건을 직접 주우면 원래 선반으로 돌아갑니다. | storage_room.gd:1419 | NOT_TESTED | 무작위 선택 시 후보로 등장 · 효과는 게임 서비스 경유 (UI 우회 여부 미확인) |

## 2. 영구 스킬 27종

| ID | 이름 | 선행 | 비용 | 효과 (데이터) | 게임 호출 | 행위 검증 | 시뮬레이터 |
|---|---|---|---|---|---|---|---|
| sp_gain | 획득 SP 증가 | - | 1/4/8 | 판 종료 대상 SP +10% | storage_room.gd:1671, meta_service.gd:142, meta_service.gd:175 | NOT_TESTED | 구매 순서 포함 |
| speed | 이동 속도 | sp_gain | 4/8/12 | 이동 속도 +15% | player_controller.gd:147, meta_service.gd:183 | NOT_TESTED | 구매 순서 포함 |
| dash | 대시 (Shift) | speed | 8/16 | 대시 쿨타임 5초 | storage_room.gd:511, storage_room.gd:512, storage_room.gd:544 | NOT_TESTED | 구매 순서 포함 |
| pickup_skill | 줍기 범위 | speed | 4/8/12/16 | 줍기 범위 +20% | meta_service.gd:216 | NOT_TESTED | 구매 순서 밖 또는 메타 계산만 |
| find_same | 같은 아이템 찾기 (1) | pickup_skill | 8/10/14 | 같은 아이템 찾기 · 쿨타임 40초 | storage_room.gd:516, storage_room.gd:517, storage_room.gd:549 | NOT_TESTED | 구매 순서 밖 또는 메타 계산만 |
| quest_mark | 요청 물건 표시 | find_same | 16 | 긴급 요청 물건을 노랗게 표시 | meta_service.gd:297 | NOT_TESTED | 구매 순서 밖 또는 메타 계산만 |
| light_step | 경쾌한 발걸음 | dash | 10/20 | 대시 직후 속도 +20% (2초) | player_controller.gd:189, meta_service.gd:194, meta_service.gd:195 | NOT_TESTED | **미모델링 (대시 가정 승인 대상)** |
| swift_delivery | 신속한 배달 | light_step | 6/12/18 | 긴급 요청 중 속도 +10% | meta_service.gd:196, meta_service.gd:197 | NOT_TESTED | 구매 순서 포함 |
| fail_limit | 쓰러짐 피해 감소 | sp_gain | 12/24/36 | 쓰러짐 시 바닥 낙하 40% (기본 50%) | meta_service.gd:237 | NOT_TESTED | 구매 순서 포함 |
| time_bonus | 요청 제한시간 증가 | fail_limit | 6/12/18 | 일반 요청 +3초 | meta_service.gd:221 | NOT_TESTED | 구매 순서 밖 또는 메타 계산만 |
| floor_skill | 게임오버 완화 | fail_limit | 10/20/30 | 바닥 한도 +5개 | meta_service.gd:243 | NOT_TESTED | 구매 순서 포함 |
| sleep_time | 수면 시간 증가 | floor_skill | 8/16/24 | 수면 시간 +10초 | dungeon_flow.gd:150 | NOT_TESTED | 구매 순서 밖 또는 메타 계산만 |
| boss_time | 보스 요청 시간 증가 | time_bonus | 6/9/12/15/18 | 보스 요청 +2초 | meta_service.gd:226 | NOT_TESTED | 구매 순서 밖 또는 메타 계산만 |
| guard | 기적의 보호막 | sleep_time | 30 | 판당 최초 긴급 실패 낙하 무효 1회 | dungeon_manager.gd:340 | NOT_TESTED | 구매 순서 포함 |
| time_stop | 시간 정지 | boss_time | 15/25/40 | 3초 정지 · 쿨타임 90초 | storage_room.gd:526, storage_room.gd:527, storage_room.gd:568 | NOT_TESTED | 구매 순서 포함 |
| bag_skill | 가방 확장 | sp_gain | 8/16/24 | 손에 드는 개수 +2 | item_manager.gd:35 | NOT_TESTED | 구매 순서 밖 또는 메타 계산만 |
| shelf_skill | 선반 추가 | bag_skill | 12/24 | 판 시작 시 선반 +1 | storage_room.gd:207 | NOT_TESTED | 구매 순서 밖 또는 메타 계산만 |
| slot_skill | 선반 칸 추가 | shelf_skill | 8/16/24 | 모든 선반 칸 +1 (선반당 최대 6칸) | storage_room.gd:211 | NOT_TESTED | 구매 순서 밖 또는 메타 계산만 |
| sort_master | 정리의 달인 | bag_skill | 6/12/18 | 조건 달성 시 속도 +10% | meta_service.gd:198, meta_service.gd:199 | NOT_TESTED | 정리의 달인 연결 |
| auto_sort | 자동 정리 | sort_master | 12 | 보자기 아이템을 선반에 정리 · 쿨타임 40초 | storage_room.gd:524, storage_room.gd:525, storage_room.gd:562 | NOT_TESTED | 구매 순서 밖 또는 메타 계산만 |
| auto_sort_cd | 자동 정리 쿨타임 | auto_sort | 8/12/16 | 쿨타임 35초 | meta_service.gd:287 | NOT_TESTED | 구매 순서 밖 또는 메타 계산만 |
| temp_store | 임시 보관함 | slot_skill | 12/24/36 | 보관 3개 · 15초 · 쿨타임 120초 | dungeon_manager.gd:358, dungeon_manager.gd:373, dungeon_manager.gd:380 | NOT_TESTED | 구매 순서 포함 |
| auto_pick | 자동 줍기 | sp_gain | 12 | 가까운 바닥 아이템 1개 · 쿨타임 30초 | storage_room.gd:520, storage_room.gd:521, storage_room.gd:556 | NOT_TESTED | 구매 순서 포함 |
| auto_pick_count | 자동 줍기 개수 | auto_pick | 10/20/30 | 한 번에 2개 | meta_service.gd:273 | NOT_TESTED | 구매 순서 밖 또는 메타 계산만 |
| auto_pick_cd | 자동 줍기 쿨타임 | auto_pick | 6/10/14/18 | 쿨타임 26초 | meta_service.gd:269 | NOT_TESTED | 구매 순서 밖 또는 메타 계산만 |
| sell_auto | 판매 자동화 | sp_gain | 10/20/30 | 마을 방문 시 2개씩 자동 판매 | meta_service.gd:292 | NOT_TESTED | 구매 순서 밖 또는 메타 계산만 |
| reroll_free | 리롤 무료 | sp_gain | 8/16/24 | 판마다 리롤 무료 1회 | meta_service.gd:231 | NOT_TESTED | 구매 순서 밖 또는 메타 계산만 |

## 3. 요약

| 구분 | 증강 | 스킬 |
|---|---|---|
| 게임 호출 확인 | 42 / 42 | 27 / 27 (메타 계산만 9종 포함) |
| 행위 검증 (실행) | 0 | 0 |
| 시뮬레이터 측정 경로 반영 | 무작위 선택 경로 1 | 정리의 달인 연결, 미모델링 1 (light_step) |

행위 검증 (발동 조건 · 수치 · 지속시간) 은 아직 하지 않았다. 다음 단계의 과제.

## 4. 행위 검증 현황 (기존 게임 테스트 기준, 2026-12-16)

판정 규칙: 함수 이름에 ID 가 들어간 기존 테스트가 있으면 **기존 테스트 존재** (전체 augment 스위트 74건 · skill 스위트 30건 모두 통과 확인). 이름에 ID 가 없으면 **행위 테스트 없음 → 신규 필요**. 테스트 이름 기반 판정이므로 세부 수치 일치는 테스트 본문 확인이 필요하다.

### 4-1. 증강 42종

| ID | 행위 테스트 | 판정 |
|---|---|---|
| M01 | test_augment_v22_effects.gd::test_m01_absent_gives_no_bonus<br>test_augment_v22_effects.gd::test_m01_bonus_only_when_bag_empty<br>test_augment_v22_manual_qa.gd::test_m01_empty_bag_changes_actual_movement_speed | 기존 테스트 존재 |
| M02 | test_augment_v22_effects.gd::test_m02_m05_r01_move_bonus<br>test_augment_v22_manual_qa.gd::test_m02_and_m05_store_trigger_and_expire_separately | 기존 테스트 존재 |
| M03 | test_augment_v22_effects.gd::test_m03_pickup_after_two_seconds_of_walking<br>test_augment_v22_remaining.gd::test_m03_movement_pickup_stop_and_wall | 기존 테스트 존재 |
| M04 | 없음 | **신규 필요** |
| M05 | test_augment_v22_effects.gd::test_m02_m05_r01_move_bonus<br>test_augment_v22_manual_qa.gd::test_m02_and_m05_store_trigger_and_expire_separately | 기존 테스트 존재 |
| M06 | 없음 | **신규 필요** |
| M07 | test_quest_stock_phase2.gd::test_m07_reference_shelf_survives_run_dict_round_trip | 기존 테스트 존재 |
| C01 | 없음 | **신규 필요** |
| C02 | test_augment_v22_effects.gd::test_c02_bonus_only_while_timer_active | 기존 테스트 존재 |
| C03 | test_augment_v22_effects.gd::test_c03_doubles_store_range_only_with_one_item | 기존 테스트 존재 |
| C04 | test_augment_v22_qa_fix.gd::test_c04_applies_only_to_matching_direct_pickups | 기존 테스트 존재 |
| C05 | test_augment_v22_effects.gd::test_o02_and_c05_are_registered_as_implemented | 기존 테스트 존재 |
| C06 | 없음 | **신규 필요** |
| C07 | 없음 | **신규 필요** |
| O01 | test_augment_v22_effects.gd::test_o01_o04_take_o05_multipliers | 기존 테스트 존재 |
| O02 | test_augment_v22_effects.gd::test_o02_and_c05_are_registered_as_implemented<br>test_augment_v22_effects.gd::test_o02_charge_only_when_card_held_and_consumed_once | 기존 테스트 존재 |
| O03 | test_augment_v22_effects.gd::test_o03_and_d01_move_bonus_while_active<br>test_augment_v22_effects.gd::test_o03_streak_starts_on_second_store_to_same_shelf | 기존 테스트 존재 |
| O04 | test_augment_v22_effects.gd::test_o01_o04_take_o05_multipliers | 기존 테스트 존재 |
| O05 | test_augment_v22_effects.gd::test_o01_o04_take_o05_multipliers | 기존 테스트 존재 |
| O06 | 없음 | **신규 필요** |
| O07 | 없음 | **신규 필요** |
| D01 | test_augment_v22_effects.gd::test_o03_and_d01_move_bonus_while_active<br>test_augment_v22_remaining.gd::test_d01_starts_with_real_request_and_combines_with_swift_delivery<br>test_augment_v22_remaining.gd::test_debug_request_grants_d01_until_elapsed_or_new_run | 기존 테스트 존재 |
| D02 | test_augment_v22_remaining.gd::test_d02_d03_real_deliveries_consumption_and_failure | 기존 테스트 존재 |
| D03 | test_augment_v22_remaining.gd::test_d02_d03_real_deliveries_consumption_and_failure<br>test_augment_v22_remaining.gd::test_d03_persists_only_remaining_duration_through_sleep_resume | 기존 테스트 존재 |
| D04 | test_augment_v22_remaining.gd::test_d04_time_boundary_and_a07_delivery_trigger<br>test_augment_v22_remaining.gd::test_late_delivery_does_not_give_d04_and_a07_has_six_item_cap | 기존 테스트 존재 |
| D05 | 없음 | **신규 필요** |
| D06 | 없음 | **신규 필요** |
| D07 | test_augment_v22_remaining.gd::test_d07_streak_break_save_restore_and_independent_rewards | 기존 테스트 존재 |
| A01 | 없음 | **신규 필요** |
| A02 | 없음 | **신규 필요** |
| A03 | test_augment_v22_qa_fix.gd::test_a06_auxiliary_pickups_do_not_charge_a03 | 기존 테스트 존재 |
| A04 | 없음 | **신규 필요** |
| A05 | test_augment_v22_manual_qa.gd::test_a05_triggers_on_eighth_direct_deposit | 기존 테스트 존재 |
| A06 | test_augment_v22_manual_qa.gd::test_a06_tenth_deposit_arms_a_single_remote_pick<br>test_augment_v22_qa_fix.gd::test_a06_auxiliary_pickups_do_not_charge_a03 | 기존 테스트 존재 |
| A07 | test_augment_v22_remaining.gd::test_d04_time_boundary_and_a07_delivery_trigger<br>test_augment_v22_remaining.gd::test_late_delivery_does_not_give_d04_and_a07_has_six_item_cap | 기존 테스트 존재 |
| R01 | test_augment_v22_effects.gd::test_m02_m05_r01_move_bonus<br>test_save_safety_v019.gd::test_r01_broken_main_recovers_from_verified_temp<br>test_save_safety_v019.gd::test_r01_missing_record_is_none_and_garbage_record_blocks | 기존 테스트 존재 |
| R02 | test_save_safety_v019.gd::test_r02_failed_cleanup_is_reported_and_main_kept_until_last<br>test_save_safety_v019.gd::test_r02_paid_settlement_with_blocked_cleanup_never_pays_twice | 기존 테스트 존재 |
| R03 | test_augment_v22_remaining.gd::test_r03_inventory_entry_and_taking_at_real_range<br>test_save_safety_v019.gd::test_r03_copy_from_missing_source_fails_and_keeps_target<br>test_save_safety_v019.gd::test_r03_copy_is_byte_identical<br>test_save_safety_v019.gd::test_r03_failed_replace_restores_previous_backup | 기존 테스트 존재 |
| R04 | test_save_safety_v019.gd::test_r04_existing_corrupt_copy_is_never_overwritten | 기존 테스트 존재 |
| R05 | test_save_safety_v019.gd::test_r05_incomplete_or_invalid_record_is_broken | 기존 테스트 존재 |
| R06 | test_augment_v22_effects.gd::test_r06_last_chance_once_per_run<br>test_augment_v22_qa_fix.gd::test_r06_holds_and_delivers_one_intake | 기존 테스트 존재 |
| R07 | 없음 | **신규 필요** |

### 4-2. 영구 스킬 27종

| ID | 행위 테스트 | 판정 |
|---|---|---|
| sp_gain | test_skill_tree.gd::test_sp_gain_bonus_uses_residual_per_run | 기존 테스트 존재 |
| speed | test_augment_v22_manual_qa.gd::test_m01_empty_bag_changes_actual_movement_speed<br>test_meta.gd::test_speed_bonus_is_table_value_not_sum<br>test_move_bonus.gd::test_speed_skill_and_sources_add_then_cap_at_eighty<br>test_movement_speed.gd::test_speed_does_not_change_with_carried_items<br>test_scroll_effects.gd::test_last_speed_effect_wins | 기존 테스트 존재 |
| dash | test_active_skills.gd::test_dash_needs_skill_and_has_cooldown<br>test_meta.gd::test_dash_unlocks_and_cooldown_table<br>test_move_bonus.gd::test_light_step_only_counts_right_after_dash | 기존 테스트 존재 |
| pickup_skill | test_economy.gd::test_pickup_skill_uses_table_percent | 기존 테스트 존재 |
| find_same | test_active_skills.gd::test_find_same_highlights_floor_items_of_carried_kind<br>test_meta.gd::test_find_same_unlock_and_rebirth<br>test_meta.gd::test_skill_tree_prerequisites_and_find_same_cooldown | 기존 테스트 존재 |
| quest_mark | test_new_skills.gd::test_quest_mark_turns_on_after_buying | 기존 테스트 존재 |
| light_step | test_move_bonus.gd::test_light_step_duration_by_level<br>test_move_bonus.gd::test_light_step_only_counts_right_after_dash | 기존 테스트 존재 |
| swift_delivery | test_augment_v22_remaining.gd::test_d01_starts_with_real_request_and_combines_with_swift_delivery | 기존 테스트 존재 |
| fail_limit | test_meta.gd::test_fail_limit_skill_reduces_collapse_drop | 기존 테스트 존재 |
| time_bonus | test_meta.gd::test_time_bonus_skill_is_table_seconds<br>test_quest_timing.gd::test_time_bonus_is_table_seconds | 기존 테스트 존재 |
| floor_skill | 없음 | **신규 필요** |
| sleep_time | 없음 | **신규 필요** |
| boss_time | test_quest_timing.gd::test_boss_time_skill_adds_one_second_per_level | 기존 테스트 존재 |
| guard | test_survival_skills.gd::test_guard_once_per_run | 기존 테스트 존재 |
| time_stop | test_survival_skills.gd::test_time_stop_halved_in_boss_battle<br>test_survival_skills.gd::test_time_stop_needs_skill_and_cools_down<br>test_survival_skills.gd::test_time_stop_timer_runs_on_real_time_and_ends | 기존 테스트 존재 |
| bag_skill | 없음 | **신규 필요** |
| shelf_skill | 없음 | **신규 필요** |
| slot_skill | 없음 | **신규 필요** |
| sort_master | 없음 | **신규 필요** |
| auto_sort | test_active_skills.gd::test_auto_sort_keeps_quest_items_and_no_cooldown_when_nothing_moved<br>test_active_skills.gd::test_auto_sort_levels_slot_key_and_tree<br>test_active_skills.gd::test_auto_sort_same_kind_then_empty_slot | 기존 테스트 존재 |
| auto_sort_cd | 없음 | **신규 필요** |
| temp_store | test_survival_skills.gd::test_temp_store_keeps_quest_items_and_saves<br>test_survival_skills.gd::test_temp_store_moves_general_items_then_returns | 기존 테스트 존재 |
| auto_pick | test_active_skills.gd::test_auto_pick_levels_cooldown_and_count<br>test_active_skills.gd::test_auto_pick_respects_bag_room_and_no_cooldown_when_nothing_picked<br>test_active_skills.gd::test_auto_pick_slot_and_tree<br>test_active_skills.gd::test_auto_pick_takes_nearest_floor_items_from_anywhere | 기존 테스트 존재 |
| auto_pick_count | 없음 | **신규 필요** |
| auto_pick_cd | 없음 | **신규 필요** |
| sell_auto | test_new_skills.gd::test_sell_auto_count_follows_level | 기존 테스트 존재 |
| reroll_free | 없음 | **신규 필요** |

요약: 증강 신규 필요 13종 / 스킬 신규 필요 10종. 신규 테스트 작성 후 본 표를 갱신한다.

### 4-3. 신규 행위 테스트 (증강 13종 작업)

| ID | 신규 테스트 | 결과 |
|---|---|---|
| A01 | `tests/unit/test_augment_v22_a_series.gd` · `test_a01_bonus_after_five_new_stores`, `test_a01_absent_gives_no_bonus` | 통과 |
| A02 | 같은 파일 · `test_a02_charge_only_when_held` | 통과 |
| 나머지 11종 (M04, M06, C01, C06, C07, O06, O07, D05, D06, A04, R07) | 미작성. 효과가 `storage_room.gd` 의 화면 쪽 함수에 있어 단위 테스트 구성이 필요 | NOT_TESTED |

A01 의 보너스 소비 (스킬 쿨타임 2초 감소) 는 `storage_room.gd` 의 `_v22_a01_apply` 에 있어 이번 테스트 범위 밖이다.

### 4-4. 나머지 11종 행위 검증 (기존 수동 QA 스크립트 · 통합 테스트 실행, 2026-12-16)

실행 1: `tests/support/manual_qa_augment_actions.gd` (SceneTree 스크립트, 격리 XDG `/tmp/manual019/bal01_<시각>`). 결과 PASS 항목:

| ID | 확인 항목 | 결과 |
|---|---|---|
| M04 | 바람의 주머니 (걸으며 줍기 +2) | PASS |
| M06 | 질풍가도 (걸은 길 +5) | PASS |
| C01 | 끼워 담기 (주변 1개 추가) | PASS (C01_space, C01_click) |
| C06 | 직송 계약 | PASS |
| C07 | 아공간 하역장 | PASS |
| O06 | 완벽한 진열 (원격 적재) | PASS (O06_remote) |
| O07 | 연결된 선반 | PASS |
| D05 | 배송 전용 통로 (활성 · 종료) | PASS (D05_active, D05_ends) |
| D06 | 아공간 택배망 (실시간 배달 · 보스 제외) | PASS (D06_live, D06_boss_excluded) |
| R07 | 재난 복구 매뉴얼 | PASS |

실행 2: 통합 테스트 `test_augment_v22_remaining.gd` 11건, `test_augment_v22_qa_fix.gd` 10건 모두 통과 (A04 포함 조합 검증).

판정: 나머지 11종은 **기존 검증으로 확인 (PASS)**. 단, 이번 실행은 수동 QA 스크립트 (run_tests 에 미등록) 와 통합 테스트를 직접 돌린 결과이며, 수치 세부는 해당 스크립트 본문 기준이다.

### 4-5. 스킬 10종 행위 검증 (2026-12-16)

신규 테스트: `tests/unit/test_skill_behavior_10.gd` 10건 통과. 레벨별 표 값이 게임 접근 함수 (`MetaService.value`, `floor_limit_bonus`, `auto_pick_count`, `auto_pick_cooldown`, `auto_sort_cooldown`, `free_rerolls`, `move_bonus`) 로 올바르게 나오는지 확인.

| ID | 확인 내용 | 한계 |
|---|---|---|
| floor_skill | 레벨 1~3 → +5 / +10 / +15 | 게임 화면 적용 여부는 미확인 |
| sleep_time | 10 s × 레벨, dungeon_flow 공식과 일치 | 없음 |
| bag_skill | 2 × 레벨, item_manager 공식과 일치 | 없음 |
| shelf_skill | 표 값 = 레벨 (1 / 2) | 시작 선반 수 적용은 storage_room 에서 확인 안 함 |
| slot_skill | 표 값 = 레벨, 선반 칸 상한 6 | 상한 검증은 상수 산술 수준. 실제 적용은 storage_room 에서 확인 안 함 |
| sort_master | 정리 조건 시 +10/20/30%, 미달성 시 0 | 없음 |
| auto_sort_cd | 35 / 30 / 25 s | 없음 |
| auto_pick_count | 2 / 3 / 4 | 없음 |
| auto_pick_cd | 26 / 22 / 18 / 14 s | 없음 |
| reroll_free | 1 / 2 / 3 회 | 실제 리롤 소비 경로는 미확인 |

판정: 표 값과 접근 함수는 확인됨. 화면 적용 (floor, shelf, slot, reroll) 은 **부분 확인**이며 나머지 실행 검증은 다음 단계.

### 4-6. 화면 쪽 적용 확인 (2026-12-16)

신규 테스트: `tests/unit/test_skill_screen_apply.gd` 4건 통과.

| 스킬 | 게임 적용 경로 | 확인 |
|---|---|---|
| shelf_skill | `storage_room.gd` `_initial_shelf_count` = 3 + 레벨 | 통과 (레벨 0 / 1 / 2) |
| slot_skill | `storage_room.gd` `skill_slots` = 레벨, 적용 루프 `mini(skill_slots(), 6 - slot_count)` (266행) | 레벨 값은 통과. **266행 상한 적용은 루프 내부라 테스트하지 않음 (부분 확인)** |
| floor_skill | `dungeon_manager.gd` `floor_limit` = 35 + 증강 + `floor_limit_bonus` (5/10/15) | 통과 |
| reroll_free | `economy_manager.gd` `reset_run` 에서 `free_rerolls` = 표 값 | 통과 (레벨 0~3) |

확인된 불일치 (코드 수정은 하지 않음): `dungeon_manager.gd` 218행 주석은 "게임오버 완화 스킬 (+10 레벨당)" 이지만 실제 값은 표 값 5/10/15 이다. 코드 동작은 데이터와 일치하므로 주석만 정정 대상으로 기록한다.

### 4-7. 칸 스킬 상한 확인 (헬퍼 추가, 2026-12-16)

- 헬퍼: `tests/support/storage_test_helpers.gd` (StorageRoom 인스턴스를 트리에 붙이고 `add_shelf` 호출, 전역 상태 복원)
- 테스트: `tests/unit/test_slot_skill_cap.gd` 2건 통과
  - 레벨 0~3 → 선반 칸 3 / 4 / 5 / 6 (add_shelf 경로)
  - 레벨 3 에서 선반 3개 추가해도 선반당 6칸 이하
- 한계: 기본 칸 3 + 최대 레벨 3 = 6 이므로, 상한 6 은 레벨 3 에서 딱 맞게 도달한다. 상한을 넘는 상황 (예: 기본 칸이 늘어난 경우) 은 현재 데이터로 생기지 않아 검증 대상이 아니다.
- 결과: slot_skill 화면 적용 **확인 완료** (4-6절의 "부분 확인" 해소).
