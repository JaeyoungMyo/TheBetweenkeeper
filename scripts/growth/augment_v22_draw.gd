# 증강 V2.2 후보 추첨 (순수 로직, 게임 상태에 의존하지 않는다).
# 입력: 카드 목록 (id · family · rarity · tags), 보유 ID 목록, 직전 후보 ID 목록, 무효 ID 목록, 전용 RNG.
# 출력: 3장 (같은 등급, 서로 다른 ID). 제약을 못 맞추면 완화 단계를 내려간다.
class_name AugmentV22Draw
extends RefCounted

const OFFER_COUNT := 3
# 1회차 (D1) 허용 목록 (독립형). 유효 카드 중 이 목록이 부족하면 같은 등급 독립형으로 확대한다.
const FIRST_OFFER_ALLOW := ["M04", "C04", "C05", "O04", "D04", "A05"]


## 한 번의 제안 후보를 뽑는다.
## ctx: {held: Array[String], previous: Array[String], blocked: Array[String], first: bool}
## 반환: {offers: Array[Dictionary], level: int, reason: String}
static func draw(cards: Array, rarity: String, ctx: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var held: Array = ctx.get("held", [])
	var previous: Array = ctx.get("previous", [])
	var seen: Array = ctx.get("seen", previous)
	var blocked: Array = ctx.get("blocked", [])
	var first: bool = bool(ctx.get("first", false))

	# 1) 유효 풀: 같은 등급, 보유 · 무효 제외
	var pool: Array = []
	for c: Dictionary in cards:
		if str(c["rarity"]) != rarity or held.has(c["id"]) or blocked.has(c["id"]):
			continue
		if first and not FIRST_OFFER_ALLOW.has(c["id"]):
			continue
		pool.append(c)
	if first and pool.size() < OFFER_COUNT:
		# 허용 목록이 부족하면 같은 등급 독립형까지 확대 (목록 밖 카드도 보유 · 무효 제외 후 허용)
		pool = []
		for c: Dictionary in cards:
			if str(c["rarity"]) == rarity and not held.has(c["id"]) and not blocked.has(c["id"]):
				pool.append(c)

	if pool.is_empty():
		return {"offers": [], "level": -1, "reason": "no_valid_candidates"}
	if pool.size() < OFFER_COUNT:
		return {"offers": _shuffled(pool, rng), "level": -1, "reason": "short_pool"}

	# 2) 3장 조합 열거 후 제약 단계별로 걸러 가장 엄격한 단계의 후보 중 균등 무작위
	var triples := _triples(pool)
	var held_tags := _tags_of(cards, held)
	var held_fams := _family_counts(cards, held)
	var min_fam_count := _min_family_count(held_fams)
	var prev_sorted := previous.duplicate()
	prev_sorted.sort()

	var best: Array = []
	var best_repeats := OFFER_COUNT + 1
	var best_level := 4
	for triple: Array in triples:
		if not previous.is_empty() and _same_set(triple, prev_sorted):
			continue
		var repeats := 0
		for card: Dictionary in triple:
			repeats += int(seen.has(card["id"]))
		if repeats > best_repeats:
			continue
		var level := 0
		while not _satisfies(triple, level, held_tags, held_fams, min_fam_count):
			level += 1
		if repeats < best_repeats or level < best_level:
			best.clear()
			best_repeats = repeats
			best_level = level
		if level == best_level:
			best.append(triple)
	if best.is_empty():
		return {"offers": [], "level": -1, "reason": "no_new_set"}
	var pick: Array = best[rng.randi_range(0, best.size() - 1)]
	return {"offers": _shuffled(pick, rng), "level": best_level, "reason": ""}


## 미등장 수가 같으면 기존 계열·연계 조건의 가장 엄격한 단계를 사용한다.
static func _satisfies(t: Array, level: int, held_tags: Array, held_fams: Dictionary, min_fam: int) -> bool:
	if level <= 2:
		var fams := {}
		for c: Dictionary in t:
			fams[c["family"]] = true
		if fams.size() < OFFER_COUNT:
			return false
	if level <= 1 and not held_tags.is_empty():
		var linked := false
		for c: Dictionary in t:
			for tag in c["tags"]:
				if held_tags.has(tag):
					linked = true
		if not linked:
			return false
	if level == 0 and not held_fams.is_empty():
		var expansion := false
		for c: Dictionary in t:
			if int(held_fams.get(c["family"], 0)) == min_fam:
				expansion = true
		if not expansion:
			return false
	return true


static func _triples(pool: Array) -> Array:
	var out: Array = []
	var n := pool.size()
	for i in n:
		for j in range(i + 1, n):
			for k in range(j + 1, n):
				out.append([pool[i], pool[j], pool[k]])
	return out


static func _tags_of(cards: Array, ids: Array) -> Array:
	var tags: Array = []
	for c: Dictionary in cards:
		if ids.has(c["id"]):
			for tag in c["tags"]:
				if not tags.has(tag):
					tags.append(tag)
	return tags


static func _family_counts(cards: Array, ids: Array) -> Dictionary:
	var counts := {}
	for c: Dictionary in cards:
		if ids.has(c["id"]):
			counts[c["family"]] = int(counts.get(c["family"], 0)) + 1
	return counts


static func _min_family_count(counts: Dictionary) -> int:
	var m := 1 << 30
	for f in ["move", "carry", "sort", "deliver", "magic", "crisis"]:
		m = mini(m, int(counts.get(f, 0)))
	return m


static func _same_set(t: Array, prev_sorted: Array) -> bool:
	var ids: Array = []
	for c: Dictionary in t:
		ids.append(c["id"])
	ids.sort()
	return ids == prev_sorted


static func _shuffled(arr: Array, rng: RandomNumberGenerator) -> Array:
	var out := arr.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = out[i]
		out[i] = out[j]
		out[j] = tmp
	return out
