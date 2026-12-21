# 튜토리얼 자동 플레이 (실제 입력으로 처음부터 끝까지)
# 실행: OUT=<스크린샷 폴더> xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 -s res://tools/tutorial_playthrough.gd
# 메인 메뉴의 튜토리얼 버튼을 마우스로 누르고, 키 (WASD · Space · E · Enter · ESC) 와 마우스 끌기 · 클릭만으로 13단계를 진행한다.
# 단계마다 스크린샷을 남기고, 한 단계에서 오래 멈추면 STUCK 을 찍는다. 끝나면 메인 메뉴로 돌아왔는지 · 완료 표시를 확인한다.
extends SceneTree
# 튜토리얼 자동 플레이: 메인 메뉴에서 튜토리얼 버튼을 마우스로 누르고, 키 · 마우스 끌기만으로 끝까지 진행한다
# TUTORIAL_ALT=1은 회복약을 별도로 꺼내고 마지막에 시작 버튼을 클릭한다.
var alternate := OS.get_environment("TUTORIAL_ALT") == "1"
## HL_CHECK=1: 긴급 요청 (8 · 9단계) · 마을 판매 (11단계) 에서 7초 무입력 뒤 강조 링이 실제 아이템 칸 가운데에 있는지 확인하고 캡처한다 (FIX-02-R01 P04)
var hl := OS.get_environment("HL_CHECK") == "1"
var hl_fail := 0
var out := ""
var room = null
var shots := 0
var t0 := 0
var _last_mouse := Vector2.ZERO


func _initialize() -> void:
	# BK_WINDOW=1280x720 이면 실행 중에 창을 그 크기로 바꾼다 (프로젝트 창 덮어쓰기 1536x864 보다 우선, 검증용)
	var w := OS.get_environment("BK_WINDOW")
	if w != "":
		var parts := w.split("x")
		var sz := Vector2i(int(parts[0]), int(parts[1]))
		DisplayServer.window_set_size(sz)
		root.size = sz
	_run.call_deferred()


func log_(s: String) -> void:
	print("[BOT %6.1fs] %s" % [(Time.get_ticks_msec() - t0) / 1000.0, s])


func shot(tag: String) -> void:
	shots += 1
	root.get_viewport().get_texture().get_image().save_png(out + "/tut_%02d_%s.png" % [shots, tag])


func frames(n: int) -> void:
	for i in n:
		await process_frame


func key(k: Key, ctrl := false) -> void:
	for p in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = k
		ev.physical_keycode = k
		ev.pressed = p
		ev.ctrl_pressed = ctrl
		Input.parse_input_event(ev)
		await frames(3)


func scr(p: Vector2) -> Vector2:
	return root.get_final_transform() * p


func mouse_move(pos: Vector2, mask := 0, ctrl := false) -> void:
	pos = scr(pos)
	Input.warp_mouse(pos)
	var ev := InputEventMouseMotion.new()
	ev.position = pos
	ev.global_position = pos
	ev.button_mask = mask
	ev.ctrl_pressed = ctrl
	ev.relative = pos - _last_mouse
	ev.screen_relative = ev.relative
	_last_mouse = pos
	Input.parse_input_event(ev)
	await frames(1)


func mouse_btn(pos: Vector2, pressed: bool, ctrl := false) -> void:
	pos = scr(pos)
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.position = pos
	ev.global_position = pos
	ev.pressed = pressed
	ev.ctrl_pressed = ctrl
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	Input.parse_input_event(ev)
	await frames(2)


func click(pos: Vector2, ctrl := false) -> void:
	await mouse_move(pos, 0, ctrl)
	await mouse_btn(pos, true, ctrl)
	await mouse_btn(pos, false, ctrl)


func drag(a: Vector2, b: Vector2) -> void:
	await mouse_move(a)
	await mouse_btn(a, true)
	log_("drag %s -> %s hovered=%s" % [a, b, root.gui_get_hovered_control()])
	for i in range(1, 16):
		await mouse_move(a.lerp(b, i / 15.0), MOUSE_BUTTON_MASK_LEFT)
		if i == 5:
			log_("  dragging=%s hovered=%s" % [root.gui_is_dragging(), root.gui_get_hovered_control()])
	await frames(2)
	log_("  before release dragging=%s hovered=%s" % [root.gui_is_dragging(), root.gui_get_hovered_control()])
	await mouse_btn(b, false)
	await frames(4)


