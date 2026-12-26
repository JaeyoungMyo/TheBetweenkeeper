# PLAY-FIX-16: 안내창 키보드 포커스 (P02) · 긴급 요청 패널 높이 (P03) · 메인 메뉴 버튼 그림 (P07)
extends TestBase

var tree: SceneTree


func _room() -> Node:
	var room: Node = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	tree.root.add_child(room)
	return room


func test_failure_notices_focus_the_safe_button() -> void:
	var room := _room()
	await tree.process_frame
	var ui = room.find_child("DungeonUi", true, false)
	ui._show_settle_failure("정산 실패 안내")
	await tree.process_frame
	await tree.process_frame
	expect(ui._settle_retry_btn.has_focus(), "settlement failure focuses retry")
	ui._game_over.visible = false
	ui._again_btn.visible = true
	ui._show_clear_failure("저장 실패 안내", "저장 실패")
	ui._true_retry_btn.visible = true
	await tree.process_frame
	await tree.process_frame
	expect(ui._true_retry_btn.has_focus(), "true ending save failure focuses retry, not new game")
	ui._game_over.visible = false
	ui._again_btn.visible = true
	ui._show_clear_failure("결말 확인 실패 안내")
	await tree.process_frame
	await tree.process_frame
	expect(ui._again_btn.has_focus(), "the only button gets focus")
	tree.paused = false
	room.free()


func test_urgent_panel_shrinks_with_fewer_lines() -> void:
	var room := _room()
	await tree.process_frame
	var ui = room.find_child("DungeonUi", true, false)
	ui.set_process(false)
	ui.tutorial_mode = false  # 튜토리얼은 원래 매번 크기를 다시 맞춘다: 본편 조건으로 본다
	var heights: Array[float] = []
	for kinds: Array in [["potion"], ["potion", "weapon", "armor", "food"], ["potion"]]:
		var lines := []
		for k: String in kinds:
			lines.append({"item_kind": k, "required": 2})
		var ctrl := QuestController.new(DungeonManager.delivery)
		ctrl.quest = Quest.new(lines, 30.0, 5)
		ctrl.quest.start()
		ui._quest_box.visible = false
		ui._show_quest(ctrl, "긴급 요청")
		for i in 3:
			await tree.process_frame
		heights.append(ui._quest_box.size.y)
	expect(heights[1] > heights[0] and is_equal_approx(heights[2], heights[0]), "panel height follows the item count: %s" % str(heights))
	room.free()


func test_main_menu_uses_the_seam_free_button_art() -> void:
	var menu: Node = load("res://scenes/main_menu.tscn").instantiate()
	tree.root.add_child(menu)
	await tree.process_frame
	expect(menu.BUTTON_ART.ends_with("popup/buttons_menu/"), "main menu points at the corrected art")
	for kind: String in ["normal", "focus", "pressed", "disabled"]:
		var fixed: Texture2D = load(menu.BUTTON_ART + kind + ".png")
		var original: Texture2D = load(menu.ART + "buttons/" + kind + ".png")
		expect(fixed != null and original != null and fixed.get_size() == original.get_size(), "same size, so layout and hit area stay: %s" % kind)
	menu.free()


func test_debug_dungeon_shows_the_time_stopped_hint_only_while_frozen() -> void:
	var menu := DebugMenu.current
	var room := _room()
	var before := tree.current_scene
	tree.current_scene = room
	await tree.process_frame
	menu._process(0.0)
	expect(not menu._frozen_hint.visible, "normal play shows no hint")
	DebugPlay.enter()
	DebugClock.enter()
	menu._process(0.0)
	expect(menu._frozen_hint.visible and menu._frozen_hint.text == "시간 정지 중 (F1 메뉴에서 재개)", "frozen debug dungeon shows the hint")
	DebugClock.set_held(false)
	menu._process(0.0)
	expect(not menu._frozen_hint.visible, "resume hides the hint")
	DebugClock.set_held(true)
	menu._process(0.0)
	expect(menu._frozen_hint.visible, "stopping again shows it")
	DebugPlay.end()
	menu._process(0.0)
	expect(not menu._frozen_hint.visible and not DebugClock.frozen(), "leaving debug play clears it")
	tree.current_scene = before
	room.free()
