# 퀘스트 줄 구성 (U3 BR-U3-08)
class_name QuestRules
extends RefCounted


## 긴급 요청 (실제 아이템 기준): 물약 1개를 먼저 고르고, 나머지 수량은 지금 존재하는 아이템 중 잡템 (재료 · 장신구) 과 주문서 (줍는 즉시 쓰여 전달할 수 없다) 를 뺀 것에서 고른다.
## 고른 아이템은 각각 한 번씩만 쓰므로 요청은 항상 채울 수 있다. 물약이 없으면 요청을 만들지 않는다 (빈 배열)
## potion 을 주면 그 회복약만 물약 줄에 쓰고, 다른 단계의 회복약 (지난 던전의 소 · 중) 은 요청에 넣지 않는다 (마을에서 팔게 된다)
const JUNK_CATEGORIES := ["재료", "장신구"]
## 요청 줄에 넣지 않는 분류 (잡템 + 주문서)
const EXCLUDED_CATEGORIES := ["재료", "장신구", "주문서"]


## line_max 를 주면 (1 이상) 줄 수 (종류 수) 가 그 값을 넘지 않는다: 물약 줄 1 + 다른 종류 (line_max - 1) 에 수량을 나눈다.
## 고른 종류의 개수로 수량을 채울 수 없으면 만들지 않는다 (빈 배열, 대기열에서 기다린다)
static func build_lines_from_items(items: Array, quantity: int, rng: RandomNumberGenerator, potion: String = "", line_max: int = 0) -> Array:
	if line_max > 0:
		return _build_limited(items, quantity, rng, potion, line_max)
	var stale := func(it: ItemInstance) -> bool: return potion != "" and it.data.category == "물약" and String(it.data.item_id) != potion
	var potions: Array = items.filter(func(it: ItemInstance) -> bool: return it.data.category == "물약" and not stale.call(it))
	if potions.is_empty() or quantity < 1:
		return []
	var first: ItemInstance = potions[rng.randi_range(0, potions.size() - 1)]
	var pool: Array = items.filter(func(it: ItemInstance) -> bool: return it != first and not EXCLUDED_CATEGORIES.has(it.data.category) and not stale.call(it))
	# 수량을 채울 만큼 없으면 만들지 않는다 (요청은 모자라게 나오지 않는다. 대기열에서 기다린다)
	if pool.size() < quantity - 1:
		return []
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	var counts := {first.data.item_id: 1}
	for i in quantity - 1:
		var kind: String = pool[i].data.item_id
		counts[kind] = int(counts.get(kind, 0)) + 1
	var out: Array = []
	for kind in counts:
		out.append({"item_kind": kind, "required": counts[kind]})
	return out


## kinds: 창고에 있는 고유 종류 목록. 줄 = {item_kind, required}. 합계 = quantity.
## 줄 수 = min(line_max, 종류 수, quantity). 나머지는 앞 줄부터 1개씩 더한다.
static func build_lines(kinds: Array, quantity: int, line_max: int, rng: RandomNumberGenerator) -> Array:
	var pool: Array = kinds.duplicate()
	var n := mini(line_max, mini(pool.size(), quantity))
	var out: Array = []
	if n <= 0:
		return out
	var picked: Array = []
	for i in n:
		var idx := rng.randi_range(0, pool.size() - 1)
		picked.append(pool[idx])
		pool.remove_at(idx)
	var base := quantity / n
	var rem := quantity % n
	for i in n:
		out.append({"item_kind": picked[i], "required": base + (1 if i < rem else 0)})
	return out


static func _build_limited(items: Array, quantity: int, rng: RandomNumberGenerator, potion: String, line_max: int) -> Array:
	var stale := func(it: ItemInstance) -> bool: return potion != "" and it.data.category == "물약" and String(it.data.item_id) != potion
	var avail := {}  # 종류 → 쓸 수 있는 개수
	for it: ItemInstance in items:
		if EXCLUDED_CATEGORIES.has(it.data.category) or stale.call(it):
			continue
		var k := String(it.data.item_id)
		avail[k] = int(avail.get(k, 0)) + 1
	var potion_kinds: Array = avail.keys().filter(func(k: String) -> bool: return load_category(k) == "물약")
	if potion_kinds.is_empty() or quantity < 1:
		return []
	var first: String = potion_kinds[rng.randi_range(0, potion_kinds.size() - 1)]
	var others: Array = avail.keys().filter(func(k: String) -> bool: return k != first)
	for i in range(others.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = others[i]
		others[i] = others[j]
		others[j] = tmp
	var n_other := mini(mini(line_max - 1, others.size()), quantity - 1)
	var chosen: Array = others.slice(0, n_other)
	var cap := func(list: Array) -> int:
		var c := int(avail[first])
		for k in list:
			c += int(avail[k])
		return c
	if cap.call(chosen) < quantity:
		# 무작위로 고른 종류로 모자라면 개수가 많은 종류를 고른다
		others.sort_custom(func(a: String, b: String) -> bool: return int(avail[a]) > int(avail[b]))
		chosen = others.slice(0, n_other)
		if cap.call(chosen) < quantity:
			return []
	var need := {first: 1}
	for k in chosen:
		need[k] = 1
	var left := quantity - need.size()
	while left > 0:
		var open: Array = need.keys().filter(func(k: String) -> bool: return int(need[k]) < int(avail[k]))
		var k: String = open[rng.randi_range(0, open.size() - 1)]
		need[k] = int(need[k]) + 1
		left -= 1
	var out: Array = []
	for k in need:
		out.append({"item_kind": k, "required": need[k]})
	return out


static func load_category(kind: String) -> String:
	var path := "res://data/items/%s.tres" % kind
	return (load(path) as ItemData).category if ResourceLoader.exists(path) else ""
