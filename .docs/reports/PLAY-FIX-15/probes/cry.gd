extends "lib.gd"
# 긴급 실패 뒤 하단 대화창 문구 · 표정 · 단계를 매 프레임 기록한다 (bottom_guide 기본값)
var room

func watch(sec: float, tag: String) -> Array:
	var seen: Array = []
	var f0 := Engine.get_physics_frames()
	while Engine.get_physics_frames() - f0 < int(60 * sec):
		await process_frame
		var e := [room._guide_label.text.replace("\u2060", ""), room._pose, room._step]
		if seen.is_empty() or seen[-1][1] != e:
			var t := snappedf((Engine.get_physics_frames() - f0) / 60.0, 0.01)
			seen.append([t, e])
			print("INFO %s t=%.2f pose=%s step=%d text=%s" % [tag, t, e[1], e[2], e[0]])
			await shot("%s_%02d" % [tag, seen.size()])
	return seen

func fail_quest() -> void:
	var dm = au("DungeonManager")
	var f := 0
	while not dm.quests.is_active() and f < 300:
		await frames(1); f += 1
	dm.quests.quest.remaining = 0.05

func judge(tag: String, seen: Array) -> void:
	var cry := seen.filter(func(s): return "으아" in s[1][0])
	var praise := seen.filter(func(s): return "괜찮다냥" in s[1][0])
	var ok: bool = cry.size() == 1 and praise.size() == 1 and cry[0][1][1] == "G06" and praise[0][1][1] == "G01" and cry[0][0] < 0.2
	var held: float = praise[0][0] - cry[0][0] if ok else -1.0
	var after := seen.filter(func(s): return ok and s[0] > praise[0][0] and "준비되면 다음" in s[1][0])
	var praise_held: float = after[0][0] - praise[0][0] if not after.is_empty() else -1.0
	check(tag, ok and absf(held - 2.4) < 0.15 and absf(praise_held - 2.4) < 0.15, "cry lines=%d held %.2f s, praise held %.2f s then retry guide" % [cry.size(), held, praise_held])

func run() -> void:
	au("MetaService").path = "user://m_pf15.cfg"
	au("SaveService").delete_save()
	room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	root.add_child(room); current_scene = room
	await wait(1.2)
	# 실제 긴급 요청 단계까지 옮긴 뒤 제한시간을 넘긴다
	room._store_new("potion_hp")
	for i in room._steps.size():
		if str(room._steps[i].get("goal", "")) == "긴급 요청 물품 꺼내기":
			room._step = i
			break
	room._show_step()
	await wait(1.0)
	var dm = au("DungeonManager")
	print("INFO quest active=", dm.quests.is_active(), " limit=", dm.quests.quest.remaining if dm.quests.is_active() else -1.0)
	for n in [1, 2]:
		var items0: int = au("ItemManager").items.size()
		var steps0: int = room._steps.size()
		await fail_quest()
		var seen: Array = await watch(6.0, "fail%d" % n)
		judge("0081-fail%d" % n, seen)
		check("steps-fail%d" % n, room._steps.size() == steps0 + 2, "steps %d -> %d, items %d -> %d, urgent active=%s" % [steps0, room._steps.size(), items0, au("ItemManager").items.size(), dm.quests.is_active()])
		await click_c(room._guide_button)
		await frames(5)
		var t: float = dm.quests.quest.remaining if dm.quests.is_active() else -1.0
		check("retry%d" % n, dm.quests.is_active() and t > 19.0, "retry after 다음: active=%s limit=%.1f pose=%s text=%s" % [dm.quests.is_active(), t, room._pose, room._guide_label.text.replace("\u2060", "")])
		var x0: float = room.player.position.x
		await key(KEY_A, false, false, 12)
		check("move%d" % n, room.player.position.x < x0 - 3.0, "player moves during the retry")
	# 울음 도중 [다음] 을 누르면 연출을 접고 바로 재도전 안내가 보인다
	await fail_quest()
	await wait(0.8)
	await click_c(room._guide_button)
	var seen: Array = await watch(5.0, "early")
	check("early-next", not seen.any(func(s): return "으아" in s[1][0] or "괜찮다냥" in s[1][0]), "advancing during the cry leaves no stale line over the retry guide")