func walk_to(target: Vector2, tol := 6.0) -> bool:
	var p = room.player
	var last: Vector2 = p.position
	var still := 0
	for f in 900:
		var d: Vector2 = target - p.position
		if d.length() <= tol:
			break
		for a in ["move_left", "move_right", "move_up", "move_down"]:
			Input.action_release(a)
		if absf(d.x) > 3: Input.action_press("move_right" if d.x > 0 else "move_left")
		if absf(d.y) > 3: Input.action_press("move_down" if d.y > 0 else "move_up")
		await process_frame
		if p.position.distance_to(last) < 0.3:
			still += 1
			if still > 40:
				log_("walk stuck at %s -> %s" % [p.position, target])
				break
		else:
			still = 0
		last = p.position
	for a in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(a)
	await frames(2)
	return p.position.distance_to(target) <= tol + 2


func step() -> int:
	return room._step


func step_text() -> String:
	return room._short(room._steps[room._step]) if room._step < room._steps.size() else "(end)"


func wait_step_change(from: int, max_frames := 600) -> bool:
	for i in max_frames:
		if room == null or not is_instance_valid(room) or room._step != from:
			return true
		await process_frame
	return false


func IM():
	return root.get_node("ItemManager")


func floor_items() -> Array:
	var out_items := []
	for it in IM().items.values():
		if it.state == ItemInstance.State.INCOMING and not IM().carried_ids.has(it.instance_id) and not it.data.item_id == "scroll":
			out_items.append(it)
	return out_items


func pick(it) -> void:
	await walk_to(it.world_position + Vector2(0, 8), 8.0)
	await key(KEY_SPACE)


func shelf_front(i := 0) -> Vector2:
	var b: Rect2 = room.shelves[i].bounds()
	return Vector2(b.get_center().x, b.end.y + 16)


func open_window() -> void:
	if not room.inventory_open():
		await key(KEY_E)
		await frames(4)


func close_window() -> void:
	if room.inventory_open():
		await key(KEY_E)
		await frames(4)


func free_row() -> int:
	var st = room.shelf.state
	for k in st.slot_count:
		if st.slot_items[k].size() < 6:
			return k
	return -1


func center(c: Control) -> Vector2:
	return c.get_global_rect().get_center()


## 보자기의 아이템을 모두 선반 칸으로 끌어 넣는다 (선반 앞에서)
func store_all_carried() -> void:
	await walk_to(shelf_front(), 6.0)
	await open_window()
	var inv = room.inventory
	var guard := 0
	while not IM().carried_ids.is_empty() and guard < 20:
		guard += 1
		var id: int = IM().carried_ids[0]
		var slot = inv._slot_of(id)
		var k := free_row()
		if slot == null or k < 0:
			log_("store: slot=%s row=%d mode=%s" % [slot, k, inv.mode])
			break
		await drag(center(slot), center(inv._shelf_row(k)))
	await close_window()


## 선반에서 kind (또는 category) 아이템을 꺼내 보자기로 끈다
func take_from_shelf(match_fn: Callable) -> bool:
	await walk_to(shelf_front(), 6.0)
	await open_window()
	var inv = room.inventory
	var st = room.shelf.state
	for k in st.slot_count:
		var ids: Array = inv.shelf_row_ids(k)
		for i in ids.size():
			var it = IM().items.get(ids[i])
			if it != null and match_fn.call(it):
				await drag(center(inv.shelf_cell(k, i)), center(inv._bag_drop))
				return true
	return false


func zone_center() -> Vector2:
	return WorldView.delivery_zone().get_center()


func deliver_all() -> void:
	var delivery_step := step()
	await close_window()
	await walk_to(zone_center(), 10.0)
	await open_window()
	var inv = room.inventory
	var guard := 0
	while step() == delivery_step and not IM().carried_ids.is_empty() and guard < 10:
		guard += 1
		# 요청에 필요한 회복약을 먼저 넣는다 (대안 경로는 회복약을 따로 꺼내므로 순서가 다르다)
		var pick_id: int = IM().carried_ids[0]
		for cid in IM().carried_ids:
			if IM().items[cid].data.item_id == "potion_hp":
				pick_id = cid
				break
		var slot = inv._slot_of(pick_id)
		if slot == null:
			break
		await drag(center(slot), center(inv._zone_drop))
		await frames(30)
	await close_window()


# ---------- HL_CHECK: 강조 위치 실화면 검증 ----------

## 무입력 대기. 검증 동안 요청 제한 시간으로 실패 경로가 끼어들지 않게 남은 시간만 유지한다 (강조 판정과 무관)
func hl_idle(sec: float) -> void:
	var dm = root.get_node("DungeonManager")
	var end := Time.get_ticks_msec() + int(sec * 1000.0)
	while Time.get_ticks_msec() < end:
		if dm.quests.quest != null:
			dm.quests.quest.remaining = 999.0
		await process_frame


