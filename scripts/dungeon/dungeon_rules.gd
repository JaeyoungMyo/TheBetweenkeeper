# 전투 수 · 입고 분배 · 완료 판정 (U3 BR-U3-01, 02, 03, 14)
class_name DungeonRules
extends RefCounted


static func roll_battle_count(rng: RandomNumberGenerator, min_n: int, max_n: int) -> int:
	return rng.randi_range(min_n, max_n)


## 입고 종류 순서: 던전이 깊어질수록 앞에서부터 종류가 하나씩 늘어난다 (던전 1 = 3종류, 던전 10 = 전부)
## 잡템 분류: 긴급 요청에 나오지 않고, 마을 판매 때 전부 판다 (보관 최소치 0)
const JUNK_CATEGORIES := ["재료", "장신구"]


static func is_quest_category(category: String) -> bool:
	return not JUNK_CATEGORIES.has(category)


const INTAKE_ORDER := ["potion_hp", "scroll", "sword", "dagger", "axe", "helmet", "shield", "boots", "armor", "ore_box",
	"raw_meat", "chicken_leg", "meat_chunk", "sausage", "jerky", "egg", "bread", "mushroom", "carrot", "potato",
	"jam", "arrow", "bow", "long_sword", "pickaxe", "staff", "sickle", "short_blade", "medal", "necklace"]


static func intake_pool(kind_count: int) -> Array:
	return INTAKE_ORDER.slice(0, clampi(kind_count, 1, INTAKE_ORDER.size()))


## 전투 한 번에 들어오는 신규 아이템 수 (사용자 확정: 전투마다 5~10개)
static func roll_intake(rng: RandomNumberGenerator, min_n: int, max_n: int) -> int:
	return rng.randi_range(min_n, max_n)


## 퀘스트가 발생할 전투 번호 (1부터, 오름차순, 서로 다름)
static func spawn_battles(battle_total: int, quest_count: int, rng: RandomNumberGenerator) -> Array[int]:
	var pool: Array[int] = []
	for i in range(1, battle_total + 1):
		pool.append(i)
	var picked: Array[int] = []
	for k in mini(quest_count, battle_total):
		var idx := rng.randi_range(0, pool.size() - 1)
		picked.append(pool[idx])
		pool.remove_at(idx)
	picked.sort()
	return picked


## BR-U3-02: 남은 전투가 0 이면 완료. 아이템 상태는 보지 않는다
static func is_complete(battles_left: int) -> bool:
	return battles_left <= 0
