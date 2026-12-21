# TUT-V3-01 최종 보완 (P01~P03): 화살표 명판 회피 · 여백 배경 · 선반 칸 강조
extends TestBase

var tree: SceneTree


func _room(scene_tree: SceneTree):
	SaveService.delete_save()
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	scene_tree.root.add_child(room)
	return room


func test_p02_margin_backdrop_exists_below_map() -> void:
	var room = _room(tree)
	await tree.process_frame
	var bg: Node = room.find_child("margin-backdrop", true, false)
	expect(bg != null, "P02: tutorial has a dark backdrop under the map margin")
	if bg != null:
		expect(bg.size.y >= 720.0, "P02: backdrop covers the full 1280x720 viewport")
	room.free()


func test_p01_arrow_moves_below_target_when_it_would_hit_banner() -> void:
	var room = _room(tree)
	await tree.process_frame
	var loc: Dictionary = room.locate("shelf")
	expect(loc["screen"] != Vector2.INF, "P01: shelf has a screen position")
	room._show_target("shelf", true)
	var at: Vector2 = loc["screen"]
	var expect_below: bool = at.y - 92.0 < room.BANNER_CLEAR_Y
	if expect_below:
		expect(room._target_arrow.text == "▲", "P01: arrow points up from below the target when the top spot hits the banner")
		expect(room._target_arrow.position.y > at.y, "P01: arrow sits under the target ring")
	else:
		expect(room._target_arrow.text == "▼", "P01: arrow stays above the target when there is room")
	expect(room._target_arrow.position.y >= room.BANNER_CLEAR_Y - 40.0 or room._target_arrow.text == "▲", "P01: arrow never overlaps the banner plate")
	room.free()


func test_p03_slot_empty_points_at_real_cell() -> void:
	var room = _room(tree)
	await tree.process_frame
	var loc: Dictionary = room.locate("slot_empty")
	expect(loc["where"] == "slot", "P03: empty-slot step points at a shelf cell, not the whole shelf")
	var shelf_loc: Dictionary = room.locate("shelf")
	expect(loc["screen"] != shelf_loc["screen"], "P03: cell center differs from the shelf center")
	room.free()


func test_p03_stored_steps_target_slot_kinds() -> void:
	var room = _room(tree)
	await tree.process_frame
	var kinds := []
	for s in room._steps:
		kinds.append(str(s.get("target", "")))
	expect(kinds.has("slot_empty"), "P03: placement steps use slot_empty")
	expect(kinds.has("slot_stored"), "P03: take-out step uses slot_stored")
	room.free()