## 7초 무입력 뒤에도 링이 없으면 최대 6초 더 기다린다 (무입력 6초 정책: 대기 중 상태 변화가 있으면 타이머가 다시 시작된다). 걸린 시간 · 상태 변화를 남긴다
func hl_wait_ring() -> void:
	var t := Time.get_ticks_msec()
	var sig: String = room._state()
	var changes := []
	var dm = root.get_node("DungeonManager")
	while Time.get_ticks_msec() - t < 13000:
		if dm.quests.quest != null:
			dm.quests.quest.remaining = 999.0
		var now: String = room._state()
		if now != sig:
			changes.append("%.1fs %s" % [(Time.get_ticks_msec() - t) / 1000.0, now])
			sig = now
		if Time.get_ticks_msec() - t >= 7000 and room._target_ring.visible:
			break
		await process_frame
	log_("HL ring wait %.1fs idle=%.1f state_changes=%s" % [(Time.get_ticks_msec() - t) / 1000.0, room._idle, changes])


## 회복약이 보이는 칸 (area: shelf · bag). 없으면 null
func hl_potion_cell(area: String):
	for id in IM().items:
		if IM().items[id].data.item_id == "potion_hp":
			var c = room.inventory.visible_cell_of(id, area)
			if c != null:
				return c
	return null


func hl_report(tag: String, res: String) -> void:
	var img := root.get_viewport().get_texture().get_image()  # 이름은 실제 캡처 크기 (창 크기 덮어쓰기와 무관)
	var name := "hl_%s_%dx%d" % [tag, img.get_width(), img.get_height()]
	img.save_png(out + "/%s.png" % name)
	if res == "":
		log_("HL %s PASS step=%d" % [name, room._step])
	else:
		hl_fail += 1
		log_("HL %s FAIL step=%d %s" % [name, room._step, res])


## 링 가운데가 칸 가운데와 1px 안이면 통과
func hl_ring_on(cell) -> String:
	if cell == null:
		return "no visible potion cell"
	if not room._target_ring.visible:
		return "ring hidden"
	var c: Vector2 = room._target_ring.position + room._target_ring.size * 0.5
	var e: Vector2 = cell.get_global_rect().get_center()
	return "" if c.distance_to(e) < 1.0 else "ring %s != cell %s" % [c, e]


func hl_hidden() -> String:
	return "" if not room._target_ring.visible else "ring still visible"


## 선반 대상 → 창 닫기 (제거) → 다시 열기 (갱신) → 보자기로 옮긴 뒤 실제 전달구역 열림 (보자기 대상)
func hl_shelf_then_bag(prefix: String, with_toggle: bool) -> void:
	await walk_to(shelf_front(), 6.0)
	await open_window()
	await hl_wait_ring()
	hl_report(prefix + "_shelf", hl_ring_on(hl_potion_cell("shelf")))
	if with_toggle:
		await close_window()
		await frames(5)
		hl_report(prefix + "_ui_close", hl_hidden())
		await open_window()
		await hl_wait_ring()
		hl_report(prefix + "_ui_reopen", hl_ring_on(hl_potion_cell("shelf")))
	await take_from_shelf(func(it) -> bool: return it.data.item_id == "potion_hp" and not IM().carried_ids.has(it.instance_id))
	await frames(5)
	await close_window()
	await walk_to(zone_center(), 10.0)
	await open_window()
	await hl_wait_ring()
	var res := hl_ring_on(hl_potion_cell("bag"))
	if res == "" and not (room.inventory.mode == InventoryMode.Mode.ZONE and room.inventory.zone_is_open()):
		res = "delivery zone window not open (mode=%s open=%s)" % [room.inventory.mode, room.inventory.zone_is_open()]
	hl_report(prefix + "_bag_zone", res)


