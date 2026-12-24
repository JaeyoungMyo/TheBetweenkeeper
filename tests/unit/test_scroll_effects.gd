# U6 주문서 마법 (SCR-01 ~ SCR-10): 효과 표, 추첨, 지속 효과 규칙
extends TestBase


func test_weights_sum_to_100_with_90_good_10_bad() -> void:
	# 정돈 (INV-34) 을 없앤 8 을 질풍 +3 · 날쌘 손 +2 · 가벼운 짐 +3 에 나눠 합계 100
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
	expect(ScrollEffects.find("shelf_sort").is_empty(), "정돈 제거 (INV-34)")


func test_roll_distribution_matches_weights() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var counts := {}
	var n := 100000
	for i in n:
		var id: String = ScrollEffects.roll(rng)["id"]
		counts[id] = int(counts.get(id, 0)) + 1
	var bad := int(counts.get("speed_half", 0)) + int(counts.get("slow_pickup", 0))
	expect(absf(float(bad) / n - 10.0 / 100.0) < 0.01, "bad share ~10%% (got %.4f)" % (float(bad) / n))
	expect(absf(float(counts.get("speed_x2", 0)) / n - 23.0 / 100.0) < 0.01, "speed_x2 ~23%%")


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


func test_timed_effects_expire() -> void:
	var svc = load("res://autoload/magic_service.gd").new()
	svc._apply_timed(ScrollEffects.find("speed_x2"))
	svc._process(29.0)
	expect(svc.speed_mul() == 2.0, "still active before 30s")
	svc._process(2.0)
	expect(svc.speed_mul() == 1.0, "expired after 30s")
	svc.free()


func test_clear_removes_all_timed_effects() -> void:
	var svc = load("res://autoload/magic_service.gd").new()
	svc._apply_timed(ScrollEffects.find("speed_x2"))
	svc._apply_timed(ScrollEffects.find("bag_light"))
	svc.clear()
	expect(svc.speed_mul() == 1.0 and svc.bag_bonus() == 0, "clear removes effects")
	svc.free()


func test_floor_clear_is_rare() -> void:
	expect(ScrollEffects.find("floor_clear")["weight"] == 5, "정리 is 5 of 90")


func test_floor_to_shelves_moves_floor_items_not_bag() -> void:
	ItemManager.reset_run()
	var data: ItemData = load("res://data/items/potion_hp.tres")
	var a := ItemManager.create_item(data, 0)
	var b := ItemManager.create_item(data, 0)
	a.state = ItemInstance.State.INCOMING
	b.state = ItemInstance.State.INCOMING
	var fs := FacilityState.new("shelf_floor_test", 1)
	var moved := ItemManager.floor_to_shelves([fs])
	expect(moved == 2, "both floor items moved to shelf (got %d)" % moved)
	expect(a.state == ItemInstance.State.STORED and b.state == ItemInstance.State.STORED, "items stored on shelf")
	expect(ItemManager.carried_ids.is_empty(), "bag untouched")
	ItemManager.reset_run()


## 정리 (INV-33): 같은 아이템이 이미 있는 칸에 먼저 넣고, 없으면 앞쪽 빈 자리에 넣는다
func test_floor_clear_prefers_slot_with_same_item() -> void:
	ItemManager.reset_run()
	var potion: ItemData = load("res://data/items/potion_hp.tres")
	var axe: ItemData = load("res://data/items/battle_hammer.tres")
	var fs1 := FacilityState.new("shelf_same_1", 3)
	var fs2 := FacilityState.new("shelf_same_2", 3)
	# 선반 2 의 칸 3 (index 2) 에 회복약이 하나 있다
	var kept := ItemManager.create_item(potion, 0)
	kept.state = ItemInstance.State.CARRIED
	ItemManager.carried_ids.append(kept.instance_id)
	ItemManager.place_carried(kept.instance_id, fs2, 2)
	var p1 := ItemManager.create_item(potion, 0)
	var a1 := ItemManager.create_item(axe, 0)
	p1.state = ItemInstance.State.INCOMING
	a1.state = ItemInstance.State.INCOMING
	var moved := ItemManager.floor_to_shelves([fs1, fs2])
	expect(moved == 2, "both moved (got %d)" % moved)
	expect(p1.facility_id == "shelf_same_2" and p1.slot_index == 2, "potion joins the potion slot (got %s/%d)" % [p1.facility_id, p1.slot_index])
	expect(a1.facility_id == "shelf_same_1" and a1.slot_index == 0, "axe goes to first free slot (got %s/%d)" % [a1.facility_id, a1.slot_index])
	ItemManager.reset_run()


## 같은 아이템 칸이 가득 (6개) 이면 다음 빈 자리로 넘친다 (INV-33)
func test_floor_clear_overflows_when_same_slot_full() -> void:
	ItemManager.reset_run()
	var potion: ItemData = load("res://data/items/potion_hp.tres")
	var fs := FacilityState.new("shelf_over", 3)
	ItemManager.bag_size = 10
	for i in 6:
		var k := ItemManager.create_item(potion, 0)
		k.state = ItemInstance.State.CARRIED
		ItemManager.carried_ids.append(k.instance_id)
		ItemManager.place_carried(k.instance_id, fs, 1)
	var p := ItemManager.create_item(potion, 0)
	p.state = ItemInstance.State.INCOMING
	expect(ItemManager.floor_to_shelves([fs]) == 1, "moved 1")
	expect(p.slot_index == 0, "overflow goes to first free slot (got %d)" % p.slot_index)
	ItemManager.reset_run()


func test_sp_random_is_1_to_10_with_weight_20() -> void:
	var e := ScrollEffects.find("sp_random")
	expect(int(e["weight"]) == 20, "영감 weight 20")
	expect(int(e["sp_min"]) == 1 and int(e["sp_max"]) == 10, "영감 range 1..10")
	expect(e["kind"] == "instant", "영감 is instant")
	expect(ScrollEffects.total_weight() == 100, "weights total 100")


## 주문서 8종 전부 도감 · HUD 그림이 매핑되고 파일이 실제로 있다 (PLAY-FIX-01-P12-02, 영감 그림 누락 재발 방지)
func test_every_scroll_effect_has_icon_mapping_and_file() -> void:
	for e in ScrollEffects.EFFECTS:
		var id := str(e["id"])
		expect(MagicIcon.ICON_FILES.has(id), "icon mapping for %s" % id)
		if MagicIcon.ICON_FILES.has(id):
			var path := MagicIcon.ICON_DIR + str(MagicIcon.ICON_FILES[id]) + ".png"
			expect(ResourceLoader.exists(path), "icon file exists: %s" % path)


func test_bag_expiry_emits_expired_once_and_refresh_delays_it() -> void:
	# DEC-06: 가벼운 짐 자연 만료 신호는 한 번만 나가고, 같은 효과 재발동은 만료를 늦춘다
	var svc = load("res://autoload/magic_service.gd").new()
	var hits := [0]
	svc.expired.connect(func(_e: Dictionary) -> void: hits[0] += 1)
	svc._apply_timed(ScrollEffects.find("bag_light"))
	svc._process(20.0)
	svc._apply_timed(ScrollEffects.find("bag_light"))  # 재발동: 남은 시간에 더한다
	svc._process(20.0)
	expect(hits[0] == 0, "refresh delays expiry (got %d)" % hits[0])
	svc._process(20.0)
	expect(hits[0] == 1, "expired once after the refreshed time (got %d)" % hits[0])
	svc._process(5.0)
	expect(hits[0] == 1, "no repeat expiry signal")
