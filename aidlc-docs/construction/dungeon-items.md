# 던전별 입고 아이템 목록

던전 이름과 입고 아이템 목록. 원본은 `data/dungeons/dungeon_items.json` (아이템 목록) 과 `data/dungeons/dungeons.json` (이름 · 설정) 이다. 이 문서는 그 두 파일을 옮긴 것이다.

- 입고 풀은 누적이다. 던전이 올라갈수록 앞 목록에 새 아이템이 붙는다.
- 주문서 (scroll) 는 여기 없다. 입고 칸의 1.5% 추첨으로만 나온다 (`design.md`).
- 던전 1 의 첫 전투 고정 입고는 회복약 2, 단검, 검 2 다 (`fixed_intake_battle1`).
- 던전 11 이후는 10 던전 값을 반복한다.
- 회복약은 던전 단계마다 바뀐다: 1 ~ 3 회복약 (소) `potion_hp`, 4 ~ 6 회복약 (중) `potion_hp_m`, 7 ~ 10 회복약 (대) `potion_hp_l` (0.6.0). 지난 단계 회복약은 입고 · 긴급 요청에 나오지 않고 마을에서 모두 판다.

| 던전 | 이름 | 입고 종류 | 이번 던전에 새로 나오는 아이템 |
|---|---|---|---|
| 1 | 마을 앞 | 3 | 회복약 (소), 검, 단검 |
| 2 | 초원 길 | 5 | 빵, 달걀 |
| 3 | 어두운 숲 | 8 | 버섯, 당근, 활 |
| 4 | 오래된 광산 | 11 | 회복약 (중) (소 대신), 광석 상자, 곡괭이, 투구 |
| 5 | 고대 유적 | 14 | 지팡이, 메달, 목걸이 |
| 6 | 얼음 동굴 | 17 | 방패, 장화, 감자 |
| 7 | 황야 협곡 | 20 | 회복약 (대) (중 대신), 갑옷, 육포, 소시지 |
| 8 | 용암 골짜기 | 23 | 장검, 도끼, 비수 |
| 9 | 마왕성 입구 | 26 | 생고기, 닭다리, 고기 덩어리 |
| 10 | 마왕성 | 29 | 낫, 잼, 화살 |

## 던전별 전체 입고 목록 (누적)

### 1. 마을 앞 (3종)

회복약 (소) (`potion_hp`) · 검 (`sword`) · 단검 (`dagger`)

### 2. 초원 길 (5종)

회복약 (소) (`potion_hp`) · 검 (`sword`) · 단검 (`dagger`) · 빵 (`bread`) · 달걀 (`egg`)

### 3. 어두운 숲 (8종)

회복약 (소) (`potion_hp`) · 검 (`sword`) · 단검 (`dagger`) · 빵 (`bread`) · 달걀 (`egg`) · 버섯 (`mushroom`) · 당근 (`carrot`) · 활 (`bow`)

### 4. 오래된 광산 (11종)

회복약 (중) (`potion_hp_m`) · 검 (`sword`) · 단검 (`dagger`) · 빵 (`bread`) · 달걀 (`egg`) · 버섯 (`mushroom`) · 당근 (`carrot`) · 활 (`bow`) · 광석 상자 (`ore_box`) · 곡괭이 (`pickaxe`) · 투구 (`helmet`)

### 5. 고대 유적 (14종)

회복약 (중) (`potion_hp_m`) · 검 (`sword`) · 단검 (`dagger`) · 빵 (`bread`) · 달걀 (`egg`) · 버섯 (`mushroom`) · 당근 (`carrot`) · 활 (`bow`) · 광석 상자 (`ore_box`) · 곡괭이 (`pickaxe`) · 투구 (`helmet`) · 지팡이 (`staff`) · 메달 (`medal`) · 목걸이 (`necklace`)

### 6. 얼음 동굴 (17종)

