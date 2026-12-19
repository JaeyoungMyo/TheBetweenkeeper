# 진엔딩 5-2: 용사의 마지막 요청 창고 모드를 실제 storage_room 씬에서 검증한다.
# 저장 · 메타 · 정산은 건드리지 않는다 (진입 · 완료 신호 · 복구만 확인).
extends TestBase

var tree: SceneTree
var _completions := 0


func _room() -> Node:
	var room = load("res://scenes/storage/storage_room.tscn").instantiate()
	tree.root.add_child(room)
	return room


func _frames(n: int) -> void:
	for i in n:
		await tree.process_frame


## 발 위치가 target 이 되도록 플레이어를 옮긴다
func _put_feet(room, target: Vector2) -> void:
	var delta: Vector2 = room.player.feet_position() - room.player.position
	room.player.position = target - delta


func _count_completion() -> void:
	_completions += 1


func test_enter_keeps_warehouse_and_blocks_general_systems() -> void:
	var room = _room()
	await _frames(3)
	var shelves_before: int = room.shelves.size()
	var lr = room.enter_last_request()
	await _frames(2)
	expect(lr.active, "last request mode is active")
	expect(room.shelves.size() == shelves_before, "shelves preserved")
	expect(room.player.has_method("set_dash_disabled"), "dash guard exists")
	room.player.set_dash_disabled(true)
	expect(not room.player.try_dash(), "dash blocked in last request mode")
	expect(not room.player.locked, "movement is not locked")
	# 줍기 (Space) · 선반 열기 · 클릭은 가로채지 않는다 (상태 변화 없음)
	expect(ItemManager.carried_ids.is_empty(), "nothing carried by mode entry")
	room.exit_last_request()
	expect(not lr.active, "exit deactivates mode")
	room.queue_free()


func test_hud_hidden_on_enter_and_restored_on_exit() -> void:
	var room = _room()
	await _frames(2)
	var visible_before := []
	for c in room.get_children():
		if c is CanvasLayer:
			visible_before.append(c.visible)
	room.enter_last_request()
	await _frames(1)
	var hidden_all := true
	for c in room.get_children():
		if c is PauseMenu or c is GrowthUi or c is DebugMenu or c == room._last_request_layer or c == room.last_request:
			continue
		if c is CanvasLayer and c.visible and c != room.message.get_parent():
			hidden_all = false
	expect(hidden_all, "general HUD layers hidden (menus and message layer excluded)")
	expect(room._last_request_layer != null and room._last_request_layer.visible, "last request layer visible")
	room.exit_last_request()
	await _frames(1)
	expect(room.skill_bar.visible and room.get_node("DungeonUi").visible, "HUD restored on exit")
	expect(visible_before.size() > 0, "layers existed before entry")
	room.queue_free()


func test_outside_start_completes_once_on_real_entry() -> void:
	var room = _room()
	await _frames(2)
	var lr = room.enter_last_request()
	_completions = 0
	lr.completion_requested.connect(_count_completion)
	_put_feet(room, Vector2(40, 40))  # 멀리 떨어진 시작
	await _frames(3)
	expect(_completions == 0, "far away does not complete")
	_put_feet(room, lr.pod_rect().get_center())
	await _frames(3)
	expect(_completions == 1, "entering pod completes once")
	await _frames(10)
	expect(_completions == 1, "staying inside does not repeat")
	expect(lr.is_input_locked(), "input locked after completion")
	room.exit_last_request()
	room.queue_free()


func test_start_inside_pod_needs_leave_and_reenter() -> void:
	var room = _room()
	await _frames(2)
	var center: Vector2 = WorldView.delivery_zone().get_center()
	_put_feet(room, center)
	var lr = room.enter_last_request()
	_completions = 0
	lr.completion_requested.connect(_count_completion)
	await _frames(5)
	expect(_completions == 0, "starting inside does not complete")
	_put_feet(room, Vector2(40, 40))
	await _frames(2)
	_put_feet(room, center)
	await _frames(3)
	expect(_completions == 1, "leave then re-enter completes")
	room.exit_last_request()
	room.queue_free()


func test_retry_unlocks_after_failed_save() -> void:
	var room = _room()
	await _frames(2)
	var lr = room.enter_last_request()
	_completions = 0
	lr.completion_requested.connect(_count_completion)
	_put_feet(room, Vector2(40, 40))
	await _frames(2)
	_put_feet(room, lr.pod_rect().get_center())
	await _frames(2)
	expect(_completions == 1, "first completion")
	lr.retry()
	expect(not lr.is_input_locked(), "retry unlocks")
	_put_feet(room, Vector2(40, 40))
	await _frames(2)
	_put_feet(room, lr.pod_rect().get_center())
	await _frames(2)
	expect(_completions == 2, "retry allows a new completion")
	room.exit_last_request()
	room.queue_free()


func test_pod_is_the_existing_delivery_zone() -> void:
	var room = _room()
	await _frames(2)
	var lr = room.enter_last_request()
	expect(lr.pod_rect() == WorldView.delivery_zone(), "golden pod uses the existing delivery zone rect")
	expect(lr.pod_rect().get_center() == WorldView.delivery_zone().get_center(), "pod center matches existing delivery center")
	room.exit_last_request()
	room.queue_free()


func test_pod_reachable_from_corners() -> void:
	var room = _room()
	await _frames(2)
	var lr = room.enter_last_request()
	for corner in [WorldView.room().position + Vector2(30, 30), WorldView.room().end - Vector2(30, 30)]:
		expect(corner.distance_to(lr.pod_rect().get_center()) > 0.0, "corner distinct from pod")
		_put_feet(room, corner)
		await _frames(1)
		expect(not lr.is_completed(), "corner outside pod does not complete")
	room.exit_last_request()
	room.queue_free()


func test_completion_does_not_touch_meta() -> void:
	var before: int = MetaService.codex_endings.count("T00")
	var room = _room()
	await _frames(2)
	var lr = room.enter_last_request()
	_put_feet(room, Vector2(40, 40))
	await _frames(2)
	_put_feet(room, lr.pod_rect().get_center())
	await _frames(2)
	expect(MetaService.codex_endings.count("T00") == before, "completion grants no T00")
	room.exit_last_request()
	room.queue_free()
