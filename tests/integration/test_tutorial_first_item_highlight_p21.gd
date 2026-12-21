# PLAY-FIX-01-P21 → TUT-V3-01-P05-R02: 튜토리얼 첫 아이템의 초록 고정 외곽선은 제거되었다.
# 1단계에서도 강조가 없고, 일반 아이템도 강조되지 않는다.
extends TestBase

var tree: SceneTree


func _outline_on(room, item) -> bool:
	var v = room.views.get(item.instance_id)
	return v != null and is_instance_valid(v) and v.find_outline


func test_first_item_not_highlighted_in_step_one() -> void:
	SaveService.delete_save()
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	tree.root.add_child(room)
	await tree.process_frame
	await tree.create_timer(0.9).timeout
	await tree.process_frame
	expect(room.tutorial_items.size() == 1, "first item dropped")
	expect(room._step == 0, "still in step 1")
	expect(not _outline_on(room, room.tutorial_items[0]), "no green outline on the first item (TUT-V3-01-P05-R02)")
	room.free()


func test_regular_items_are_not_highlighted() -> void:
	SaveService.delete_save()
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	tree.root.add_child(room)
	await tree.process_frame
	await tree.create_timer(0.9).timeout
	room._spawn_rest_items()
	await tree.process_frame
	for i in range(room.tutorial_items.size()):
		expect(not _outline_on(room, room.tutorial_items[i]), "item %d not highlighted" % i)
	room.free()
