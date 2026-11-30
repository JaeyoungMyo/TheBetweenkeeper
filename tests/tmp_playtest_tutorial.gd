extends SceneTree

const SHOT := "/tmp/claude-0/-home-user-TheBetweenkeeper/08ad485e-6304-50fc-b708-5c039b94e22f/scratchpad/tutorial/"
var room
var last_step := -1
var fails: Array = []
var IM
var EM
var SS


func _initialize() -> void:
	run()


func log_line(s: String) -> void:
	print("[PLAY] ", s)


func key(k: int) -> void:
	var ev := InputEventKey.new()
	ev.keycode = k
	ev.physical_keycode = k
	ev.pressed = true
	Input.parse_input_event(ev)
	await process_frame
	await process_frame
	var up := InputEventKey.new()
	up.keycode = k
	up.physical_keycode = k
	up.pressed = false
	Input.parse_input_event(up)
	await process_frame
	await process_frame


func frames(n: int) -> void:
	for i in n:
		await process_frame


func tp(p: Vector2) -> void:
	room.player.position = p
	await frames(2)


func track() -> void:
	if room._step != last_step:
		last_step = room._step
		var t: String = room._steps[mini(room._step, room._steps.size() - 1)]["text"] if room._step < room._steps.size() else "(끝)"
		log_line("step idx %d: %s" % [room._step, t.substr(0, 60)])


## 조건이 참이 될 때까지 기다린다 (프레임 단위). 시간 초과 시 실패 기록
func wait_for(cond: Callable, label: String, max_frames := 1200) -> bool:
	for i in max_frames:
		track()
		if cond.call():
			track()
			return true
		await process_frame
	fails.append(label)
	log_line("TIMEOUT: %s (step idx %d)" % [label, room._step])
	return false


func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(SHOT + name + ".png")
	log_line("shot " + name)


func carrying(kind: String) -> bool:
	for id in IM.carried_ids:
		if IM.items.has(id) and IM.items[id].data.item_id == kind:
			return true
	return false


func run() -> void:
	IM = root.get_node("/root/ItemManager")
	EM = root.get_node("/root/EconomyManager")
	SS = root.get_node("/root/SaveService")
	SS.delete_save()
	room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	root.add_child(room)
	await frames(5)
	await shot("01_first_step")
	var items: Array = room.tutorial_items

	# 1. 집기 / 선반 / 넣기 (숫자 키)
	await tp(items[0].world_position + Vector2(0, 8))
	await wait_for(func() -> bool: return room._step >= 1, "step1 walk to item")
	await key(KEY_X)
	await wait_for(func() -> bool: return room._step >= 2, "step2 pick with X")
	await tp(room.shelves[0].position + Vector2(0, 60))
	await wait_for(func() -> bool: return room._step >= 3, "step3 walk to shelf")
	await key(KEY_E)
	await wait_for(func() -> bool: return room._step >= 4, "step4 open shelf with E")
	await key(KEY_1)
	await wait_for(func() -> bool: return room._step >= 5, "step5 store with 1")
	await key(KEY_E)
	await wait_for(func() -> bool: return room._step >= 6, "step6 close shelf with E")
	var slot_keys := [KEY_1, KEY_2, KEY_2, KEY_3]
	for i in range(1, 5):
		await tp(items[i].world_position + Vector2(0, 8))
		await key(KEY_X)
		await tp(room.shelves[0].position + Vector2(0, 60))
		await key(KEY_E)
		await key(slot_keys[i - 1])
		await key(KEY_E)
	await wait_for(func() -> bool: return room._step >= 7, "step7 all five stored")
	await shot("02_store_done")

	# 2. 바닥에 내려놓기
	await wait_for(func() -> bool: return room.get_node_or_null("/root") != null and room._floor_item != null, "step8 floor item spawned")
	await tp(Vector2(500, 430) + Vector2(0, 8))
	await key(KEY_X)
	await tp(Vector2(560, 500))
	await key(KEY_Z)
	await wait_for(func() -> bool: return room._step >= 8, "step8 drop on floor")

	# 3. 긴급 퀘스트: E 로 열고 X 로 회복약 꺼내기 -> 전달 선반에 Z
	await tp(room.shelves[0].position + Vector2(0, 60))
	await wait_for(func() -> bool: return room._step >= 9, "step9 quest start (potion)")
	await key(KEY_E)
	await key(KEY_X)
	log_line("carrying potion after E,X: %s" % carrying("potion_hp"))
	await wait_for(func() -> bool: return room._step >= 10 or carrying("potion_hp"), "step9 take potion out")
	await key(KEY_E)
	await tp(Vector2(900, 465))
	await key(KEY_Z)
	await wait_for(func() -> bool: return room._step >= 10, "step10 deliver potion")

	# 4. 증강 상점 (B)
	await shot("03_pre_shop")
	await wait_for(func() -> bool: return room._step >= 11 or room._step == 10, "step11 shop start")
	await key(KEY_B)
	await frames(3)
	log_line("shop open: %s, paused: %s, SP %d" % [room.get_node("GrowthUi")._open, paused_state(), EM.run_sp])
	await shot("04_shop_open")
	await key(KEY_R)
	log_line("after R reroll SP %d" % EM.run_sp)
	await key(KEY_ENTER)
	log_line("after Enter buy: bought %d, SP %d" % [EM.bought_count(), EM.run_sp])
	await key(KEY_B)
	await wait_for(func() -> bool: return room._step >= 11, "step11 close shop after buy")

	# 5. 수면: 수면 중 B 로 상점 열기
	await wait_for(func() -> bool: return room._step >= 12, "step12 sleep started and village")
	await key(KEY_B)
	log_line("shop during sleep open=%s" % room.get_node("GrowthUi")._open)
	await key(KEY_B)

	await wait_for(func() -> bool: return room._step >= 13 or room._ui._village_active, "step12 village opens")
	await shot("05_village")
	# 6. 판매: 검과 투구 꺼내기 (선반에서 X 로 아무거나 꺼내 확인)
	await wait_for(func() -> bool: return room._step >= 13, "step13 sale done", 4000)
	await shot("06_after_sale")

	# 7. 선반 / 가방 / 칸 증강
	for n in 3:
		await wait_for(func() -> bool: return room._step >= 14 + n or room._step == 13 + n, "step %d shop" % (13 + n))
		await key(KEY_B)
		await frames(3)
		log_line("shop open (step idx %d) offers: %s" % [room._step, str(EM.offers.map(func(a): return a["id"]))])
		await key(KEY_ENTER)
		await key(KEY_B)
		await wait_for(func() -> bool: return room._step >= 14 + n, "step idx %d done" % (13 + n))

	# 8. 안내 (info) 단계: 다음 / 시작
	for i in 7:
		await wait_for(func() -> bool: return room._guide_button.visible, "info button visible %d" % i, 300)
		if i == 6:
			await shot("07_last_step")
		await key(KEY_ENTER)
	await frames(5)
	log_line("completed=%s" % room.completed)
	if not room.completed:
		fails.append("tutorial not completed")
	log_line("FAILS: %s" % str(fails))
	quit(0)


func paused_state() -> bool:
	return paused_tree()


func paused_tree() -> bool:
	return root.get_tree().paused
