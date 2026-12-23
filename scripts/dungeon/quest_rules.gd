# 퀘스트 줄 구성 (U3 BR-U3-08)
class_name QuestRules
extends RefCounted


## 긴급 요청 (실제 아이템 기준): 그 던전 회복약 1개를 먼저 고르고, 나머지 수량은 지금 존재하는 아이템 중 QUEST_CATEGORIES 에서만 고른다 (0.12.1).
## 고른 아이템은 각각 한 번씩만 쓰므로 요청은 항상 채울 수 있다. 물약이 없으면 요청을 만들지 않는다 (빈 배열)
## potion 을 주면 그 회복약만 물약 줄에 쓰고, 다른 단계의 회복약 (지난 던전의 소 · 중) 은 요청에 넣지 않는다 (마을에서 팔게 된다)
const JUNK_CATEGORIES := ["광물", "자연물", "전리품"]
## 요청 줄에 넣지 않는 분류 (잡템 + 주문서). 요청은 QUEST_CATEGORIES 에 있는 분류만 쓰므로 참고용
const EXCLUDED_CATEGORIES := ["광물", "자연물", "전리품", "주문서"]
## 긴급 요청에 나오는 분류: 회복약 · 무기 · 방어구 · 장신구 · 음식 (ITEM-ASSET-01-STEP05, 그 밖의 분류는 요청에 안 나온다)
const QUEST_CATEGORIES := ["물약", "무기", "방어구", "장신구", "음식"]
## 긴급 요청 줄을 분류 단위로 낸다 (0.15.5: "무기 2개", "방어구 1개"). LINE_CATEGORIES 의 아이템은 어느 것이든 그 줄을 채운다.
## 향후 하드코어 모드는 false 로 두고 아이템별로 낸다 (줄 종류는 아이템 id). 물약은 항상 그 던전 회복약 id 로 낸다.
const BY_CATEGORY := true
const CATEGORY_PREFIX := "cat:"
const LINE_CATEGORIES := ["무기", "방어구", "장신구", "음식"]


## 요청 줄의 종류 키: 분류 단위면 "cat:무기" 같은 키, 아니면 아이템 id
static func line_kind(data: ItemData) -> String:
	if BY_CATEGORY and LINE_CATEGORIES.has(data.category):
		return CATEGORY_PREFIX + data.category
	return data.item_id


## 줄 종류 키가 이 아이템을 세는지 (cat 키는 분류, 그 밖은 아이템 id). 고정 요청 줄 (item_id) 도 그대로 맞는다
static func line_matches(kind: String, data: ItemData) -> bool:
	if kind.begins_with(CATEGORY_PREFIX):
		return data.category == kind.substr(CATEGORY_PREFIX.length())
	return data.item_id == kind


## 화면에 보일 줄 이름 (cat 키는 분류 이름). 아이템 id 는 빈 문자열 (호출한 쪽에서 아이템 이름을 쓴다)
static func kind_label(kind: String) -> String:
	return kind.substr(CATEGORY_PREFIX.length()) if kind.begins_with(CATEGORY_PREFIX) else ""


## 줄 수 (종류 수) 는 제한하지 않는다 (0.12.0): 그 던전 회복약 1개 + 나머지 수량은 있는 아이템 중 무작위.
## keep_potions: 이 요청 뒤 다음 입고 전까지 나올 요청 수. 그 수만큼 회복약은 무작위 줄에서 뒤로 미뤄 남겨 둔다 (0.12.5, 다음 요청의 회복약 몫).
## 남겨 둔 회복약은 다른 아이템으로 수량을 채울 수 없을 때만 쓴다.
## categories: 그 던전 입고 후보의 분류 (비면 제한 없음). 없는 분류의 물건은 창고에 남아 있어도 요청에 넣지 않는다
static func build_lines_from_items(items: Array, quantity: int, rng: RandomNumberGenerator, potion: String = "", keep_potions: int = 0, categories: Array = []) -> Array:
	var stale := func(it: ItemInstance) -> bool: return potion != "" and it.data.category == "물약" and String(it.data.item_id) != potion
	var potions: Array = items.filter(func(it: ItemInstance) -> bool: return it.data.category == "물약" and not stale.call(it))
	if potions.is_empty() or quantity < 1:
		return []
	var first: ItemInstance = potions[rng.randi_range(0, potions.size() - 1)]
	var pool: Array = items.filter(func(it: ItemInstance) -> bool: return it != first and QUEST_CATEGORIES.has(it.data.category) and (categories.is_empty() or categories.has(it.data.category)) and not stale.call(it))
	# 수량을 채울 만큼 없으면 만들지 않는다 (요청은 모자라게 나오지 않는다. 0.11.0 부터 바로 쓰러짐)
	if pool.size() < quantity - 1:
		return []
	var kept: Array = []
	for it: ItemInstance in pool:
		if kept.size() < keep_potions and it.data.category == "물약":
			kept.append(it)
	pool = pool.filter(func(it: ItemInstance) -> bool: return not kept.has(it))
	_shuffle(pool, rng)
	pool.append_array(kept)  # 남겨 둔 회복약은 맨 뒤: 다른 것으로 모자랄 때만 뽑힌다
	var counts := {first.data.item_id: 1}
	for i in quantity - 1:
		var kind: String = line_kind(pool[i].data)
		counts[kind] = int(counts.get(kind, 0)) + 1
	var out: Array = []
	for kind in counts:
		out.append({"item_kind": kind, "required": counts[kind]})
	return out


static func _shuffle(a: Array, rng: RandomNumberGenerator) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = a[i]
		a[i] = a[j]
		a[j] = tmp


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
