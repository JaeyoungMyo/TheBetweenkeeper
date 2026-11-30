extends SceneTree

# 튜토리얼 키보드 주행 (임시). 키 이벤트만 사용하고 위치 강제 이동은 하지 않는다.
const OUT := "/tmp/claude-0/-home-user-TheBetweenkeeper/08ad485e-6304-50fc-b708-5c039b94e22f/scratchpad/tut_full/"
const ARROWS := [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]

var room
var IM
var EM
var SS
var held := {}
var _last_idx := -2
var _taps := 0
var _fails: Array = []


func _initialize() -> void:
	run()


func log_line(s: String) -> void:
	print("[PLAY] ", s)


func track() -> void:
	if room._step != _last_idx:
		_last_idx = room._step
		if room._step < room._steps.size():
			log_line("GUIDE idx=%d info=%s :: %s" % [room._step, str(room._steps[room._step].get("info", false)), room._steps[room._step]["text"]])


func send(k: int, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = k
	ev.physical_keycode = k
	ev.pressed = pressed
	Input.parse_input_event(ev)


func tap(k: int) -> void:
	_taps += 1
	send(k, true)
	await process_frame
	await process_frame
	send(k, false)
	await process_frame
	await process_frame


func frames(n: int) -> void:
	for i in n:
		await process_frame


func release_all() -> void:
	for k in ARROWS:
		if held.get(k, false):
			send(k, false)
			held[k] = false


func walk_to(target: Vector2, max_frames := 1500) -> bool:
	var stuck := 0
	var last: Vector2 = room.player.position
	for i in max_frames:
		track()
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
			log_line("WALK STUCK pos=%s target=%s locked=%s" % [str(room.player.position), str(target), str(room.player.locked)])
			return false
	release_all()
	log_line("WALK TIMEOUT pos=%s target=%s" % [str(room.player.position), str(target)])
	return false


func wait_until(cond: Callable, label: String, max_frames := 2400) -> bool:
	for i in max_frames:
		track()
		if cond.call():
			return true
		await process_frame
	log_line("TIMEOUT %s (idx=%d) state=%s" % [label, room._step, _state()])
	_fails.append(label)
	return false


func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(OUT + name + ".png")
	log_line("shot " + name)


func _state() -> String:
	return "pos=%s panel=%s carried=%d sp=%d bought=%d village=%s shop=%s" % [
		str(room.player.position), str(room.shelf_panel.visible), IM.carried_ids.size(),
		EM.run_sp, EM.bought_count(), str(room._ui._village_active),
		str(room.get_node("GrowthUi")._open)]


func close_shelf() -> void:
	if room.shelf_panel.visible:
		await tap(KEY_E)


func store_carried() -> bool:
	var before: int = IM.carried_ids.size()
	for k in [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6]:
		await tap(k)
		if IM.carried_ids.size() < before:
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
		log_line("select_stored: no stored %s" % kind)
		return false
	var slot_of: Dictionary = room.shelf_panel.get("_slot_of")
	var target_slot: int = int(slot_of.get(id, -1))
	if target_slot < 0:
		log_line("select_stored: no slot for %s" % kind)
		return false
	for i in 12:
		var cur: int = room.shelf_panel.selected_slot()
		if cur == target_slot:
			break
		await tap(KEY_DOWN if target_slot > cur else KEY_UP)
	for i in 30:
		if room.shelf_panel.selected_id() == id:
			return true
		await tap(KEY_RIGHT)
	log_line("select_stored: could not select %s" % kind)
	return false


func open_shelf_near() -> void:
	if not room.shelf_panel.visible:
		await tap(KEY_E)


func run() -> void:
	IM = root.get_node("/root/ItemManager")
	EM = root.get_node("/root/EconomyManager")
	SS = root.get_node("/root/SaveService")
	SS.delete_save()
	room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	root.add_child(room)
	await frames(10)
	track()
	await shot("01_start")
	var items: Array = room.tutorial_items
	var shelf_front: Vector2 = room.shelves[0].position + Vector2(0, 60)

	# 1. 집기 -> 선반 -> 넣기 -> 닫기
	await walk_to(items[0].world_position + Vector2(0, 8))
	await wait_until(func() -> bool: return room._step >= 1, "s0 near item")
	await tap(KEY_X)
	await wait_until(func() -> bool: return room._step >= 2, "s1 pick X")
	await walk_to(shelf_front)
	await wait_until(func() -> bool: return room._step >= 3, "s2 at shelf")
	await tap(KEY_E)
	await wait_until(func() -> bool: return room._step >= 4, "s3 open E")
	await tap(KEY_1)
	await wait_until(func() -> bool: return room._step >= 5, "s4 store 1")
	await tap(KEY_E)
	await wait_until(func() -> bool: return room._step >= 6, "s5 close E")
	# 나머지 4개: 집기 -> 선반 앞 -> E -> 칸 -> E
	for i in range(1, 5):
		await close_shelf()
		await walk_to(items[i].world_position + Vector2(0, 8))
		await tap(KEY_X)
		await walk_to(shelf_front)
		await tap(KEY_E)
		var ok := await store_carried()
		log_line("store item %d ok=%s" % [i, str(ok)])
		await tap(KEY_E)
	await wait_until(func() -> bool: return room._step >= 7, "s6 all stored")
	await shot("02_all_stored")

	# 1-d. 여러 개 꺼내기 (Space 표시 -> X)
	await open_shelf_near()
	await wait_until(func() -> bool: return room.shelf_panel.visible, "s7 shelf open")
	await select_stored("scroll")
	await tap(KEY_SPACE)
	await select_stored("sword")
	await tap(KEY_SPACE)
	await tap(KEY_X)
	await wait_until(func() -> bool: return room._step >= 8, "s7 take-out 2")
	await close_shelf()
	await open_shelf_near()
	# 손에 든 것을 1, 2 키로 다시 넣기
	while not IM.carried_ids.is_empty():
		var ok2 := await store_carried()
		if not ok2:
			log_line("re-store failed, carried=%d" % IM.carried_ids.size())
			break
	await close_shelf()
	await wait_until(func() -> bool: return room._step >= 9, "s8 restore")

	# 2. 바닥 드랍
	await wait_until(func() -> bool: return room._floor_item != null, "s9 floor spawned")
	var floor_item = room._floor_item
	await walk_to(floor_item.world_position + Vector2(0, 8))
	await tap(KEY_X)
	await walk_to(Vector2(560, 500))
	await tap(KEY_Z)
	await wait_until(func() -> bool: return room._step >= 10, "s9 drop Z")

	# 3. 긴급 퀘스트: 회복약 꺼내서 전달
	await walk_to(shelf_front)
	await open_shelf_near()
	await select_stored("potion_hp")
	await tap(KEY_X)
	await wait_until(func() -> bool: return room._step >= 11, "s10 take potion")
	await close_shelf()
	await walk_to(Vector2(900, 465))
	await tap(KEY_Z)
	await wait_until(func() -> bool: return room._step >= 12, "s11 deliver potion")

	# 4. 증강 상점
	await tap(KEY_B)
	await frames(3)
	await shot("03_shop_open")
	log_line("shop: open=%s sp=%d" % [str(room.get_node("GrowthUi")._open), EM.run_sp])
	await tap(KEY_RIGHT)
	await tap(KEY_ENTER)
	log_line("after buy: bought=%d sp=%d open=%s" % [EM.bought_count(), EM.run_sp, str(room.get_node("GrowthUi")._open)])
	if room.get_node("GrowthUi")._open:
		await tap(KEY_B)
	await wait_until(func() -> bool: return room._step >= 13, "s12 shop buy")

	# 5. 수면 중 B 상점 확인
	await frames(30)
	await tap(KEY_B)
	await frames(3)
	log_line("during sleep B -> shop open=%s" % str(room.get_node("GrowthUi")._open))
	if room.get_node("GrowthUi")._open:
		await tap(KEY_B)
	await wait_until(func() -> bool: return room._step >= 14, "s13 sleep -> village")

	# 6. 마을 판매
	await frames(20)
	await shot("04_village_open")
	await close_shelf()
	await open_shelf_near()
	await select_stored("sword")
	await tap(KEY_X)
	await close_shelf()
	await walk_to(Vector2(900, 465))
	await tap(KEY_Z)
	await wait_until(func() -> bool: return room._step >= 15, "s14 village sell")
	# 방금 넣은 물건 다시 집기
	await wait_until(func() -> bool: return room._zone_item != null, "s15 zone item")
	await walk_to(room._zone_item.world_position + Vector2(0, 8))
	await tap(KEY_X)
	await wait_until(func() -> bool: return room._step >= 16, "s15 zone pick")

	# 7. ESC 메뉴
	await tap(KEY_ESCAPE)
	await frames(5)
	log_line("menu open?")
	await tap(KEY_ESCAPE)
	await wait_until(func() -> bool: return room._step >= 17, "s16 menu")

	# 8. 정보 페이지: Enter (다음 버튼)
	while room._step < room._steps.size():
		var idx: int = room._step
		var info: bool = room._steps[idx].get("info", false)
		if info:
			if idx == room._steps.size() - 1:
				await shot("05_final_step")
			await tap(KEY_ENTER)
			var ok3 := await wait_until(func() -> bool: return room._step > idx, "info %d next" % idx, 300)
			if not ok3:
				break
		else:
			log_line("non-info step reached in info phase idx=%d" % idx)
			break
	log_line("RESULT completed=%s step=%d/%d fails=%s taps=%d" % [str(room.completed), room._step, room._steps.size(), str(_fails), _taps])
	release_all()
	quit(0)
