extends "lib.gd"
func run() -> void:
	au("MetaService").path = "user://m_b3.cfg"
	au("SaveService").delete_save()
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	root.add_child(room); current_scene = room
	await wait(1.2)
	room._spawn_potion_quest()
	await wait(1.0)
	room._on_quest_result({"result": "failed"})
	var seen: Array = []
	var f0 := Engine.get_physics_frames()
	while Engine.get_physics_frames() - f0 < 60 * 7:
		await process_frame
		var t: String = room._guide_label.text.replace("\u2060", "")
		var e := [t, room._pose]
		if seen.is_empty() or seen[-1][1] != e:
			seen.append([snappedf((Engine.get_physics_frames() - f0) / 60.0, 0.01), e])
			if "으아" in t:
				await shot("0081_cry_line")
	for s in seen:
		print("INFO guide ", s)
	check("0081-cry", seen.any(func(s): return "으아" in s[1][0]), "cry line appears in the bottom dialogue of the default layout")
