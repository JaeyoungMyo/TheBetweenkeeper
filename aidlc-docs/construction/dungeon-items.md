# 던전별 입고 아이템 목록

던전 이름과 입고 아이템 목록. 원본은 `data/dungeons/dungeon_items.json` (`junk` = 그 던전 잡템, `carry` = 앞 던전에서 이어지는 잡템) 과 `data/dungeons/dungeons.json` (이름 · 설정) 이다. 이 문서는 그 두 파일을 옮긴 것이다 (0.7.1).

- 입고 풀 = 그 던전 회복약 + 지금까지 나온 무기 · 방어구 (누적) + 그 던전 잡템 + 앞 던전에서 이어지는 잡템.
- 회복약은 던전 1 ~ 3 회복약 (소) `potion_hp`, 4 ~ 6 회복약 (중) `potion_hp_m`, 7 ~ 10 회복약 (대) `potion_hp_l` 이다.
- 주문서 (scroll) 는 여기 없다. 입고 칸의 1.5% 추첨으로만 나온다 (`design.md`).
- 던전 1 의 첫 전투 고정 입고는 회복약 2, 단검, 검 2 다 (`fixed_intake_battle1`).
- 던전 11 이후는 10 던전 값을 반복한다.

| 던전 | 이름 | 입고 종류 (0.6 이전) | 새 무기 · 방어구 · 회복약 | 그 던전 잡템 | 이어지는 잡템 |
|---|---|---|---|---|---|
| 1 | 마을 앞 | 6 (3) | 회복약 (소), 검, 단검 | 빵, 잼, 우유 | - |
| 2 | 초원 길 | 6 (5) | - | 달걀, 당근, 감자 | - |
| 3 | 어두운 숲 | 8 (8) | 활 | 버섯, 독버섯, 도토리 | 감자 |
| 4 | 오래된 광산 | 11 (11) | 회복약 (중), 곡괭이, 투구 | 광석 상자, 석탄, 철광석, 금광석 | 버섯 |
| 5 | 고대 유적 | 14 (14) | 지팡이, 가죽 장갑 | 메달, 목걸이, 고대 동전, 왕관 | 금광석, 광석 상자 |
| 6 | 얼음 동굴 | 18 (17) | 방패, 장화 | 얼음 조각, 서리 결정, 푸른 수정, 눈덩이, 언 생선, 고드름 | 석탄, 철광석 |
| 7 | 황야 협곡 | 21 (20) | 회복약 (대), 갑옷, 창 | 육포, 선인장, 동물 가죽, 마른 뼈, 전갈, 모래 주머니, 방울뱀 | 고대 동전, 메달 |
| 8 | 용암 골짜기 | 25 (23) | 장검, 도끼, 비수 | 고기 덩어리, 소시지, 용암석, 흑요석, 유황, 불꽃 깃털, 화산 돌, 불의 구슬 | 석탄, 철광석 |
| 9 | 마왕성 입구 | 28 (26) | 흑철 갑옷 | 생고기, 닭다리, 화살, 해골, 찢긴 깃발, 녹슨 사슬, 묘비 조각, 박쥐 날개, 거미 | 흑요석, 용암석, 마른 뼈 |
| 10 | 마왕성 | 32 (29) | 낫, 마검 | 수정 구슬, 마법서, 촛대, 눈알, 마왕의 열쇠, 어둠의 구슬, 저주받은 책, 마왕의 반지, 보라 수정 | 해골, 녹슨 사슬, 박쥐 날개, 거미, 왕관 |

## 던전별 전체 입고 목록

### 1. 마을 앞 (6종)

회복약 (소) (`potion_hp`) · 검 (`sword`) · 단검 (`dagger`) · 빵 (`bread`) · 잼 (`jam`) · 우유 (`milk`)

### 2. 초원 길 (6종)

회복약 (소) (`potion_hp`) · 검 (`sword`) · 단검 (`dagger`) · 달걀 (`egg`) · 당근 (`carrot`) · 감자 (`potato`)

### 3. 어두운 숲 (8종)

회복약 (소) (`potion_hp`) · 검 (`sword`) · 단검 (`dagger`) · 활 (`bow`) · 버섯 (`mushroom`) · 독버섯 (`toadstool`) · 도토리 (`acorn`) · 감자 (`potato`)

### 4. 오래된 광산 (11종)

회복약 (중) (`potion_hp_m`) · 검 (`sword`) · 단검 (`dagger`) · 활 (`bow`) · 곡괭이 (`pickaxe`) · 투구 (`helmet`) · 광석 상자 (`ore_box`) · 석탄 (`coal`) · 철광석 (`iron_ore`) · 금광석 (`gold_ore`) · 버섯 (`mushroom`)

### 5. 고대 유적 (14종)

