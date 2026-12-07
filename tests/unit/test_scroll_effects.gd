# U6 주문서 마법 (SCR-01 ~ SCR-10): 효과 표, 추첨, 지속 효과 규칙
extends TestBase


func test_weights_sum_to_100_with_90_good_10_bad() -> void:
	expect(ScrollEffects.total_weight() == 100, "weights sum 100 (got %d)" % ScrollEffects.total_weight())
	var good := 0
	var bad := 0
	for e in ScrollEffects.EFFECTS:
		if e["good"]:
			good += int(e["weight"])
		else:
			bad += int(e["weight"])
	expect(good == 90 and bad == 10, "good 90 / bad 10 (got %d / %d)" % [good, bad])


func test_removed_effects_are_gone() -> void:
	expect(ScrollEffects.find("request_time").is_empty(), "시간 연장 제거")
	expect(ScrollEffects.find("item_glow").is_empty(), "보물 탐지 제거")


func test_roll_distribution_matches_weights() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var counts := {}
	var n := 100000
	for i in n:
		var id: String = ScrollEffects.roll(rng)["id"]
		counts[id] = int(counts.get(id, 0)) + 1
	var bad := int(counts.get("speed_half", 0)) + int(counts.get("slow_pickup", 0))
	expect(absf(float(bad) / n - 0.10) < 0.01, "bad share ~10%% (got %.4f)" % (float(bad) / n))
	expect(absf(float(counts.get("speed_x2", 0)) / n - 0.20) < 0.01, "speed_x2 ~20%%")


func test_scroll_appears_about_one_percent_per_intake() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var hits := 0
	var n := 200000
	for i in n:
		if ScrollEffects.is_scroll_roll(rng):
			hits += 1
	var rate := float(hits) / n
	expect(absf(rate - 0.015) < 0.002, "scroll rate ~1.5%% (got %.4f)" % rate)


func test_same_effect_refresh_is_capped_at_60() -> void:
	var svc = load("res://autoload/magic_service.gd").new()
	var speed := ScrollEffects.find("speed_x2")
	svc._apply_timed(speed)
	svc._apply_timed(speed)
	svc._apply_timed(speed)
	var left: float = svc._active["speed"]["left"]
	expect(is_equal_approx(left, 60.0), "refresh capped at 60 (got %.1f)" % left)
	svc.free()


func test_last_speed_effect_wins() -> void:
	var svc = load("res://autoload/magic_service.gd").new()
	svc._apply_timed(ScrollEffects.find("speed_half"))
	expect(is_equal_approx(svc.speed_mul(), 0.5), "half active")
	svc._apply_timed(ScrollEffects.find("speed_x2"))
	expect(is_equal_approx(svc.speed_mul(), 2.0), "later x2 replaces half (not multiplied)")
	svc.free()


func test_timed_effects_expire_and_freeze_pauses() -> void:
	var svc = load("res://autoload/magic_service.gd").new()
	svc._apply_timed(ScrollEffects.find("speed_x2"))
	svc.frozen = true
	svc._process(100.0)
	expect(svc.speed_mul() == 2.0, "frozen: no time passes")
	svc.frozen = false
	svc._process(31.0)
	expect(svc.speed_mul() == 1.0, "expired after 30s")
	svc.free()


func test_clear_removes_all_timed_effects() -> void:
	var svc = load("res://autoload/magic_service.gd").new()
	svc._apply_timed(ScrollEffects.find("speed_x2"))
	svc._apply_timed(ScrollEffects.find("bag_light"))
	svc.clear()
	expect(svc.speed_mul() == 1.0 and svc.bag_bonus() == 0, "clear removes effects")
	svc.free()


func test_sort_by_weight_within_slot() -> void:
	var fs := FacilityState.new("shelf_t", 1, 12)
	fs.slot_items[0] = [1, 2, 3]
	fs.slot_weights[0] = [4, 1, 2]
	fs.sort_by_weight()
	expect(fs.slot_items[0] == [2, 3, 1], "sorted ids %s" % str(fs.slot_items[0]))
	expect(fs.slot_weights[0] == [1, 2, 4], "sorted weights %s" % str(fs.slot_weights[0]))


func test_floor_clear_is_rare() -> void:
	expect(ScrollEffects.find("floor_clear")["weight"] == 5, "정리 is 5 of 100")


func test_floor_to_shelves_moves_floor_items_not_bag() -> void:
	ItemManager.reset_run()
	var data: ItemData = load("res://data/items/potion_hp.tres")
	var a := ItemManager.create_item(data, 0)
	var b := ItemManager.create_item(data, 0)
	a.state = ItemInstance.State.INCOMING
	b.state = ItemInstance.State.INCOMING
	var fs := FacilityState.new("shelf_floor_test", 1, 12)
	var moved := ItemManager.floor_to_shelves([fs])
	expect(moved == 2, "both floor items moved to shelf (got %d)" % moved)
	expect(a.state == ItemInstance.State.STORED and b.state == ItemInstance.State.STORED, "items stored on shelf")
	expect(ItemManager.carried_ids.is_empty(), "bag untouched")
	ItemManager.reset_run()


func test_sp_random_is_1_to_10_with_weight_20() -> void:
	var e := ScrollEffects.find("sp_random")
	expect(int(e["weight"]) == 20, "영감 weight 20")
	expect(int(e["sp_min"]) == 1 and int(e["sp_max"]) == 10, "영감 range 1..10")
	expect(e["kind"] == "instant", "영감 is instant")
	expect(ScrollEffects.total_weight() == 100, "weights still 100")
