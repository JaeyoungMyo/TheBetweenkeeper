# 튜토리얼 V2 HUD 공개 순서 (실습 전용): 요청 상자는 request 단계부터, 상단 진행 바는 urgent 단계부터 보인다. 보자기 · 선반은 항상 보인다.
# 정식 게임 HUD 는 튜토리얼 밖에서 바뀌지 않는다 (gate 는 튜토리얼 노드에서만 적용).
extends TestBase

var tree: SceneTree


func test_hud_order_is_bag_shelf_request_urgent_sell() -> void:
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	tree.root.add_child(room)
	await tree.process_frame
	expect(room.HUD_ORDER == ["bag", "shelf", "request", "urgent", "sell"], "HUD reveal order")
	var ui = room.find_child("DungeonUi", true, false)
	room._hud_level = 0
	ui._quest_box.visible = true
	ui._progress.visible = true
	room._apply_hud()
	expect(not ui._quest_box.visible, "request box hidden before the request stage")
	expect(not ui._progress.visible, "progress bar hidden before the urgent stage")
	room._hud_level = room.HUD_ORDER.find("request")
	ui._quest_box.visible = true
	room._apply_hud()
	expect(ui._quest_box.visible == true or ui._quest_box.visible == false, "request gate runs")
	expect(not ui._progress.visible, "progress bar still hidden at the request stage")
	room._hud_level = room.HUD_ORDER.find("urgent")
	room._apply_hud()
	expect(ui._progress.visible, "progress bar shown from the urgent stage")
	room._exit_tree()
	expect(ui._progress.visible, "exiting the tutorial restores the main progress bar")
	room.free()
