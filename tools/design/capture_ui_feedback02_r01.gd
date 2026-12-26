# UI-FEEDBACK-02-R01 증빙 캡처: 실제 게임 장면에서 바닥 한계 경고 · 보관 거절 대사를 발생시켜 PNG 로 저장한다.
# 사용: tools/isolated_run.sh xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --resolution 1920x1080 --fixed-fps 60 -s res://tools/design/capture_ui_feedback02_r01.gd -- --out=<폴더>
# 보관 거절은 실제 마우스 끌기 입력으로 일으킨다. 직접 호출 · 상태 주입은 state.txt 에 "주입" 으로 남긴다.
extends SceneTree

var _out := "user://ui_feedback02_r01"
var _scene: Node = null
var _log := ""
var _last_mouse := Vector2.ZERO


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(_out)
	_scene = (load("res://scenes/game/game.tscn") as PackedScene).instantiate()
	root.add_child(_scene)
	_run()


func _n(name: String) -> Node:
	return root.get_node(name)


func _ui() -> Node:
	return _scene.find_child("DungeonUi", true, false)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _note(id: String, note: String) -> void:
	var ui = _ui()
	var room = ui.room
	var k = room.keeper
	_log += "%s | %s | 말풍선='%s'(보임=%s, 우선순위=%d, 경과=%.2f) | 상단 알림줄='%s' 배너=%s | 최후의 야근 패널=%s 남은 %.1f초 | 바닥 %d/%d | 창 열림=%s\n" % [
		id, note, k.current_text if k.visible else "", str(k.visible), k.current_priority, k._age,
		room.message.text, str(ui._banner != null and is_instance_valid(ui._banner)),
		str(ui._r06_panel.visible), _n("EconomyManager").v22_r06_left, _n("DungeonManager").floor_count(), _n("DungeonManager").floor_limit(), str(room.inventory_open())]


func _shot(id: String, note: String) -> void:
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(_out.path_join(id + ".png"))
	RenderingServer.render_loop_enabled = false
	_note(id, "%s | %dx%d" % [note, img.get_width(), img.get_height()])


## GIF 용 연속 프레임 (4프레임 = 1/15초 간격). during(i) 로 중간에 입력을 넣는다
func _record(prefix: String, count: int, during := Callable()) -> void:
	RenderingServer.render_loop_enabled = true
	DirAccess.make_dir_recursive_absolute(_out.path_join("frames_" + prefix))
	for i in count:
		if during.is_valid():
			during.call(i)
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.resize(960, 540, Image.INTERPOLATE_LANCZOS)
		img.save_png(_out.path_join("frames_%s/%03d.png" % [prefix, i]))
		await _frames(3)
	RenderingServer.render_loop_enabled = false


## ---- 실제 마우스 입력 ----

func _mouse_move(at: Vector2, held: bool) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = root.get_final_transform() * at
	ev.global_position = ev.position
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	ev.relative = ev.position - _last_mouse
	_last_mouse = ev.position
	Input.warp_mouse(ev.position)
	Input.parse_input_event(ev)


