# 손에 드는 개수: 기본 2, 가방 확장 증강으로 최대 12
extends TestBase


func test_bag_grows_to_twelve_and_stops() -> void:
	var mgr = load("res://autoload/item_manager.gd").new()
	expect(mgr.capacity() == 2, "default 2")
	expect(mgr.upgrade_bag(1) and mgr.capacity() == 3, "+1 (normal)")
	expect(mgr.upgrade_bag(2) and mgr.capacity() == 5, "+2 (rare)")
	expect(mgr.upgrade_bag(3) and mgr.capacity() == 8, "+3 (epic)")
	expect(mgr.upgrade_bag(3) and mgr.capacity() == 11, "+3 again")
	expect(mgr.upgrade_bag(3) and mgr.capacity() == 12, "clamped at 12")
	expect(not mgr.upgrade_bag(1), "no bag growth beyond 12")
	for i in 13:
		var d := ItemData.new()
		d.item_id = "x"
		var item = mgr.create_item(d, 0)
		expect(mgr.try_pick_up(item, Vector2.ZERO) == (i < 12), "pick %d" % i)
	mgr.free()


func test_capacity_bounds() -> void:
	expect(CarryRules.capacity(0) == 1 and CarryRules.capacity(99) == 12, "clamped between 1 and 12")
