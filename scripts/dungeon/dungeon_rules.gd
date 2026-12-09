# 전투 수 · 입고 분배 · 완료 판정 (U3 BR-U3-01, 02, 03, 14)
class_name DungeonRules
extends RefCounted


static func roll_battle_count(rng: RandomNumberGenerator, min_n: int, max_n: int) -> int:
	return rng.randi_range(min_n, max_n)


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
## first_battle: 이 전투 번호부터 요청이 나올 수 있다 (기본 1, 던전도 1번째 전투부터, 0.7.4)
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


## 요청 사이를 spacing 전투 이상 띄워 고른다 (앞 요청이 끝나기 전에 다음 요청이 나와 대기열에서 버려지지 않게).
## 들어갈 자리가 모자라면 그만큼 적게 고른다
static func spawn_battles_spaced(last_battle: int, quest_count: int, rng: RandomNumberGenerator, first_battle: int, spacing: int) -> Array[int]:
	var gap := maxi(1, spacing)
	var picked: Array[int] = []
	if last_battle < first_battle or quest_count < 1:
		return picked
	var k := mini(quest_count, (last_battle - first_battle) / gap + 1)
	# 간격을 뺀 좁은 범위에서 서로 다른 k 개를 뽑고, 차례대로 (gap - 1) 씩 벌린다
	var narrow := spawn_battles(last_battle - (k - 1) * (gap - 1), k, rng, first_battle)
	for i in narrow.size():
		picked.append(narrow[i] + i * (gap - 1))
	return picked


## BR-U3-02: 남은 전투가 0 이면 완료. 아이템 상태는 보지 않는다
static func is_complete(battles_left: int) -> bool:
	return battles_left <= 0
