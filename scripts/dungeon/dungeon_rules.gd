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


## 입고에 그 던전 회복약이 count 개 (최소 1) 이상 들어가게 회복약이 아닌 자리를 바꾼다.
## 첫 자리는 예전처럼 맨 앞, 더 필요하면 뒷자리부터 바꾼다 (고정 아이템은 앞에 있다) (0.12.2: count = 다음 입고 전까지 나올 요청 수)
static func ensure_potion(ids: Array, potion: String = GUARANTEED_POTION, count: int = 1) -> Array:
	var need := mini(maxi(1, count), ids.size()) - ids.count(potion)
	if ids.is_empty() or need <= 0:
		return ids
	var out := ids.duplicate()
	if out[0] != potion:
		out[0] = potion
		need -= 1
	var i := out.size() - 1
	while need > 0 and i > 0:
		if out[i] != potion:
			out[i] = potion
			need -= 1
		i -= 1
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


## 고를 수 있는 전투 목록에서 요청 전투를 고른다. 요청 수가 전투 수보다 많으면 한 전투에 2개 이상 (요청 중 시간이 멈추므로 차례로 나온다)
static func spawn_battles_in(eligible: Array[int], quest_count: int, rng: RandomNumberGenerator) -> Array[int]:
	var picked: Array[int] = []
	if eligible.is_empty():
		return picked
	for p in spawn_battles(eligible.size(), quest_count, rng, 1):
		picked.append(eligible[p - 1])
	for k in quest_count - picked.size():
		picked.append(eligible[rng.randi_range(0, eligible.size() - 1)])
	picked.sort()
	return picked


## 중간 보스전 번호 (0.10.0): 전투 MIDBOSS_ONE_AT 회 이상이면 1번, MIDBOSS_TWO_AT 회 이상이면 2번.
## 보스전 (마지막) 앞까지를 고르게 나눈 자리 (6회 → 3, 7 · 8회 → 4, 9회 → 3 · 6)
const MIDBOSS_ONE_AT := 6
const MIDBOSS_TWO_AT := 9
static func midboss_battles(battle_total: int) -> Array[int]:
	var out: Array[int] = []
	var m := 2 if battle_total >= MIDBOSS_TWO_AT else (1 if battle_total >= MIDBOSS_ONE_AT else 0)
	for k in range(1, m + 1):
		out.append(int(round(float(battle_total * k) / float(m + 1))))
	return out


## BR-U3-02: 남은 전투가 0 이면 완료. 아이템 상태는 보지 않는다
static func is_complete(battles_left: int) -> bool:
	return battles_left <= 0
