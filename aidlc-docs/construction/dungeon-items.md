# 던전별 입고 아이템 목록

던전 이름과 입고 후보 목록. 원본은 `data/dungeons/dungeon_items.json` (`items` = 입고 후보 전체, `junk` = 그중 광물 · 자연물 · 전리품) 과 `data/dungeons/dungeons.json` (이름 · 설정) 이다. 이 문서는 그 두 파일을 옮긴 것이다 (0.43.0, ITEM-ASSET-01-STEP05).

- 던전마다 후보 전체를 따로 적는다. 앞 던전 목록을 자동으로 누적하지 않는다. `intake_kinds` 는 목록 길이와 같다 (6 ~ 15).
- 회복약은 던전 1 ~ 3 회복약 (소) `potion_hp`, 4 ~ 6 회복약 (중) `potion_hp_m`, 7 ~ 10 회복약 (대) `potion_hp_l` 이다.
- 주문서 (scroll) 는 여기 없다. 입고 칸의 1.5% 추첨으로만 나온다 (`design.md`).
- 던전 1 의 첫 전투 고정 입고는 회복약 2, 나무검 3 이다 (`fixed_intake_battle1`).
- 던전 11 이후는 10 던전 값을 반복한다.

| 던전 | 이름 | 입고 종류 | 긴급 요청 대상 (무기 · 방어구 · 장신구 · 음식 · 회복약) | 잡템 (광물 · 자연물 · 전리품) |
|---|---|---|---|---|
| 1 | 마을 앞 | 6 | 나무검 (`wooden_sword`) · 가죽 갑옷 (`leather_armor`) · 여행용 빵 (`traveler_bread`) · 회복약 (소) (`potion_hp`) | 약초 (`herb`) · 슬라임 점액 (`slime_gel`) |
| 2 | 초원 길 | 7 | 철검 (`iron_sword`) · 가죽 갑옷 (`leather_armor`) · 여행용 빵 (`traveler_bread`) · 회복약 (소) (`potion_hp`) | 약초 (`herb`) · 구리 광석 (`copper_ore`) · 멧돼지 가죽 (`boar_hide`) |
| 3 | 어두운 숲 | 8 | 철검 (`iron_sword`) · 가죽 갑옷 (`leather_armor`) · 버섯 구이 (`grilled_mushroom_skewer`) · 회복약 (소) (`potion_hp`) | 구리 광석 (`copper_ore`) · 약초 (`herb`) · 늑대 송곳니 (`wolf_fang`) · 독 슬라임 점액 (`poison_slime_gel`) |
| 4 | 오래된 광산 | 9 | 전투 망치 (`battle_hammer`) · 철제 투구 (`iron_helmet`) · 구리 반지 (`copper_ring`) · 여행용 빵 (`traveler_bread`) · 회복약 (중) (`potion_hp_m`) | 구리 광석 (`copper_ore`) · 철광석 (`iron_ore`) · 약초 (`herb`) · 박쥐 날개 (`bat_wing`) |
| 5 | 고대 유적 | 10 | 전투 망치 (`battle_hammer`) · 털가죽 갑옷 (`fur_leather_armor`) · 구리 반지 (`copper_ring`) · 따뜻한 스튜 (`camp_stew`) · 회복약 (중) (`potion_hp_m`) | 철광석 (`iron_ore`) · 얼음 결정 (`ice_crystal`) · 약초 (`herb`) · 예티 털 (`yeti_fur`) · 멧돼지 가죽 (`boar_hide`) |
| 6 | 얼음 동굴 | 11 | 곡검 (`curved_sword`) · 철제 투구 (`iron_helmet`) · 구리 반지 (`copper_ring`) · 말린 고기 (`dried_jerky`) · 회복약 (중) (`potion_hp_m`) | 구리 광석 (`copper_ore`) · 철광석 (`iron_ore`) · 선인장 (`cactus`) · 약초 (`herb`) · 전갈 꼬리 (`scorpion_tail`) · 슬라임 점액 (`slime_gel`) |
| 7 | 황야 협곡 | 12 | 곡검 (`curved_sword`) · 철제 갑옷 (`iron_armor`) · 루비 반지 (`ruby_ring`) · 말린 고기 (`dried_jerky`) · 회복약 (대) (`potion_hp_l`) | 철광석 (`iron_ore`) · 루비 (`ruby`) · 구리 광석 (`copper_ore`) · 선인장 (`cactus`) · 약초 (`herb`) · 전갈 꼬리 (`scorpion_tail`) · 샌드웜 외피 (`sandworm_carapace`) |
| 8 | 용암 골짜기 | 13 | 화염 대검 (`flame_greatsword`) · 철제 갑옷 (`iron_armor`) · 철제 투구 (`iron_helmet`) · 루비 반지 (`ruby_ring`) · 말린 고기 (`dried_jerky`) · 회복약 (대) (`potion_hp_l`) | 철광석 (`iron_ore`) · 루비 (`ruby`) · 화염 결정 (`flame_crystal`) · 약초 (`herb`) · 불꽃꽃 (`flame_flower`) · 전갈 꼬리 (`scorpion_tail`) · 화염 슬라임 점액 (`flame_slime_gel`) |
| 9 | 마왕성 입구 | 14 | 화염 대검 (`flame_greatsword`) · 흑철검 (`black_iron_sword`) · 철제 갑옷 (`iron_armor`) · 흑철 갑옷 (`black_iron_armor`) · 루비 반지 (`ruby_ring`) · 말린 고기 (`dried_jerky`) · 회복약 (대) (`potion_hp_l`) | 철광석 (`iron_ore`) · 루비 (`ruby`) · 암흑 결정 (`dark_crystal`) · 약초 (`herb`) · 불꽃꽃 (`flame_flower`) · 암흑 슬라임 점액 (`dark_slime_gel`) · 임프의 뿔 (`imp_horn`) |
| 10 | 마왕성 | 15 | 흑철검 (`black_iron_sword`) · 성검 (`holy_sword`) · 흑철 갑옷 (`black_iron_armor`) · 왕가의 투구 (`royal_helmet`) · 루비 반지 (`ruby_ring`) · 마왕의 왕관 (`demon_king_crown`) · 말린 고기 (`dried_jerky`) · 회복약 (대) (`potion_hp_l`) | 루비 (`ruby`) · 화염 결정 (`flame_crystal`) · 암흑 결정 (`dark_crystal`) · 약초 (`herb`) · 암흑 슬라임 점액 (`dark_slime_gel`) · 가고일의 날개 (`gargoyle_wing`) · 용의 비늘 (`dragon_scales`) |
