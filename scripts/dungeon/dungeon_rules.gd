# 전투 수 · 입고 분배 · 완료 판정 (U3 BR-U3-01, 02, 03, 14)
class_name DungeonRules
extends RefCounted


static func roll_battle_count(rng: RandomNumberGenerator, min_n: int, max_n: int) -> int:
	return rng.randi_range(min_n, max_n)


## 입고 종류 순서: 던전이 깊어질수록 앞에서부터 종류가 하나씩 늘어난다 (던전 1 = 3종류, 던전 10 = 전부)
## 입고 한 번에 물약이 최소 1개 들어온다 (긴급 요청의 물약 줄을 항상 채울 수 있게)
const GUARANTEED_POTION := "potion_hp"


static func ensure_potion(ids: Array) -> Array:
	if ids.is_empty() or ids.has(GUARANTEED_POTION):
		return ids
	var out := ids.duplicate()
	out[0] = GUARANTEED_POTION
	return out


# 주문서는 입고 풀에서 뺐다 (2026-12-07). 주문서는 1.5% 추첨 (dungeon_ui.gd `_on_intake`) 으로만 나온다
const INTAKE_ORDER := ["potion_hp", "sword", "dagger", "axe", "helmet", "shield", "boots", "armor", "ore_box",
	"raw_meat", "chicken_leg", "meat_chunk", "sausage", "jerky", "egg", "bread", "mushroom", "carrot", "potato",
	"jam", "arrow", "bow", "long_sword", "pickaxe", "staff", "sickle", "short_blade", "medal", "necklace"]


static func intake_pool(kind_count: int) -> Array:
	return INTAKE_ORDER.slice(0, clampi(kind_count, 1, INTAKE_ORDER.size()))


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
