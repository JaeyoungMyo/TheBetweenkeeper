# 증강 V2.2 기동 계열 효과 (M01 빈손의 자유, M03 도움닫기) 와 구현 목록 검사
extends TestBase


func test_m01_bonus_only_when_bag_empty() -> void:
	expect(is_equal_approx(AugmentV22Effects.move_bonus(["M01"], {"carried_count": 0}), 0.25), "M01 +25% when empty")
	expect(AugmentV22Effects.move_bonus(["M01"], {"carried_count": 1}) == 0.0, "M01 off when carrying")


func test_m01_absent_gives_no_bonus() -> void:
	expect(AugmentV22Effects.move_bonus([], {"carried_count": 0}) == 0.0, "no card, no bonus")


func test_m03_pickup_after_two_seconds_of_walking() -> void:
	expect(is_equal_approx(AugmentV22Effects.pickup_bonus(["M03"], {"walk_sec": 2.0}), 0.5), "M03 +50% at 2s")
	expect(AugmentV22Effects.pickup_bonus(["M03"], {"walk_sec": 1.9}) == 0.0, "M03 off before 2s")


func test_unimplemented_cards_have_no_effect_yet() -> void:
	expect(AugmentV22Effects.is_implemented("M01"), "M01 implemented")
	expect(AugmentV22Effects.is_implemented("M03"), "M03 implemented")
	expect(not AugmentV22Effects.is_implemented("ZZ99"), "ZZ99 not implemented yet")
	expect(AugmentV22Effects.move_bonus(["ZZ99"], {"carried_count": 0}) == 0.0, "unimplemented ZZ99 adds nothing")


func test_c02_bonus_only_while_bag_full() -> void:
	expect(is_equal_approx(AugmentV22Effects.move_bonus(["C02"], {"c02_active": true}), 0.2), "C02 +20% while the bag is full")
	expect(AugmentV22Effects.move_bonus(["C02"], {"c02_active": false}) == 0.0, "C02 off when the bag has room")
	expect(AugmentV22Effects.is_implemented("C02"), "C02 implemented")


func test_direct_store_event_counts() -> void:
	var e = Engine.get_main_loop().root.get_node("EconomyManager")
	var before: int = e.v22_counts["store"]
	e.v22_on_direct_store(10001)
	expect(e.v22_counts["store"] == before + 1, "direct store counted")
	e.v22_first_store.erase(10001)
	e.v22_counts["store"] = before


func test_c03_doubles_store_range_only_with_one_item() -> void:
	expect(AugmentV22Effects.store_range_mul(["C03"], {"carried_count": 1}) == 2.0, "C03 x2 with one item")
	expect(AugmentV22Effects.store_range_mul(["C03"], {"carried_count": 2}) == 1.0, "C03 off with two items")
	expect(AugmentV22Effects.store_range_mul([], {"carried_count": 1}) == 1.0, "no card, no change")
	expect(AugmentV22Effects.is_implemented("C03"), "C03 implemented")


func test_o02_and_c05_are_registered_as_implemented() -> void:
	expect(AugmentV22Effects.is_implemented("O02"), "O02 implemented")
	expect(AugmentV22Effects.is_implemented("C05"), "C05 implemented")
	expect(AugmentV22Effects.O02_EXTRA == 2, "O02 gives two extra picks")
	expect(AugmentV22Effects.C05_EXTRA == 4, "C05 gives four extra stores")


func test_o02_charge_only_when_card_held_and_consumed_once() -> void:
	var e = Engine.get_main_loop().root.get_node("EconomyManager")
	var saved_mode: bool = e.v22_mode
	var saved_aug = e.augments.duplicate()
	e.v22_mode = true
	e.augments = {}
	e.v22_o02_charge = false
	e.v22_on_shelves_full()
	expect(e.v22_o02_pending() == 0, "no charge without O02")
	e.augments = {"O02": 1}
	e.v22_on_shelves_full()
	expect(e.v22_o02_pending() == 2, "O02 charged after filling shelves")
	e.v22_o02_done()
	expect(e.v22_o02_pending() == 0, "charge consumed once")
	e.v22_mode = saved_mode
	e.augments = saved_aug
	e.v22_o02_charge = false


