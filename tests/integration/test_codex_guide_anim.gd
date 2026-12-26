# AUGMENT-GUIDE-01-C06: 도감 GIF 가이드 (프레임 타이머). 순서 · 간격 · 반복 · 재진입 · 이탈 시 정지 · 미해금 비공개
extends TestBase


func _index_of(panel, id: String) -> int:
	for i in panel._entries.size():
		if str(panel._entries[i]["key"]) == id:
			return i
	return -1


func test_c06_guide_plays_frames_in_order_and_stops_when_left() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var saved: Array = MetaService.codex_augments.duplicate()
	MetaService.codex_augments = ["C05", "C06"]
	var panel: Control = load("res://scripts/ui/codex_panel.gd").new()
	tree.root.add_child(panel)
	panel.open_at(3, 0)
	var c06 := _index_of(panel, "C06")
	var c05 := _index_of(panel, "C05")
	panel._select(c06)
	expect(panel._aug_frames.size() == 6, "six approved frames are loaded")
	expect(not panel._aug_timer.is_stopped() and is_equal_approx(panel._aug_timer.wait_time, 0.32), "timer runs at 320ms")
	expect(panel._aug_image.texture == panel._aug_frames[0], "starts from the first frame")
	var order: Array = []
	for i in 7:
		panel._next_aug_frame()
		order.append(panel._aug_frames.find(panel._aug_image.texture))
	expect(order == [1, 2, 3, 4, 5, 0, 1], "frames advance in order and loop: %s" % str(order))
	panel._select(c05)
	expect(panel._aug_timer.is_stopped() and panel._aug_frames.is_empty(), "static augment stops the animation")
	expect(panel._aug_image.texture.resource_path.ends_with("guide/c05.png"), "static image is shown")
	panel._select(c06)
	expect(panel._aug_frame == 0 and panel._aug_image.texture == panel._aug_frames[0], "reentry restarts from the first frame")
	await tree.create_timer(0.45).timeout
	expect(panel._aug_frame == 1, "the timer advances one frame after 320ms (frame %d)" % panel._aug_frame)
	panel._set_tab(0)
	expect(panel._aug_timer.is_stopped() and panel._aug_frames.is_empty(), "leaving the tab stops the animation")
	panel._set_tab(3)
	panel._select(c06)
	panel._close()
	expect(panel._aug_timer.is_stopped() and panel._aug_frames.is_empty(), "closing the codex stops the animation")
	MetaService.codex_augments = ["C05"]
	panel.open_at(3, c06)
	expect(not panel._aug_guide.visible and panel._aug_timer.is_stopped(), "locked C06 shows nothing and does not play")
	panel.queue_free()
	MetaService.codex_augments = saved


func test_c07_guide_plays_and_switching_between_gif_guides_restarts() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var saved: Array = MetaService.codex_augments.duplicate()
	MetaService.codex_augments = ["C06", "C07"]
	var panel: Control = load("res://scripts/ui/codex_panel.gd").new()
	tree.root.add_child(panel)
	panel.open_at(3, 0)
	var c06 := _index_of(panel, "C06")
	var c07 := _index_of(panel, "C07")
	panel._select(c07)
	expect(panel._aug_frames.size() == 6 and is_equal_approx(panel._aug_timer.wait_time, 0.32), "C07 loads six frames at 320ms")
	expect(panel._aug_frames[0].resource_path.ends_with("c07/f00.png"), "C07 starts from its first frame")
	for i in 6:
		panel._next_aug_frame()
	expect(panel._aug_frame == 0, "C07 loops after six frames")
	panel._next_aug_frame()
	panel._select(c06)
	expect(panel._aug_frame == 0 and panel._aug_frames[0].resource_path.ends_with("c06/f00.png"), "switching to C06 restarts with C06 frames")
	panel._select(c07)
	expect(panel._aug_frame == 0 and panel._aug_frames[0].resource_path.ends_with("c07/f00.png"), "switching back restarts C07")
	panel._close()
	expect(panel._aug_timer.is_stopped() and panel._aug_frames.is_empty(), "closing stops C07")
	panel.queue_free()
	MetaService.codex_augments = saved


func test_switching_from_gif_guides_to_o01_static_image_leaves_no_animation() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var saved: Array = MetaService.codex_augments.duplicate()
	MetaService.codex_augments = ["C06", "C07", "O01"]
	var panel: Control = load("res://scripts/ui/codex_panel.gd").new()
	tree.root.add_child(panel)
	panel.open_at(3, 0)
	var o01 := _index_of(panel, "O01")
	for gif_id in ["C06", "C07"]:
		panel._select(_index_of(panel, gif_id))
		panel._next_aug_frame()
		panel._select(o01)
		expect(panel._aug_timer.is_stopped() and panel._aug_frames.is_empty(), "%s animation stops on O01" % gif_id)
		expect(panel._aug_image.texture.resource_path.ends_with("guide/o01.png"), "O01 static image replaces the %s frame" % gif_id)
	await tree.create_timer(0.45).timeout
	expect(panel._aug_image.texture.resource_path.ends_with("guide/o01.png"), "no leftover timer changes the O01 image")
	panel.queue_free()
	MetaService.codex_augments = saved


func test_o02_gif_plays_and_hands_over_to_c07_and_o01() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var saved: Array = MetaService.codex_augments.duplicate()
	MetaService.codex_augments = ["C07", "O01", "O02"]
	var panel: Control = load("res://scripts/ui/codex_panel.gd").new()
	tree.root.add_child(panel)
	panel.open_at(3, 0)
	panel._select(_index_of(panel, "O02"))
	expect(panel._aug_frames.size() == 6 and is_equal_approx(panel._aug_timer.wait_time, 0.32), "O02 loads six frames at 320ms")
	var order: Array = []
	for i in 6:
		panel._next_aug_frame()
		order.append(panel._aug_frames.find(panel._aug_image.texture))
	expect(order == [1, 2, 3, 4, 5, 0], "O02 frames advance in order and loop: %s" % str(order))
	panel._select(_index_of(panel, "C07"))
	expect(panel._aug_frame == 0 and panel._aug_frames[0].resource_path.ends_with("c07/f00.png"), "switching to C07 restarts with C07 frames")
	panel._select(_index_of(panel, "O02"))
	expect(panel._aug_frame == 0 and panel._aug_frames[0].resource_path.ends_with("o02/f00.png"), "reentry restarts O02 from the first frame")
	panel._select(_index_of(panel, "O01"))
	expect(panel._aug_timer.is_stopped() and panel._aug_image.texture.resource_path.ends_with("guide/o01.png"), "static O01 stops the O02 animation")
	panel.queue_free()
	MetaService.codex_augments = saved