func _run() -> void:
	out = OS.get_environment("OUT")
	t0 = Time.get_ticks_msec()
	root.get_node("SaveService").delete_save()
	change_scene_to_file("res://scenes/main_menu.tscn")
	await frames(20)
	var menu = current_scene
	shot("menu")
	var b: Button = menu._tutorial_button
	log_("menu: click tutorial button '%s' at %s" % [b.text, center(b)])
	await click(center(b))
	for i in 300:
		await process_frame
		if current_scene != null and current_scene != menu and current_scene.has_method("room_panel_visible"):
			break
	room = current_scene
	if not room.has_method("room_panel_visible"):
		log_("FAIL: tutorial scene not loaded (scene=%s)" % current_scene)
		quit(1)
		return
	await frames(10)
	var stuck_count := 0
	if OS.get_environment("QUICK") != "":
		for s in 4:
			await act(s)
			await wait_step_change(s, 200)
		await act(4)
		await frames(10)
		log_("step now %d last_drop=%s" % [room._step, room.inventory.last_drop])
		shot("q")
		quit()
		return
	while is_instance_valid(room) and room._guide_running:
		var s := step()
		log_("STEP %d %s" % [s, step_text()])
		shot("s%02d" % s)
		await act(s)
		var ok := await wait_step_change(s, 4000 if s == 10 else 900)  # 10단계는 수면 30초 (게임 시간) 를 기다린다
		if not ok:
			log_("STUCK at step %d %s | %s" % [s, step_text(), room._state()])
			shot("stuck%02d" % s)
			stuck_count += 1
			if stuck_count >= 2:
				break
		else:
			stuck_count = 0
	if is_instance_valid(room):
		log_("guide_running=%s completed=%s" % [room._guide_running, room.completed])
		shot("end")
	for i in 300:
		if current_scene != null and current_scene.scene_file_path == "res://scenes/main_menu.tscn":
			break
		await process_frame
	await frames(5)
	shot("returned")
	var returned := current_scene != null and current_scene.scene_file_path == "res://scenes/main_menu.tscn"
	var done: bool = root.get_node("SaveService").tutorial_done_saved()
	var caption: String = current_scene._tutorial_button.text if returned else ""
	log_("final scene: %s  tutorial_done=%s  button=%s" % [current_scene.scene_file_path if current_scene else "?", done, caption])
	if hl:
		log_("HL SUMMARY failures=%d" % hl_fail)
	quit(0 if returned and done and "✔" in caption and stuck_count == 0 else 1)


func act(s: int) -> void:
	var inv = room.inventory
	match s:
		0:
			# 첫 아이템은 화면 준비 뒤에 생긴다 (비어 있으면 잠깐 기다린다)
			var guard0 := 0
			while room.tutorial_items.is_empty() and guard0 < 300:
				guard0 += 1
				await process_frame
			if not room.tutorial_items.is_empty():
				await walk_to(room.tutorial_items[0].world_position + Vector2(0, 10), 8.0)
		1:
			await key(KEY_SPACE)
		2:
			await walk_to(shelf_front(), 6.0)
		3:
			await key(KEY_E)
		4:
			var id: int = IM().carried_ids[0]
			await drag(center(inv._slot_of(id)), center(inv._shelf_row(free_row())))
		5:
			await key(KEY_E)
		6:
			# FIX-02-R01 P01: 남은 아이템은 선반이 아니라 보자기에 모두 넣는다
			for it in room.tutorial_items:
				if it.state == ItemInstance.State.INCOMING and not IM().carried_ids.has(it.instance_id):
					await pick(it)
		7:
			# FIX-02 P02: 다중 선택 묶음 이동은 필수. 보자기에서 두 개를 클릭으로 고른 뒤 선반 칸에 한꺼번에 끌어 놓는다
			await walk_to(shelf_front(), 6.0)
			await open_window()
			var inv7 = room.inventory
			var picks: Array = IM().carried_ids.slice(0, 2)
			for pid in picks:
				await click(center(inv7._slot_of(pid)))
			await drag(center(inv7._slot_of(picks[0])), center(inv7._shelf_row(free_row())))
		8:
			if hl:
				await hl_shelf_then_bag("urgent", true)
			else:
				await take_from_shelf(func(it) -> bool: return it.data.item_id == "potion_hp")
		9:
			await deliver_all()
			if hl:
				await frames(10)
				hl_report("urgent_done_removed", hl_hidden())
		10:
			await close_window()
			# 잠든 동안 아무것도 안 해도 넘어가야 한다
		11:
			await frames(30)
			if hl:
				await hl_shelf_then_bag("sell", false)
			var sl: Dictionary = room._ui.village.sell_list.duplicate()
			log_("sell list %s" % [sl])
			for cat in sl.keys():
				for n in int(sl[cat]):
					await take_from_shelf(func(it) -> bool: return VillageRules.sell_key(room._ui.village.config, it) == cat and not IM().carried_ids.has(it.instance_id))
			await deliver_all()
			if hl:
				await frames(10)
				hl_report("sell_done_removed", hl_hidden())
		12:
			await frames(10)
			if alternate:
				await click(center(room._guide_button))
			else:
				await key(KEY_ENTER)
		_:
			# 12단계 뒤의 마무리 말풍선들은 모두 같은 버튼 (시작 · 다음) 으로 넘긴다
			if s >= 13:
				await frames(10)
				if alternate:
					await click(center(room._guide_button))
				else:
					await key(KEY_ENTER)
			else:
				await frames(30)
