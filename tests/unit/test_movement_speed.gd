# BR-U1-09: 이동 속도는 든 아이템과 무관하다
extends TestBase


func test_speed_does_not_change_with_carried_items() -> void:
	ItemManager.reset_run()
	var p := PlayerController.new()
	Engine.get_main_loop().root.add_child(p)
	var before := p.current_speed()
	ItemManager.bag_size = 5
	for i in 5:
		var it := ItemManager.create_item(load("res://data/items/copper_ore.tres"), 0)
		it.state = ItemInstance.State.CARRIED
		ItemManager.carried_ids.append(it.instance_id)
	expect(p.current_speed() == before, "speed same with 5 carried (%.1f vs %.1f)" % [p.current_speed(), before])
	p.free()
	ItemManager.reset_run()
