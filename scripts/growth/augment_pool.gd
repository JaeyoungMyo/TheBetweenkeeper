# 증강 후보 추첨 (순수 로직). 중복 없음, 최대치 제외 (FR-11). 등급(normal · rare · epic) 가중치로 뽑는다
class_name AugmentPool
extends RefCounted


static func draw(table: Array, taken: Dictionary, count: int, rng: RandomNumberGenerator, weights: Dictionary = {}) -> Array:
	var pool := table.filter(func(a: Dictionary) -> bool: return taken.get(a["id"], 0) < int(a["max"]))
	var out := []
	while out.size() < count and not pool.is_empty():
		var total := 0.0
		for a: Dictionary in pool:
			total += _weight(a, weights)
		var roll := rng.randf() * total
		var pick := pool.size() - 1
		for i in pool.size():
			roll -= _weight(pool[i], weights)
			if roll < 0.0:
				pick = i
				break
		out.append(pool.pop_at(pick))
	return out


## 등급 가중치 (rarity.json). 알 수 없는 등급은 normal 로 본다
static func _weight(a: Dictionary, weights: Dictionary) -> float:
	return float(weights.get(a.get("rarity", "normal"), weights.get("normal", 1)))