회복약 (중) (`potion_hp_m`) · 검 (`sword`) · 단검 (`dagger`) · 활 (`bow`) · 곡괭이 (`pickaxe`) · 투구 (`helmet`) · 지팡이 (`staff`) · 가죽 장갑 (`leather_gloves`) · 메달 (`medal`) · 목걸이 (`necklace`) · 고대 동전 (`old_coin`) · 왕관 (`crown`) · 금광석 (`gold_ore`) · 광석 상자 (`ore_box`)

### 6. 얼음 동굴 (18종)

회복약 (중) (`potion_hp_m`) · 검 (`sword`) · 단검 (`dagger`) · 활 (`bow`) · 곡괭이 (`pickaxe`) · 투구 (`helmet`) · 지팡이 (`staff`) · 방패 (`shield`) · 장화 (`boots`) · 가죽 장갑 (`leather_gloves`) · 얼음 조각 (`ice_cube`) · 서리 결정 (`frost_crystal`) · 푸른 수정 (`blue_crystal`) · 눈덩이 (`snowball`) · 언 생선 (`frozen_fish`) · 고드름 (`icicle`) · 석탄 (`coal`) · 철광석 (`iron_ore`)

### 7. 황야 협곡 (21종)

회복약 (대) (`potion_hp_l`) · 검 (`sword`) · 단검 (`dagger`) · 활 (`bow`) · 곡괭이 (`pickaxe`) · 투구 (`helmet`) · 지팡이 (`staff`) · 방패 (`shield`) · 장화 (`boots`) · 갑옷 (`armor`) · 가죽 장갑 (`leather_gloves`) · 창 (`spear`) · 육포 (`jerky`) · 선인장 (`cactus`) · 동물 가죽 (`hide`) · 마른 뼈 (`dry_bone`) · 전갈 (`scorpion`) · 모래 주머니 (`sand_bag`) · 방울뱀 (`rattlesnake`) · 고대 동전 (`old_coin`) · 메달 (`medal`)

### 8. 용암 골짜기 (25종)

회복약 (대) (`potion_hp_l`) · 검 (`sword`) · 단검 (`dagger`) · 활 (`bow`) · 곡괭이 (`pickaxe`) · 투구 (`helmet`) · 지팡이 (`staff`) · 방패 (`shield`) · 장화 (`boots`) · 갑옷 (`armor`) · 장검 (`long_sword`) · 도끼 (`axe`) · 비수 (`short_blade`) · 가죽 장갑 (`leather_gloves`) · 창 (`spear`) · 고기 덩어리 (`meat_chunk`) · 소시지 (`sausage`) · 용암석 (`lava_rock`) · 흑요석 (`obsidian`) · 유황 (`sulfur`) · 불꽃 깃털 (`fire_feather`) · 화산 돌 (`volcanic_stone`) · 불의 구슬 (`fire_orb`) · 석탄 (`coal`) · 철광석 (`iron_ore`)

### 9. 마왕성 입구 (28종)

회복약 (대) (`potion_hp_l`) · 검 (`sword`) · 단검 (`dagger`) · 활 (`bow`) · 곡괭이 (`pickaxe`) · 투구 (`helmet`) · 지팡이 (`staff`) · 방패 (`shield`) · 장화 (`boots`) · 갑옷 (`armor`) · 장검 (`long_sword`) · 도끼 (`axe`) · 비수 (`short_blade`) · 가죽 장갑 (`leather_gloves`) · 창 (`spear`) · 흑철 갑옷 (`black_armor`) · 생고기 (`raw_meat`) · 닭다리 (`chicken_leg`) · 화살 (`arrow`) · 해골 (`skull`) · 찢긴 깃발 (`torn_banner`) · 녹슨 사슬 (`rusty_chain`) · 묘비 조각 (`grave_piece`) · 박쥐 날개 (`bat_wing`) · 거미 (`spider`) · 흑요석 (`obsidian`) · 용암석 (`lava_rock`) · 마른 뼈 (`dry_bone`)

### 10. 마왕성 (32종)

회복약 (대) (`potion_hp_l`) · 검 (`sword`) · 단검 (`dagger`) · 활 (`bow`) · 곡괭이 (`pickaxe`) · 투구 (`helmet`) · 지팡이 (`staff`) · 방패 (`shield`) · 장화 (`boots`) · 갑옷 (`armor`) · 장검 (`long_sword`) · 도끼 (`axe`) · 비수 (`short_blade`) · 낫 (`sickle`) · 가죽 장갑 (`leather_gloves`) · 창 (`spear`) · 흑철 갑옷 (`black_armor`) · 마검 (`demon_sword`) · 수정 구슬 (`crystal_ball`) · 마법서 (`spellbook`) · 촛대 (`candle`) · 눈알 (`eyeball`) · 마왕의 열쇠 (`demon_key`) · 어둠의 구슬 (`dark_orb`) · 저주받은 책 (`cursed_book`) · 마왕의 반지 (`demon_ring`) · 보라 수정 (`purple_crystal`) · 해골 (`skull`) · 녹슨 사슬 (`rusty_chain`) · 박쥐 날개 (`bat_wing`) · 거미 (`spider`) · 왕관 (`crown`)