func test_o03_and_d01_move_bonus_while_active() -> void:
	expect(is_equal_approx(AugmentV22Effects.move_bonus(["O03"], {"o03_active": true}), 0.25), "O03 +25% active")
	expect(AugmentV22Effects.move_bonus(["O03"], {"o03_active": false}) == 0.0, "O03 off")
	expect(is_equal_approx(AugmentV22Effects.move_bonus(["D01"], {"d01_active": true}), 0.35), "D01 +35% active")
	expect(AugmentV22Effects.move_bonus(["D01"], {"d01_active": false}) == 0.0, "D01 off")
	expect(AugmentV22Effects.pickup_bonus(["D03"], {"d03_active": true}) == 0.0, "D03 no longer widens the pickup range")
	expect(is_equal_approx(AugmentV22Effects.pickup_bonus(["D03", "M03"], {"walk_sec": 2.0}), 0.5), "other range cards keep their bonus next to D03")
	expect(AugmentV22Effects.A02_EXTRA == 3 and AugmentV22Effects.is_implemented("A02"), "A02 +3 picks, implemented")
	expect(is_equal_approx(AugmentV22Effects.move_bonus(["M01", "O03", "D01"], {"carried_count": 0, "o03_active": true, "d01_active": true}), 0.85), "combined move bonus adds without cap (DEC-05): 0.25 + 0.25 + 0.35")


func test_o03_streak_starts_on_second_store_to_same_shelf() -> void:
	var e = Engine.get_main_loop().root.get_node("EconomyManager")
	var saved_mode: bool = e.v22_mode
	var saved_aug = e.augments.duplicate()
	e.v22_mode = true
	e.augments = {"O03": 1}
	e.v22_timers = {}
	e.v22_last_shelf = ""
	e.v22_streak = 0
	e.v22_on_direct_store(101, "shelf_a")
	expect(not e.v22_timers.has("O03"), "first store does not start O03")
	e.v22_on_direct_store(102, "shelf_a")
	expect(e.v22_timers.has("O03"), "second consecutive store starts O03")
	e.v22_timers = {}
	e.v22_on_direct_store(103, "shelf_b")
	expect(not e.v22_timers.has("O03"), "changing shelf resets the streak")
	e.v22_mode = saved_mode
	e.augments = saved_aug
	e.v22_timers = {}
	e.v22_streak = 0


func test_o01_o04_take_o05_multipliers() -> void:
	expect(is_equal_approx(AugmentV22Effects.store_mul(["O01"], ["ore", "wood"], "ore"), 1.5), "O01 1.5 when same kind on shelf")
	expect(AugmentV22Effects.store_mul(["O01"], ["wood"], "ore") == 1.0, "O01 off when kind absent")
	expect(AugmentV22Effects.store_mul(["O04"], ["ore", "ore"], "ore") == 2.0, "O04 2x for single-kind shelf with 2+")
	expect(AugmentV22Effects.store_mul(["O04"], ["ore"], "ore") == 1.0, "O04 needs 2+ items")
	expect(is_equal_approx(AugmentV22Effects.store_mul(["O01", "O04"], ["ore", "ore"], "ore"), 2.5), "O01 and O04 add (1 + 0.5 + 1 = 2.5, DEC-03)")
	expect(AugmentV22Effects.take_mul(["O05"], ["ore", "ore"]) == 2.0, "O05 2x take from single-kind shelf")
	expect(AugmentV22Effects.take_mul(["O05"], ["ore", "wood"]) == 1.0, "O05 off for mixed shelf")
	expect(AugmentV22Effects.is_implemented("O01") and AugmentV22Effects.is_implemented("O04") and AugmentV22Effects.is_implemented("O05"), "O01 O04 O05 implemented")


func test_m02_m05_r01_move_bonus() -> void:
	expect(is_equal_approx(AugmentV22Effects.move_bonus(["M02"], {"m02_active": true}), 0.2), "M02 +20% active")
	expect(is_equal_approx(AugmentV22Effects.move_bonus(["M05"], {"m05_active": true}), 0.4), "M05 +40% active")
	expect(is_equal_approx(AugmentV22Effects.move_bonus(["R01"], {"floor_high": true}), 0.25), "R01 +25% when floor high")
	expect(AugmentV22Effects.move_bonus(["R01"], {"floor_high": false}) == 0.0, "R01 off when floor low")
	expect(AugmentV22Effects.is_implemented("C01") and AugmentV22Effects.is_implemented("M02") and AugmentV22Effects.is_implemented("M05") and AugmentV22Effects.is_implemented("R01"), "M02 M05 C01 R01 implemented")