func _mouse_button(at: Vector2, pressed: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.position = root.get_final_transform() * at
	ev.global_position = ev.position
	ev.pressed = pressed
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	Input.parse_input_event(ev)


func _drag(from: Vector2, to: Vector2) -> void:
	_mouse_move(from, false)
	await _frames(3)
	_mouse_button(from, true)
	await _frames(3)
	_log += "  끌기 %s -> %s, 누른 곳의 컨트롤=%s\n" % [from, to, str(root.gui_get_hovered_control())]
	for i in 8:
		_mouse_move(from.lerp(to, (i + 1) / 8.0), true)
		await _frames(2)
	_log += "  끌기 시작됨=%s\n" % str(root.gui_is_dragging())
	_log += "  놓는 곳=%s 커서=%s\n" % [to, root.get_mouse_position()]
	_mouse_button(to, false)
	await _frames(3)


func _slot_center(target: String, filled: bool) -> Vector2:
	var inv = _ui().room.inventory
	for s in inv._all_slots():
		if s.target == target and (s.item_id >= 0) == filled and s.is_visible_in_tree():
			return s.get_global_rect().get_center()
	for d in inv.find_children("*", "Control", true, false):
		if d.get("target") == target and d.is_visible_in_tree():
			return d.get_global_rect().get_center()
	_log += "  대상 없음: %s\n" % target
	return Vector2.ZERO


## ---- 상태 준비 (주입) ----

func _clear_items() -> void:
	var items := _n("ItemManager")
	var room = _ui().room
	for id in room.views.keys():
		room.views[id].queue_free()
	room.views.clear()
	items.items.clear()
	items.carried_ids.clear()
	for s in room.shelves:
		for slot: Array in s.state.slot_items:
			slot.clear()
	room.refresh()


func _carry(path: String) -> Object:
	var room = _ui().room
	var it = room.add_item(load(path), room.player.position)
	_n("ItemManager").try_pick_up(it, it.world_position)
	return it


func _to_shelf() -> void:
	var room = _ui().room
	var b: Rect2 = room.shelves[0].bounds()
	room.player.position = Vector2(b.get_center().x, b.end.y + 20)


func _floor_item(i: int) -> void:
	var room = _ui().room
	var kinds := ["potion_hp", "wooden_sword", "leather_armor"]
	room.add_item(load("res://data/items/%s.tres" % kinds[i % 3]), Vector2(360 + (i % 9) * 66, 200 + (i / 9) * 55))


func _run() -> void:
	await _frames(30)
	root.position = Vector2i.ZERO  # 가상 화면에서 커서 좌표와 창 좌표를 맞춘다
	await _frames(5)
	RenderingServer.render_loop_enabled = false
	var dm := _n("DungeonManager")
	var eco := _n("EconomyManager")
	var room = _ui().room
	await _frames(120)
	_ui()._running = false  # 주입: 촬영 중 입고 · 전투 진행을 멈춘다 (바닥 한도 판정 · 유예 시간은 계속 돈다)
	dm.quests.clear_pending()

	# ---- STEP01: 바닥 한계 초과 경고 ----
	eco.augments = {"R06": 1}  # 주입: 경고는 증강 '최후의 야근' 보유 시에만 생긴다
	var limit: int = dm.floor_limit()
	var i := 0
	while dm.floor_count() < limit:
		_floor_item(i)
		i += 1
	await _frames(90)
	await _shot("SS-00_before_overflow", "한계 초과 직전 (바닥 = 한계)")
	_floor_item(i)  # 주입: 한 개 더 → 기존 판정이 유예를 시작한다
	await _record("overflow", 45)
	_note("GIF_overflow", "녹화 끝")
	# 같은 상태를 다시 만들어 정지 화면을 찍는다 (판당 1회라 사용 표시를 되돌린다)
	eco.v22_r06_active = false
	eco.v22_r06_used = false
	room.keeper.clear()
	await _frames(2)
	await _frames(24)
	await _shot("SS-01_overflow_line", "한계 초과 직후 (주입: 유예 사용 표시 되돌림)")
	await _frames(200)
	await _shot("SS-02_overflow_hud_timer", "한계 초과 상태 지속 (약 4초 뒤, 대사 반복 없음)")
	eco.v22_r06_active = false
	eco.v22_r06_used = false
	room.keeper.clear()
	_to_shelf()
	_carry("res://data/items/potion_hp.tres")
	_floor_item(i + 1)
	await _frames(20)
	room.open_inventory()
	await _frames(20)
	await _shot("SS-03_overflow_with_window", "창을 연 상태에서도 경고 유지")
	room.close_inventory()

	# ---- STEP02: 보관 거절 ----
	eco.v22_r06_active = false
	eco.augments = {}
	room.keeper.clear()
	_clear_items()
	_to_shelf()
	await _frames(20)
	var state = room.shelves[0].state
	while state.slot_items[0].size() < state.slot_limit:
		_n("ItemManager").place_carried(_carry("res://data/items/potion_hp.tres").instance_id, state, 0)
	_carry("res://data/items/wooden_sword.tres")
	room.refresh()
	await _frames(10)
	room.open_inventory()
	await _frames(20)
	await _drag(_slot_center("bag", true), _slot_center("shelf:0", true))
	await _frames(18)
	await _shot("SS-04_slot_full", "가득 찬 선반 칸에 끌어 놓기 (실제 마우스)")
	await _frames(120)
	var from := _slot_center("bag", true)
	var to := _slot_center("shelf:0", true)
	await _record("slot_full_repeat", 40, func(f: int) -> void:
		if f in [2, 10, 18]:
			_drag(from, to))
	_note("GIF_slot_full_repeat", "같은 거절 3회 연속 (실제 마우스)")
	await _frames(120)

	while _n("ItemManager").has_room():
		_carry("res://data/items/potion_hp.tres")
	room.refresh()
	await _frames(20)
	await _drag(_slot_center("shelf:0", true), _slot_center("bag", true))
	await _frames(18)
	await _shot("SS-05_bag_full", "보자기가 가득 찬 상태에서 선반 → 보자기 (실제 마우스)")
	room.close_inventory()
	await _frames(120)

	_clear_items()
	room.player.global_position = room.zone_click_rect.get_center()
	await _frames(20)
	_carry("res://data/items/wooden_sword.tres")
	room.refresh()
	room.open_inventory()
	await _frames(20)
	await _drag(_slot_center("bag", true), _slot_center("zone", false))
	await _frames(18)
	await _shot("SS-06_zone_closed", "닫힌 전달구역에 끌어 놓기 (실제 마우스)")
	await _frames(120)
	room._on_inventory_reason("내려놓지 못한 아이템이 있어요")
	await _frames(18)
	await _shot("SS-07_cant_place", "주입: 사유 처리 함수 직접 호출 (정상 조작으로는 재현 경로 없음)")
	room.close_inventory()
	await _frames(120)
	_clear_items()
	_to_shelf()
	await _frames(20)
	room.open_inventory()
	room._drop_far = true
	room._on_inventory_reason("칸이 가득 찼어요")
	await _frames(18)
	await _shot("SS-08_too_far", "주입: 거리 부족으로 못 옮긴 경우 직접 호출")

	var f := FileAccess.open(_out.path_join("state.txt"), FileAccess.WRITE)
	f.store_string(_log)
	f.close()
	quit(0)
