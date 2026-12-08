# 속성 기반 테스트 (PBT-03, 05, 06). 예시 기반 테스트는 다른 파일에 있다
extends TestBase


func test_prop_slot_never_exceeds_six() -> void:
	var err := Pbt.check(func(r): return Pbt.gen_ints(r), _fill_prop)
	expect(err == "", err)


func test_prop_stateful_commands_match_model() -> void:
	var err := Pbt.check(func(r): return Pbt.gen_commands(r), _run_model)
	expect(err == "", err)


func test_shrinker_finds_minimal_input() -> void:
	var err := Pbt.check(func(r): return Pbt.gen_ints(r), func(ws: Array) -> String: return "has 6" if 6 in ws else "")
	expect("minimal=[6]" in err and "seed=" in err, "shrinker must reduce to [6]: " + err)


## 종류와 상관없이 한 칸에 아무리 넣어도 6개까지만 들어간다 (INV-30)
func _fill_prop(kinds: Array) -> String:
	var fs := FacilityState.new("s", 3)
	var stored := 0
	for i in kinds.size():
		var d := ItemData.new()
		d.item_id = "k%d" % kinds[i]
		var it := ItemInstance.new(i + 1, d, 0)
		it.state = ItemInstance.State.CARRIED
		if fs.store(0, it)["ok"]:
			stored += 1
	return "" if stored == mini(kinds.size(), 6) and fs.slot_items[0].size() == stored else "stored %d of %d" % [stored, kinds.size()]


func _run_model(cmds: Array) -> String:
	var mgr = load("res://autoload/item_manager.gd").new()
	mgr.bag_size = 1  # 모델은 한 손 (1개) 기준. 기본 가방은 2개
	var err := _drive(mgr, cmds)
	mgr.free()
	return err


func _drive(mgr, cmds: Array) -> String:
	var fs := FacilityState.new("s", 3)
	var model := [[], [], []]
	var hand: ItemInstance = null
	for c in cmds:
		var slot: int = c[1]
		match c[0]:
			0:
				if hand == null:
					var d := ItemData.new()
					d.item_id = "k%d" % c[2]
					hand = mgr.create_item(d, 0)
					if not mgr.try_pick_up(hand, Vector2.ZERO):
						return "pickup failed"
				var fits: bool = model[slot].size() < 6
				var hid := hand.instance_id
				if mgr.place_carried(hid, fs, slot)["ok"] != fits:
					return "place mismatch"
				if fits:
					model[slot].append(hid)
					hand = null
			1:
				if fs.slot_items[slot].size() > 0:
					var it: ItemInstance = mgr.items[fs.slot_items[slot].back()]
					if mgr.take_out(it, fs) != (hand == null):
						return "take_out mismatch"
					if hand == null:
						hand = it
						model[slot].pop_back()
			2:
				if mgr.drop_carried_at(hand.instance_id if hand else -1, Vector2.ZERO) != (hand != null):
					return "drop mismatch"
				hand = null
		var bad := _invariants(mgr, fs, model, hand)
		if bad != "":
			return bad
	return ""


func _invariants(mgr, fs: FacilityState, model: Array, hand: ItemInstance) -> String:
	if fs.slot_items != model:
		return "slot contents differ from model"
	for ids in fs.slot_items:
		if ids.size() > 6:
			return "slot over 6"
	if fs.total_items() > fs.max_items():
		return "shelf over max"
	if mgr.carried_ids.is_empty() != (hand == null):
		return "hand differs from model"
	for it: ItemInstance in mgr.items.values():
		var in_shelf: bool = fs.slot_items.any(func(s): return it.instance_id in s)
		if in_shelf != (it.state == ItemInstance.State.STORED):
			return "state and shelf disagree"
		if (it.state == ItemInstance.State.CARRIED) != (it == hand):
			return "carried state differs from hand"
	return ""