회복약 (중) (`potion_hp_m`) · 검 (`sword`) · 단검 (`dagger`) · 빵 (`bread`) · 달걀 (`egg`) · 버섯 (`mushroom`) · 당근 (`carrot`) · 활 (`bow`) · 광석 상자 (`ore_box`) · 곡괭이 (`pickaxe`) · 투구 (`helmet`) · 지팡이 (`staff`) · 메달 (`medal`) · 목걸이 (`necklace`) · 방패 (`shield`) · 장화 (`boots`) · 감자 (`potato`)

### 7. 황야 협곡 (20종)

회복약 (대) (`potion_hp_l`) · 검 (`sword`) · 단검 (`dagger`) · 빵 (`bread`) · 달걀 (`egg`) · 버섯 (`mushroom`) · 당근 (`carrot`) · 활 (`bow`) · 광석 상자 (`ore_box`) · 곡괭이 (`pickaxe`) · 투구 (`helmet`) · 지팡이 (`staff`) · 메달 (`medal`) · 목걸이 (`necklace`) · 방패 (`shield`) · 장화 (`boots`) · 감자 (`potato`) · 갑옷 (`armor`) · 육포 (`jerky`) · 소시지 (`sausage`)

### 8. 용암 골짜기 (23종)

회복약 (대) (`potion_hp_l`) · 검 (`sword`) · 단검 (`dagger`) · 빵 (`bread`) · 달걀 (`egg`) · 버섯 (`mushroom`) · 당근 (`carrot`) · 활 (`bow`) · 광석 상자 (`ore_box`) · 곡괭이 (`pickaxe`) · 투구 (`helmet`) · 지팡이 (`staff`) · 메달 (`medal`) · 목걸이 (`necklace`) · 방패 (`shield`) · 장화 (`boots`) · 감자 (`potato`) · 갑옷 (`armor`) · 육포 (`jerky`) · 소시지 (`sausage`) · 장검 (`long_sword`) · 도끼 (`axe`) · 비수 (`short_blade`)

### 9. 마왕성 입구 (26종)

회복약 (대) (`potion_hp_l`) · 검 (`sword`) · 단검 (`dagger`) · 빵 (`bread`) · 달걀 (`egg`) · 버섯 (`mushroom`) · 당근 (`carrot`) · 활 (`bow`) · 광석 상자 (`ore_box`) · 곡괭이 (`pickaxe`) · 투구 (`helmet`) · 지팡이 (`staff`) · 메달 (`medal`) · 목걸이 (`necklace`) · 방패 (`shield`) · 장화 (`boots`) · 감자 (`potato`) · 갑옷 (`armor`) · 육포 (`jerky`) · 소시지 (`sausage`) · 장검 (`long_sword`) · 도끼 (`axe`) · 비수 (`short_blade`) · 생고기 (`raw_meat`) · 닭다리 (`chicken_leg`) · 고기 덩어리 (`meat_chunk`)

### 10. 마왕성 (29종)

회복약 (대) (`potion_hp_l`) · 검 (`sword`) · 단검 (`dagger`) · 빵 (`bread`) · 달걀 (`egg`) · 버섯 (`mushroom`) · 당근 (`carrot`) · 활 (`bow`) · 광석 상자 (`ore_box`) · 곡괭이 (`pickaxe`) · 투구 (`helmet`) · 지팡이 (`staff`) · 메달 (`medal`) · 목걸이 (`necklace`) · 방패 (`shield`) · 장화 (`boots`) · 감자 (`potato`) · 갑옷 (`armor`) · 육포 (`jerky`) · 소시지 (`sausage`) · 장검 (`long_sword`) · 도끼 (`axe`) · 비수 (`short_blade`) · 생고기 (`raw_meat`) · 닭다리 (`chicken_leg`) · 고기 덩어리 (`meat_chunk`) · 낫 (`sickle`) · 잼 (`jam`) · 화살 (`arrow`)
