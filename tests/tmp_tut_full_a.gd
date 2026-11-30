extends SceneTree

# 튜토리얼 완주 플레이 봇 (임시). 키 입력만 사용: 방향키 이동, 나머지는 tap (누름 2프레임 · 뗌 2프레임).
# 가이드 텍스트 (room._steps[i].text) 를 보고 단계별 행동을 고른다. 위치 강제 이동 없음.
const OUT := "/tmp/claude-0/-home-user-TheBetweenkeeper/08ad485e-6304-50fc-b708-5c039b94e22f/scratchpad/tut_run2/"
const ARROWS := [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]
const ZONE_POS := Vector2(900, 465)
const DROP_POS := Vector2(560, 500)
const MAX_ACTIONS_PER_STEP := 40

var room
var IM
var EM
var SS
var held := {}
var total_actions := 0
var step_actions := 0
var handle_calls := 0
var log_f: FileAccess
var logged_idx := -1
var shot_taken := {}
var blocked := false


func _initialize() -> void:
	run()


func log_line(s: String) -> void:
	var line := "[PLAY] " + s
	print(line)
	if log_f != null:
		log_f.store_line(line)
		log_f.flush()


func send(k: int, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = k
	ev.physical_keycode = k
	ev.pressed = pressed
	Input.parse_input_event(ev)


func frames(n: int) -> void:
	for i in n:
		await process_frame


func release_all() -> void:
	for k in ARROWS:
		if held.get(k, false):
			send(k, false)
			held[k] = false


func tap(k: int) -> void:
	release_all()
	send(k, true)
	await frames(2)
	send(k, false)
	await frames(2)
	total_actions += 1
	step_actions += 1


func walk_to(target: Vector2, max_frames := 1500) -> bool:
	var stuck := 0
	var last: Vector2 = room.player.position
	total_actions += 1
	step_actions += 1
	for i in max_frames:
		if room._step != logged_idx or room.completed:
			release_all()
			return false
		var d: Vector2 = target - room.player.position
		var want := {}
		if absf(d.x) > 3.0:
			want[KEY_RIGHT if d.x > 0.0 else KEY_LEFT] = true
		if absf(d.y) > 3.0:
			want[KEY_DOWN if d.y > 0.0 else KEY_UP] = true
		if want.is_empty():
			release_all()
			return true
		for k in ARROWS:
			var need: bool = want.has(k)
			if held.get(k, false) != need:
				send(k, need)
				held[k] = need
		await process_frame
		if room.player.position.distance_to(last) < 0.2:
			stuck += 1
		else:
			stuck = 0
		last = room.player.position
		if stuck > 45:
			release_all()
			log_line("  walk stuck at %s target %s" % [str(room.player.position), str(target)])
			return false
	release_all()
	log_line("  walk timeout at %s target %s" % [str(room.player.position), str(target)])
	return false


func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(OUT + name + ".png")
	log_line("  screenshot " + OUT + name + ".png")


func shelf_open() -> bool:
	return room.shelf_panel.visible


func shelf_front() -> Vector2:
	return room.shelves[0].position + Vector2(0, 60)


func near_shelf() -> bool:
	return StorageService.near_rect(room.player.position, room.shelves[0].bounds())


func open_shelf() -> void:
	if not shelf_open():
		if not near_shelf():
			await walk_to(shelf_front())
		if not shelf_open():
			await tap(KEY_E)


func close_shelf() -> void:
	if shelf_open():
		await tap(KEY_E)


func carrying_count() -> int:
	return IM.carried_ids.size()


func nearest_incoming() -> ItemInstance:
	var best: ItemInstance = null
	var best_d := INF
	for it in room.tutorial_items:
		if it.state == ItemInstance.State.INCOMING:
			var d: float = room.player.position.distance_to(it.world_position)
			if d < best_d:
				best_d = d
				best = it
	return best


func near_any_incoming() -> bool:
	var it := nearest_incoming()
	return it != null and room.player.position.distance_to(it.world_position) <= StorageService.PICKUP_RANGE


## 손에 든 것을 1~6 키로 넣는다 (칸이 찰 때까지 다음 번호)
func store_carried() -> bool:
	var before := carrying_count()
	for k in [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6]:
		await tap(k)
		if carrying_count() < before:
			return true
	return false


func stored_id_of_kind(kind: String) -> int:
	for id in IM.items:
		var it = IM.items[id]
		if it.state == ItemInstance.State.STORED and it.data.item_id == kind:
			return id
	return -1


## 선반 패널에서 kind 아이템을 ↑↓ (칸) 과 ←→ (아이템) 으로 고른다
func select_stored(kind: String) -> bool:
	var id := stored_id_of_kind(kind)
	if id < 0:
		log_line("  no stored %s" % kind)
		return false
	var slot_of: Dictionary = room.shelf_panel.get("_slot_of")
	var target_slot: int = int(slot_of.get(id, -1))
	for i in 12:
		var cur: int = room.shelf_panel.selected_slot()
		if cur == target_slot:
			break
		await tap(KEY_DOWN if target_slot > cur else KEY_UP)
	for i in 30:
		if room.shelf_panel.selected_id() == id:
			return true
		await tap(KEY_RIGHT)
	return false


## 현재 선반 패널의 선택 아이템 ID 가 kind 인지 (표시 확인용)
func selected_kind() -> String:
	var id: int = room.shelf_panel.selected_id()
	if id < 0 or not IM.items.has(id):
		return ""
	return IM.items[id].data.item_id


func shop_open() -> bool:
	var g = room.get_node("GrowthUi")
	return g.get("_open") == true


func village_active() -> bool:
	return room._ui != null and room._ui._village_active


## 단계 하나의 행동 (한 번 호출에 한 묶음). 통과하지 않으면 호출자가 다시 부른다
func handle(idx: int) -> void:
	match idx:
		0:
			var it := nearest_incoming()
			if it != null:
				await walk_to(it.world_position + Vector2(0, 8))
		1:
			if near_any_incoming():
				await tap(KEY_X)
			else:
				var it2 := nearest_incoming()
				if it2 != null:
					await walk_to(it2.world_position + Vector2(0, 8))
		2:
			if not near_shelf():
				await walk_to(shelf_front())
		3:
			await open_shelf()
		4:
			if carrying_count() > 0:
				await store_carried()
			else:
				await open_shelf()
		5:
			await close_shelf()
		6:
			if shelf_open():
				await close_shelf()
			if carrying_count() > 0:
				await walk_to(shelf_front())
				await open_shelf()
				await store_carried()
				await close_shelf()
			else:
				var it3 := nearest_incoming()
				if it3 != null:
					await walk_to(it3.world_position + Vector2(0, 8))
					if near_any_incoming():
						await tap(KEY_X)
		7:
			await open_shelf()
			# 첫 칸 아이템을 표시 (Space), 오른쪽 아이템으로 이동 후 표시, 그다음 X
			var first_id: int = room.shelf_panel.selected_id()
			if first_id >= 0:
				await tap(KEY_SPACE)
				await tap(KEY_RIGHT)
				if room.shelf_panel.selected_id() != first_id:
					await tap(KEY_SPACE)
				else:
					await tap(KEY_DOWN)
					await tap(KEY_SPACE)
			await tap(KEY_X)
		8:
			await open_shelf()
			if carrying_count() > 0:
				await store_carried()
			else:
				await close_shelf()
		9:
			await close_shelf()
			var fi = room._floor_item
			if fi != null and IM.carried_ids.has(fi.instance_id):
				await walk_to(DROP_POS)
				await tap(KEY_Z)
			elif fi != null:
				await walk_to(fi.world_position + Vector2(0, 8))
				await tap(KEY_X)
		10:
			await open_shelf()
			await select_stored("potion_hp")
			await tap(KEY_X)
		11:
			await close_shelf()
			await walk_to(ZONE_POS)
			await tap(KEY_Z)
		12:
			if not shop_open():
				await tap(KEY_B)
				await frames(3)
				if idx == 12 and not shot_taken.get("shop", false):
					shot_taken["shop"] = true
					await shot("03_shop_open")
			await tap(KEY_RIGHT)
			await tap(KEY_ENTER)
			await frames(5)
			if shop_open():
				await tap(KEY_B)
		13:
			await tap(KEY_B)
			await frames(3)
			log_line("  shop during sleep open=%s" % str(shop_open()))
			if shop_open():
				await tap(KEY_B)
			await frames(30)
		14:
			if not shot_taken.get("village", false) and village_active():
				shot_taken["village"] = true
				await shot("04_village_open")
			await close_shelf()
			await open_shelf()
			await select_stored("sword")
			await tap(KEY_X)
			await close_shelf()
			await walk_to(ZONE_POS)
			await tap(KEY_Z)
		15:
			var zi = room._zone_item
			if zi != null:
				await walk_to(zi.world_position + Vector2(0, 8))
				await tap(KEY_X)
		16:
			await tap(KEY_ESCAPE)
			await frames(15)
			await tap(KEY_ESCAPE)
			await frames(15)
		_:
			await frames(10)


func run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	log_f = FileAccess.open(OUT + "run_a.log", FileAccess.WRITE)
	IM = root.get_node("/root/ItemManager")
	EM = root.get_node("/root/EconomyManager")
	SS = root.get_node("/root/SaveService")
	SS.delete_save()
	room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	root.add_child(room)
	await frames(10)
	await shot("01_start")

	var steps_n: int = room._steps.size()
	var info_phase_started := false
	var guard := 0
	while room != null and is_instance_valid(room) and room._step < steps_n and not blocked:
		guard += 1
		if guard > 2000:
			log_line("GUARD exit")
			break
		var idx: int = room._step
		if idx != logged_idx:
			logged_idx = idx
			step_actions = 0
			handle_calls = 0
			var step: Dictionary = room._steps[idx]
			var plain: String = str(step.get("text", "")).replace("[b]", "").replace("[/b]", "")
			log_line("STEP %d info=%s :: %s" % [idx, str(step.get("info", false)), plain])
			if step.get("info", false) and not info_phase_started:
				info_phase_started = true
				log_line("  (info pages begin)")
			if idx == steps_n - 1 and not shot_taken.get("final", false):
				shot_taken["final"] = true
				await shot("05_final_step")
		var cur: Dictionary = room._steps[idx]
		if cur.get("info", false):
			await tap(KEY_ENTER)
			for i in 60:
				if room._step != idx:
					break
				await process_frame
			if room._step == idx:
				log_line("  info %d: Enter did not advance" % idx)
				blocked = true
			else:
				log_line("  info %d passed (Enter) actions=%d" % [idx, step_actions])
			continue
		handle_calls += 1
		await handle(idx)
		await frames(15)
		if room._step != idx:
			log_line("  PASS step %d calls=%d actions=%d" % [idx, handle_calls, step_actions])
			continue
		if step_actions >= MAX_ACTIONS_PER_STEP:
			log_line("  BLOCKED step %d after %d actions. state carried=%d shelf=%s shop=%s village=%s" % [idx, step_actions, carrying_count(), str(shelf_open()), str(shop_open()), str(village_active())])
			blocked = true
		else:
			log_line("  retry step %d (actions so far %d)" % [idx, step_actions])

	release_all()
	if not blocked and room != null and is_instance_valid(room):
		log_line("loop ended with step %d/%d" % [room._step, steps_n])
	# 마지막 "시작" 뒤 메뉴 복귀 확인 (auto_return 은 기본 true)
	var wait_t := 0.0
	while wait_t < 4.0:
		await create_timer(0.25, true, false, true).timeout
		wait_t += 0.25
	var cs = current_scene
	var scene_path: String = cs.scene_file_path if cs != null else "(none)"
	log_line("RESULT blocked=%s total_actions=%d current_scene=%s" % [str(blocked), total_actions, scene_path])
	if log_f != null:
		log_f.close()
	quit(0)
