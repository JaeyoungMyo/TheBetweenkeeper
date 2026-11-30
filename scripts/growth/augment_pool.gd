# 증강 후보 추첨 (순수 로직). 중복 없음, 최대치 제외 (FR-11).
# 등급을 먼저 가중치(rarity.json, 예: 노말 60 · 레어 30 · 에픽 10)로 고르고, 그 등급 안에서 고른다.
# 그래서 등급 확률은 같은 등급의 증강이 몇 개인지와 상관없이 설정한 %와 같다.
class_name AugmentPool
extends RefCounted


static func draw(table: Array, taken: Dictionary, count: int, rng: RandomNumberGenerator, weights: Dictionary = {}) -> Array:
	var pool := table.filter(func(a: Dictionary) -> bool: return taken.get(a["id"], 0) < int(a["max"]))
	var out := []
	while out.size() < count and not pool.is_empty():
		var rarity := _pick_rarity(pool, weights, rng)
		var same := pool.filter(func(a: Dictionary) -> bool: return str(a.get("rarity", "normal")) == rarity)
		if same.is_empty():
			same = pool
		var chosen: Dictionary = same[rng.randi_range(0, same.size() - 1)]
		out.append(chosen)
		pool.erase(chosen)
	return out


## 후보가 있는 등급 중에서 가중치대로 등급 하나를 고른다
static func _pick_rarity(pool: Array, weights: Dictionary, rng: RandomNumberGenerator) -> String:
	var rarities: Array = []
	var total := 0.0
	for a: Dictionary in pool:
		var r := str(a.get("rarity", "normal"))
		if not rarities.has(r):
			rarities.append(r)
			total += float(weights.get(r, 1))
	var roll := rng.randf() * total
	for r in rarities:
		roll -= float(weights.get(r, 1))
		if roll < 0.0:
			return r
	return rarities[-1]
