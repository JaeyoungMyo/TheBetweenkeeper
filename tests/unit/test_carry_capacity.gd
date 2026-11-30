# 손에 드는 개수: 기본 1 (RQ1), 증강 · 스킬을 합쳐 최대 15
extends TestBase


func test_bag_grows_to_fifteen_and_stops() -> void:
	var mgr = load("res://autoload/item_manager.gd").new()
	expect(mgr.capacity() == 1, "default 1")
	expect(mgr.upgrade_bag(1) and mgr.capacity() == 2, "+1 (normal)")
	expect(mgr.upgrade_bag(2) and mgr.capacity() == 4, "+2 (rare)")
	expect(mgr.upgrade_bag(3) and mgr.capacity() == 7, "+3 (epic)")
	expect(mgr.upgrade_bag(3) and mgr.capacity() == 10, "+3 again")
	expect(mgr.upgrade_bag(3) and mgr.capacity() == 13, "+3 again")
	expect(mgr.upgrade_bag(3) and mgr.capacity() == 15, "clamped at 15")
	expect(not mgr.upgrade_bag(1), "no bag growth beyond 15")
	for i in 16:
		var d := ItemData.new()
		d.item_id = "x"
		var item = mgr.create_item(d, 0)
		expect(mgr.try_pick_up(item, Vector2.ZERO) == (i < 15), "pick %d" % i)
	mgr.free()


func test_capacity_bounds() -> void:
	expect(CarryRules.capacity(0) == 1 and CarryRules.capacity(99) == 15, "clamped between 1 and 15")
