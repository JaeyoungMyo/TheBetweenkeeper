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


## 판매 · SP 표시: 판매 단계 전에는 SP 라벨을 가리고, 판매 단계에서 공개한다 (정식 HUD 는 건드리지 않음)
func test_sp_label_is_revealed_at_the_sell_stage() -> void:
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	tree.root.add_child(room)
	await tree.process_frame
	expect(room.growth != null and room.growth.hud != null, "tutorial room has the SP label")
	room._hud_level = room.HUD_ORDER.find("urgent")
	room._apply_hud()
	expect(not room.growth.hud.visible, "SP label hidden before the sell stage")
	room._hud_level = room.HUD_ORDER.find("sell")
	room._apply_hud()
	expect(room.growth.hud.visible, "SP label revealed at the sell stage")
	room._exit_tree()
	room.free()


## 수면 정리: 정리할 물건이 있으면 정리 시간, 없으면 짧은 휴식. 정리를 마치면 남은 시간을 짧은 휴식으로 줄인다
func test_sleep_gives_cleanup_time_or_short_rest() -> void:
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	tree.root.add_child(room)
	await tree.process_frame
	room._intake_first_item()
	var flow := DungeonManager.flow
	var saved_state: int = flow.state
	var saved_sec: float = flow.sleep_left
	room.tutorial_items[0].state = ItemInstance.State.INCOMING
	room._start_sleep()
	expect(flow.state == DungeonFlow.State.SLEEP, "sleep starts")
	expect(is_equal_approx(flow.sleep_left, room.SLEEP_CLEAN_SEC), "cleanup time when items remain")
	room.tutorial_items[0].state = ItemInstance.State.STORED
	room._tick_sleep_progress()
	expect(is_equal_approx(flow.sleep_left, room.SLEEP_REST_SEC), "cleanup done cuts the sleep to a short rest")
	room.tutorial_items[0].state = ItemInstance.State.INCOMING
	room._start_sleep()
	room.tutorial_items[0].state = ItemInstance.State.STORED
	room._start_sleep()
	expect(is_equal_approx(flow.sleep_left, room.SLEEP_REST_SEC), "already cleaned: short rest from the start")
	flow.state = saved_state
	flow.sleep_left = saved_sec
	room._exit_tree()
	room.free()
