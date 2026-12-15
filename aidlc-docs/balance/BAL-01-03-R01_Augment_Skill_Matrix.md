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
