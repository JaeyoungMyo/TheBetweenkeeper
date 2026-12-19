# PLAY-FIX-01-P21: 튜토리얼 1단계의 첫 아이템은 초록 외곽선으로 강조되고, 획득 · 단계 종료 · 화면 나가기 때 해제된다.
# 일반 아이템 (튜토리얼 밖) 과 다른 단계에는 강조가 없다.
extends TestBase

var tree: SceneTree


func _outline_on(room, item) -> bool:
	var v = room.views.get(item.instance_id)
	return v != null and is_instance_valid(v) and v.find_outline


func test_first_item_highlighted_in_step_one_and_released_on_pickup() -> void:
	SaveService.delete_save()
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	tree.root.add_child(room)
	await tree.process_frame
	await tree.create_timer(0.9).timeout
	await tree.process_frame
	expect(room.tutorial_items.size() == 1, "first item dropped")
	var first = room.tutorial_items[0]
	expect(room._step == 0, "still in step 1")
	expect(_outline_on(room, first), "first item is highlighted in step 1")
	expect(room.views[first.instance_id].find_outline, "outline flag set on the item view")
	var im = room.get_node("/root/ItemManager")
	im.try_pick_up(first, first.world_position)
	await tree.process_frame
	expect(not _outline_on(room, first), "highlight released after pickup")
	room.free()


func test_highlight_not_shown_after_step_one_and_released_on_exit() -> void:
	SaveService.delete_save()
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	tree.root.add_child(room)
	await tree.process_frame
	await tree.create_timer(0.9).timeout
	await tree.process_frame
	var first = room.tutorial_items[0]
	expect(_outline_on(room, first), "highlighted before exit")
	room._step = 1
	await tree.process_frame
	expect(not _outline_on(room, first), "highlight removed when step 1 ends")
	room._step = 0
	await tree.process_frame
	expect(_outline_on(room, first), "highlight returns while still step 1 and item incoming")
	room._exit_tree()
	expect(room._hl_view == null, "exit clears the highlight reference")
	expect(not _outline_on(room, first), "exit removes the outline")
	room.free()


func test_regular_items_are_not_highlighted() -> void:
	SaveService.delete_save()
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	tree.root.add_child(room)
	await tree.process_frame
	await tree.create_timer(0.9).timeout
	room._spawn_rest_items()
	await tree.process_frame
	expect(_outline_on(room, room.tutorial_items[0]), "only the first item is highlighted")
	for i in range(1, room.tutorial_items.size()):
		expect(not _outline_on(room, room.tutorial_items[i]), "item %d not highlighted" % i)
	room.free()
