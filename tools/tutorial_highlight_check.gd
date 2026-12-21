# 튜토리얼 대상 강조 실화면 검증 (TUT-V3-01-FIX-02-R01 P04)
# 실제 창 열기 · 실제 전달구역 열림 (퀘스트 진행 중 · 마을 판매) · 실제 마을 판매 흐름을 쓴다. BAG 모드 단독 캡처로 대신하지 않는다.
# 실행: OUT=<캡처 폴더> tools/isolated_run.sh xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-driver opengl3 --resolution 1280x720 -s res://tools/tutorial_highlight_check.gd
# 결과: 표준 출력의 HL 줄 (PASS 또는 실패 사유). 캡처는 OUT 폴더에 <장면>_<해상도>.png 로 남긴다.
extends SceneTree

var room
var dm
var im
var out_dir := ""
var queue: Array = []
var cur: Dictionary = {}
var timer := 0.0
var until_timeout := 0.0
var started := false
var failures := 0


func _initialize() -> void:
	dm = root.get_node("/root/DungeonManager")
	im = root.get_node("/root/ItemManager")
	out_dir = OS.get_environment("OUT")
	if out_dir == "":
		out_dir = "user://hl"
	DirAccess.make_dir_recursive_absolute(out_dir)
	room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	root.add_child(room)
	_build_queue()


func _potion_item(states: Array):
	for id in im.items:
		var it = im.items[id]
		if it.data.item_id == "potion_hp" and it.state in states:
			return it
	return null


func _shelf_potion():
	return _potion_item([ItemInstance.State.STORED])


func _bag_potion():
	for id in im.carried_ids:
		if im.items[id].data.item_id == "potion_hp":
			return im.items[id]
	return null


func _to_shelf_front() -> void:
	room.shelf = room.shelves[0]
	room.player.position = room.shelves[0].bounds().get_center()


func _to_zone() -> void:
	room.player.position = WorldView.delivery_zone().get_center()


func _reopen_inventory() -> void:
	room.close_inventory()
	room.open_inventory()


func _take_potion_to_bag() -> void:
	var p = _shelf_potion()
	if p != null:
		im.take_out(p, room.shelves[0].state)
	room.refresh()


# 결과 문자열: "" 이면 통과
func _ring_on(cell) -> String:
	if cell == null:
		return "no visible cell for the target"
	if not room._target_ring.visible:
		return "ring hidden although the cell is visible"
	var c: Vector2 = room._target_ring.position + room._target_ring.size * 0.5
	var e: Vector2 = cell.get_global_rect().get_center()
	if c.distance_to(e) < 1.0:
		return ""
	return "ring %s != cell %s" % [str(c), str(e)]


func _hidden() -> String:
	return "" if not room._target_ring.visible else "ring still visible"


func _shelf_cell() -> ItemSlot:
	var p = _shelf_potion()
	return room.inventory.visible_cell_of(p.instance_id, "shelf") if p != null else null


func _bag_cell() -> ItemSlot:
	var p = _bag_potion()
	return room.inventory.visible_cell_of(p.instance_id, "bag") if p != null else null


func _build_queue() -> void:
	# 긴급 요청 단계: 실제 입고 · 퀘스트 생성 (8단계 입장 동작 그대로)
	queue.append({"name": "urgent_shelf", "wait": 7.0,
		"act": func() -> void:
			room._step = 8
			room._show_step()
			_to_shelf_front()
			room.open_inventory(),
		"shot": true, "check": func() -> String: return _ring_on(_shelf_cell())})
	queue.append({"name": "urgent_ui_close_hides", "wait": 0.4,
		"act": func() -> void: room.close_inventory(),
		"check": func() -> String: return _hidden()})
	queue.append({"name": "urgent_ui_reopen_refresh", "wait": 7.0,
		"act": func() -> void: room.open_inventory(),
		"check": func() -> String: return _ring_on(_shelf_cell())})
	queue.append({"name": "urgent_bag_zone_open", "wait": 7.0,
		"act": func() -> void:
			_take_potion_to_bag()
			_to_zone()
			_reopen_inventory(),
		"shot": true, "check": func() -> String:
			if not room.inventory.zone_is_open():
				return "zone not open"
			return _ring_on(_bag_cell())})
	queue.append({"name": "urgent_delivered_removes", "wait": 1.0,
		"act": func() -> void:
			var p = _bag_potion()
			if p != null:
				room._inventory_drop("zone", {"ids": [p.instance_id], "from": "bag", "kind": "items"}),
		"check": func() -> String: return _hidden()})
	# 마을 판매 단계: 복귀 후 판매 목록 (튜토리얼 고정 세트) 을 실제로 연다
	queue.append({"name": "village_open", "wait": 0.0,
		"act": func() -> void:
			if not room._ui._village_active:
				room._step = 10
				room._show_step(),
		"until": func() -> bool: return room._ui._village_active, "timeout": 90.0,
		"check": func() -> String: return "" if room._ui._village_active else "village did not open"})
	queue.append({"name": "sell_shelf", "wait": 7.0,
		"act": func() -> void:
			_to_shelf_front()
			_reopen_inventory(),
		"shot": true, "check": func() -> String: return _ring_on(_shelf_cell())})
	queue.append({"name": "sell_bag_zone_open", "wait": 7.0,
		"act": func() -> void:
			_take_potion_to_bag()
			_to_zone()
			_reopen_inventory(),
		"shot": true, "check": func() -> String:
			if not room.inventory.zone_is_open():
				return "zone not open"
			return _ring_on(_bag_cell())})
	queue.append({"name": "sell_delivered_removes", "wait": 1.0,
		"act": func() -> void:
			var p = _bag_potion()
			if p != null:
				room._inventory_drop("zone", {"ids": [p.instance_id], "from": "bag", "kind": "items"}),
		"check": func() -> String: return _hidden()})


func _run_check(step: Dictionary) -> void:
	var res: String = step["check"].call()
	var shot_name := ""
	if step.has("shot"):
		shot_name = "%s_%dx%d.png" % [step["name"], root.get_visible_rect().size.x, root.get_visible_rect().size.y]
		root.get_texture().get_image().save_png(out_dir.path_join(shot_name))
	if res == "":
		print("HL %s PASS %s" % [step["name"], shot_name])
	else:
		failures += 1
		print("HL %s FAIL %s %s" % [step["name"], res, shot_name])


func _process(delta: float) -> bool:
	# 검증 중 퀘스트 시간 초과로 실패 경로가 끼어들지 않게 한다 (시간 판정은 검증 대상이 아님)
	if dm.quests.quest != null:
		dm.quests.quest.remaining = 999.0
	if not started:
		if room._guide_running and room.inventory != null:
			started = true
		return false
	if cur.is_empty():
		if queue.is_empty():
			print("HL SUMMARY failures=%d" % failures)
			quit()
			return false
		cur = queue.pop_front()
		cur["act"].call()
		timer = float(cur.get("wait", 0.0))
		until_timeout = float(cur.get("timeout", 0.0))
		if not cur.has("until") and timer <= 0.0:
			_run_check(cur)
			cur = {}
		return false
	if cur.has("until"):
		until_timeout -= delta
		if cur["until"].call() or until_timeout <= 0.0:
			_run_check(cur)
			cur = {}
		return false
	timer -= delta
	if timer <= 0.0:
		_run_check(cur)
		cur = {}
	return false
