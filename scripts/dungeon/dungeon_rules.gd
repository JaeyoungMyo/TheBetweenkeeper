# 전투 수 · 입고 분배 · 완료 판정 (U3 BR-U3-01, 02, 03, 14)
class_name DungeonRules
extends RefCounted


static func roll_battle_count(rng: RandomNumberGenerator, min_n: int, max_n: int) -> int:
	return rng.randi_range(min_n, max_n)


## 입고 종류 순서: 던전이 깊어질수록 앞에서부터 종류가 하나씩 늘어난다 (던전 1 = 3종류, 던전 10 = 전부)
## 입고 한 번에 그 던전의 회복약이 최소 1개 들어온다 (긴급 요청의 물약 줄을 항상 채울 수 있게)
const GUARANTEED_POTION := "potion_hp"
## 회복약 단계: [이 던전부터, 아이템 id]. 던전 1 ~ 3 소, 4 ~ 6 중, 7 ~ 10 대 (dungeon_items.json 과 같게)
const POTION_TIERS := [[1, "potion_hp"], [4, "potion_hp_m"], [7, "potion_hp_l"]]


## 이 던전에서 들어오고 긴급 요청이 찾는 회복약 (튜토리얼 · 던전 0 은 소)
static func potion_for(dungeon_no: int) -> String:
	var out: String = GUARANTEED_POTION
	for t in POTION_TIERS:
		if dungeon_no >= int(t[0]):
			out = str(t[1])
	return out


static func ensure_potion(ids: Array, potion: String = GUARANTEED_POTION) -> Array:
	if ids.is_empty() or ids.has(potion):
		return ids
	var out := ids.duplicate()
	out[0] = potion
	return out


## 전투 한 번에 들어오는 신규 아이템 수 (사용자 확정: 전투마다 5~10개)
static func roll_intake(rng: RandomNumberGenerator, min_n: int, max_n: int) -> int:
	return rng.randi_range(min_n, max_n)


## 퀘스트가 발생할 전투 번호 (1부터, 오름차순, 서로 다름)
## first_battle: 이 전투 번호부터 요청이 나올 수 있다 (기본 1, 던전에서는 3 = 두 번째 전투 이후)
static func spawn_battles(battle_total: int, quest_count: int, rng: RandomNumberGenerator, first_battle: int = 1) -> Array[int]:
	var pool: Array[int] = []
	for i in range(first_battle, battle_total + 1):
		pool.append(i)
	var picked: Array[int] = []
	if pool.is_empty():
		return picked
	for k in mini(quest_count, pool.size()):
		var idx := rng.randi_range(0, pool.size() - 1)
		picked.append(pool[idx])
		pool.remove_at(idx)
	picked.sort()
	return picked


## BR-U3-02: 남은 전투가 0 이면 완료. 아이템 상태는 보지 않는다
static func is_complete(battles_left: int) -> bool:
	return battles_left <= 0
