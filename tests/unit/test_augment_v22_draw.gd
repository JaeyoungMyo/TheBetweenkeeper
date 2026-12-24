# 증강 V2.2 추첨: 42종 데이터 구조, 3장 · 같은 등급 · 중복 없음, D1 허용 목록, 보유 제외, 리롤 동일 집합 무효
extends TestBase


func _cards() -> Array:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/augments/augments_v22.json"))


func test_v22_has_42_cards_with_six_families() -> void:
	var cards := _cards()
	expect(cards.size() == 42, "42 cards")
	var ids := {}
	var fam := {}
	for c: Dictionary in cards:
		ids[c["id"]] = true
		fam[c["family"]] = int(fam.get(c["family"], 0)) + 1
	expect(ids.size() == 42, "unique ids")
	expect(fam.size() == 6, "six families")
	for f in fam:
		expect(fam[f] == 7, "family %s has 7 cards" % f)


func test_rarity_split_is_3_2_2_per_family() -> void:
	var cnt := {}
	for c: Dictionary in _cards():
		var key := "%s/%s" % [c["family"], c["rarity"]]
		cnt[key] = int(cnt.get(key, 0)) + 1
	for f in ["move", "carry", "sort", "deliver", "magic", "crisis"]:
		expect(cnt.get("%s/normal" % f, 0) == 3, "%s normal 3" % f)
		expect(cnt.get("%s/rare" % f, 0) == 2, "%s rare 2" % f)
		expect(cnt.get("%s/epic" % f, 0) == 2, "%s epic 2" % f)


func test_draw_three_distinct_same_rarity() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var out := AugmentV22Draw.draw(_cards(), "rare", {"first": false}, rng)
	expect(out["offers"].size() == 3, "three offers")
	var ids := {}
	for c: Dictionary in out["offers"]:
		ids[c["id"]] = true
		expect(c["rarity"] == "rare", "same rarity")
	expect(ids.size() == 3, "distinct ids")


func test_first_offer_uses_allowlist_and_distinct_families() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var out := AugmentV22Draw.draw(_cards(), "rare", {"first": true}, rng)
	var fams := {}
	for c: Dictionary in out["offers"]:
		expect(AugmentV22Draw.FIRST_OFFER_ALLOW.has(c["id"]), "%s in D1 allowlist" % c["id"])
		fams[c["family"]] = true
	expect(fams.size() == 3, "D1 three different families")


func test_held_cards_are_excluded() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var out := AugmentV22Draw.draw(_cards(), "normal", {"held": ["M01", "M02", "M03", "C01"]}, rng)
	expect(out["offers"].size() == 3, "held fixture still yields three cards")
	for c: Dictionary in out["offers"]:
		expect(not ["M01", "M02", "M03", "C01"].has(c["id"]), "held %s excluded" % c["id"])


func test_blocked_cards_are_excluded() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var blocked := ["O06", "O07", "C06", "C07", "M07", "A06"]
	var out := AugmentV22Draw.draw(_cards(), "epic", {"blocked": blocked}, rng)
	expect(out["offers"].size() == 3, "blocked fixture still yields three cards")
	for c: Dictionary in out["offers"]:
		expect(not blocked.has(c["id"]), "blocked %s excluded" % c["id"])


func test_reroll_same_set_is_rejected_as_no_change() -> void:
	# 같은 풀 · 같은 시드라도 직전 집합과 같은 3장은 나오지 않는다 (후보가 3장 이상일 때)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var first := AugmentV22Draw.draw(_cards(), "normal", {}, rng)
	var prev := []
	for c: Dictionary in first["offers"]:
		prev.append(c["id"])
	prev.sort()
	var again := AugmentV22Draw.draw(_cards(), "normal", {"previous": prev}, rng)
	var got := []
	for c: Dictionary in again["offers"]:
		got.append(c["id"])
	got.sort()
	expect(got != prev, "reroll produced a different set")


func test_empty_pool_returns_no_candidates() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var all_ids := []
	for c: Dictionary in _cards():
		if c["rarity"] == "epic":
			all_ids.append(c["id"])
	var out := AugmentV22Draw.draw(_cards(), "epic", {"held": all_ids}, rng)
	expect(out["offers"].is_empty(), "no epic left -> no offers, not a fake card")
	expect(out["reason"] == "no_valid_candidates", "reason recorded")


## ---- COVERAGE-IMPROVE-16: 가진 스킬 수에 따라 제안에서 빼는 증강 ----

func test_cov16_blocked_cards_follow_the_owned_skills() -> void:
	var levels: Dictionary = MetaService.levels
	var cases := [
		[{}, ["A01", "A07", "A04"]],
		[{"dash": 1}, ["A01", "A07", "A04"]],
		[{"find_same": 1}, ["A04"]],
		[{"time_stop": 1}, ["A04"]],
		[{"auto_pick": 1, "auto_sort": 1}, []],
	]
	for c in cases:
		MetaService.levels = c[0]
		expect(EconomyManager.v22_blocked() == c[1], "%s -> %s" % [str(c[0]), str(EconomyManager.v22_blocked())])
	MetaService.levels = levels
