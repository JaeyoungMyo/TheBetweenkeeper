# PLAY-FIX-01-P07-01-R01 화면 캡처: 던전 1 2번째 전투의 긴급 요청 (회복약 1 · 무기 1 · 방어구 1) HUD 와 전달 후 상태
# 실행: XDG_DATA_HOME=<빈 폴더> OUT=<폴더> xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 -s res://tests/support/urgent_category_capture.gd
extends SceneTree

var out := OS.get_environment("OUT")
var room: Node
var d: Node


func _initialize() -> void:
	call_deferred("_run")


func _shot(name: String) -> void:
	await create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	print("CAPTURE ", name, " ", img.get_size(), " ok=", img.save_png(out.path_join(name + ".png")) == OK)


func _item(path: String, id: int) -> ItemInstance:
	return ItemInstance.new(id, load("res://data/items/%s.tres" % path) as ItemData, 1)


func _run() -> void:
	root.size = Vector2i(1280, 720)
	change_scene_to_file("res://scenes/main_menu.tscn")
	await scene_changed
	current_scene._new_game()
	# 시작 스토리를 지나 창고 씬 (DungeonUi 가 있는 씬) 이 될 때까지 기다린다
	var waited := 0
	while not (current_scene != null and current_scene.has_node("DungeonUi")) and waited < 3000:
		await process_frame
		waited += 1
	print("ROOM_READY ", current_scene.name if current_scene else "none", " frames=", waited)
	room = current_scene
	d = root.get_node("DungeonManager")
	d.no_failures = true
	d.start_dungeon(1)
	d.flow.battle_index = 1
	d.start_battle()
	d.quests.quest = null
	d.spawn_quest_now({"quantity": 3, "time_limit": 30.0, "sp": 2, "fixed_lines": [
		{"item_kind": "potion_hp", "required": 1}, {"item_kind": "cat:무기", "required": 1}, {"item_kind": "cat:방어구", "required": 1}]})
	await process_frame
	print("REQUEST_ACTIVE ", d.quests.is_active(), " lines=", d.quests.quest.lines)
	await _shot("R01-1-request-hud-1280")
	# 단검 (무기) 전달 · 투구 (방어구) 전달: 실제 판정 경로 (전달 영역 집계 → 요청 갱신)
	d.delivery.put(_item("iron_sword", 901))
	d.quests.on_delivery_changed()
	d.delivery.put(_item("iron_helmet", 902))
	var r: Dictionary = d.quests.on_delivery_changed()
	print("AFTER_WEAPON_ARMOR ", r, " lines=", d.quests.quest.lines if d.quests.quest else "none")
	await _shot("R01-2-after-dagger-helmet-1280")
	# 비대상 (빵) 은 요청을 채우지 않는다
	d.delivery.put(_item("traveler_bread", 903))
	r = d.quests.on_delivery_changed()
	print("AFTER_BREAD result=", r, " delivery_size=", d.delivery.size(), " lines=", d.quests.quest.lines)
	await _shot("R01-3-after-bread-1280")
	# 회복약 (소) 전달 → 모든 줄 충족 → 정상 완료 (보상 처리 경로)
	d.delivery.put(_item("potion_hp", 904))
	r = d.quests.on_delivery_changed()
	print("COMPLETE result=", r, " delivery_size=", d.delivery.size())
	await _shot("R01-4-complete-1280")
	quit(0)