func test_all_42_cards_are_registered_in_effect_registry() -> void:
	var n := 0
	for c in AugmentV22Round.cards():
		if AugmentV22Effects.is_implemented(str(c["id"])):
			n += 1
	expect(AugmentV22Round.cards().size() == 42 and n == 42, "all 42 V2.2 IDs in effect registry (got %d)" % n)


func test_r06_last_chance_once_per_run() -> void:
	var e = Engine.get_main_loop().root.get_node("EconomyManager")
	var saved_mode: bool = e.v22_mode
	var saved_aug: Dictionary = e.augments
	e.v22_mode = true
	e.augments = {"R06": 1}
	e.v22_r06_used = false
	e.v22_r06_active = false
	expect(e.v22_r06_start(), "R06 starts once")
	expect(e.v22_r06_active and is_equal_approx(e.v22_r06_left, 15.0), "R06 lasts 15 seconds")
	e.v22_r06_active = false
	expect(not e.v22_r06_start(), "R06 does not start a second time in the same run")
	e.v22_mode = saved_mode
	e.augments = saved_aug
	e.v22_r06_used = false


func test_debug_grant_is_isolated_from_meta_and_saves() -> void:
	var e = Engine.get_main_loop().root.get_node("EconomyManager")
	var meta = Engine.get_main_loop().root.get_node("MetaService")
	var saved_aug: Dictionary = e.augments
	var saved_mode: bool = e.v22_mode
	e.augments = {}
	DebugPlay.end()
	var had: bool = meta.codex_augments.has("M01")
	var r: Dictionary = e.debug_v22_grant("M01")
	expect(r["ok"] and e.augments.has("M01"), "debug grant gives the card")
	expect(meta.codex_augments.has("M01") == had, "debug grant does not write the permanent codex")
	expect(DebugPlay.active, "debug grant enters the isolated test mode")
	expect(not e.debug_v22_grant("M01")["ok"], "duplicate grant is refused")
	expect(not e.debug_v22_grant("ZZ99")["ok"], "unknown card is refused")
	e.debug_v22_clear()
	expect(e.augments.is_empty(), "clear removes test augments")
	e.augments = saved_aug
	e.v22_mode = saved_mode
	DebugPlay.end()


func test_debug_play_protects_meta_and_save_files() -> void:
	var meta = Engine.get_main_loop().root.get_node("MetaService")
	var e = Engine.get_main_loop().root.get_node("EconomyManager")
	var saved_path: String = meta.path
	var saved_points: int = meta.points
	var saved_aug: Dictionary = e.augments.duplicate()
	var saved_mode: bool = e.v22_mode
	var original_save := FileAccess.get_file_as_bytes(SaveService.PATH) if FileAccess.file_exists(SaveService.PATH) else PackedByteArray()
	var meta_path := "user://meta_debug_play_test.cfg"
	meta.path = meta_path
	meta.points = 7
	meta.save_meta()  # 실제 테스트용 파일에만 쓴다
	var before := FileAccess.get_file_as_string(meta_path)
	SaveService.save_point("village_clear")
	var save_before := FileAccess.get_sha256(SaveService.PATH)
	expect(not save_before.is_empty(), "real save fixture exists")
	DebugPlay.enter()
	meta.points = 999
	meta.codex_augments = ["TEST"]
	meta.save_meta()
	expect(FileAccess.get_file_as_string(meta_path) == before, "test mode does not write the permanent meta file")
	SaveService._write("debug-only")
	expect(SaveService.has_save() and SaveService._read() == "debug-only", "test mode keeps the save in memory")
	expect(FileAccess.get_sha256(SaveService.PATH) == save_before, "test mode does not touch the real save file")
	e.debug_v22_grant("M01")
	DebugPlay.end()
	expect(meta.points == 7 and not meta.codex_augments.has("TEST"), "ending the test restores permanent data")
	expect(not SaveService.has_save() or SaveService._read() != "debug-only", "ending the test discards the memory save")
	expect(FileAccess.get_sha256(SaveService.PATH) == save_before, "real save unchanged after exiting debug")
	meta.path = saved_path
	meta.points = saved_points
	e.augments = saved_aug
	e.v22_mode = saved_mode
	if original_save.is_empty():
		SaveService.delete_save()
	else:
		var original := FileAccess.open(SaveService.PATH, FileAccess.WRITE)
		original.store_buffer(original_save)
		original.close()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(meta_path))
