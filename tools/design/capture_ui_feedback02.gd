# UI-FEEDBACK-02 STEP03 증빙 캡처: 실제 던전 화면에서 이벤트를 게임의 신호 경로로 발생시키고 PNG 로 저장한다.
# 사용: xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --resolution 1920x1080 -s res://tools/design/capture_ui_feedback02.gd -- --out=<폴더>
# 각 캡처 시점의 상단 알림 줄 · 배너 · 용사 영역 문구 상태를 <폴더>/state.txt 에 함께 남긴다 (화면 판독 근거).
extends SceneTree

var _out := "user://ui_feedback02"
var _scene: Node = null
var _log := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(_out)
	var packed: PackedScene = load("res://scenes/game/game.tscn")
	_scene = packed.instantiate()
	root.add_child(_scene)
	_run()


func _dm() -> Node:
	return root.get_node("DungeonManager")  # 자동 로드는 이름으로 찾는다 (-s 스크립트 컴파일 시점 문제 회피)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _shot(id: String, note: String) -> void:
	RenderingServer.render_loop_enabled = true  # 캡처 직전에만 그린다 (대기 중에는 그리지 않아 CPU 를 아낀다)
	await _frames(4)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(_out.path_join("%s.png" % id))
	RenderingServer.render_loop_enabled = false
	var ui = _scene.find_child("DungeonUi", true, false)
	var room = ui.room
	var stage = ui._stage
	_log += "%s | %s | size=%dx%d | 알림줄='%s' 배너=%s 용사영역='%s'(보임=%s) | 긴급패널 보임=%s 판매 중=%s\n" % [
		id, note, img.get_width(), img.get_height(), room.message.text,
		str(ui._banner != null and is_instance_valid(ui._banner)),
		stage._say.text if stage._say != null else "", str(stage._say != null and stage._say.visible),
		str(ui._quest_box.visible), str(ui._village_active)]
	if stage._say != null and stage._say.visible:
		_log += "  문구 색=#%s 크기=%d 영역 안 사각형=%s (용사 영역 %s)\n" % [stage._say.get_theme_color("font_color").to_html(false), stage._say.get_theme_font_size("font_size"), str(Rect2(stage._say.position, stage._say.size)), str(stage.size)]


## GIF 용 연속 프레임 (2프레임 = 1/30초 간격). mid_at 번째 장은 연출 중간 증빙 PNG 로도 남긴다
func _sequence(prefix: String, count: int, step: int, mid_id: String, mid_at: int) -> void:
	RenderingServer.render_loop_enabled = true
	DirAccess.make_dir_recursive_absolute(_out.path_join("frames_" + prefix))
	for i in count:
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		if i == mid_at:
			img.save_png(_out.path_join(mid_id + ".png"))
			_log += "%s | 연출 중간 (시작 후 약 %.2f초) | 긴급패널 투명도=%.2f\n" % [mid_id, i * step / 60.0, _ui()._quest_box.modulate.a]
		img.resize(960, 540, Image.INTERPOLATE_LANCZOS)
		img.save_png(_out.path_join("frames_%s/%03d.png" % [prefix, i]))
		await _frames(step - 1)
	RenderingServer.render_loop_enabled = false


func _wait_until(cond: Callable, limit: int) -> bool:
	for i in limit:
		if cond.call():
			return true
		await process_frame
	return false


const IN_BATTLE := 1  # DungeonFlow.State.IN_BATTLE (이 스크립트는 자동 로드에 기대는 class_name 을 컴파일 시점에 참조하지 않는다)


func _ui() -> Node:
	return _scene.find_child("DungeonUi", true, false)


func _say_visible() -> bool:
	var stage = _ui()._stage
	return stage._say != null and stage._say.visible


## 지금 전투를 끝내고 곧바로 디버그 메뉴의 '직접 진입' 으로 다음 전투를 시작한다 (실제 전투 시작 함수)
func _enter(stage: String) -> void:
	var dm := _dm()
	# 진행 중 긴급 요청은 전투 연출을 멈추므로, 끝난 뒤에 진입한다 (실제 플레이와 같은 순서)
	await _wait_until(func() -> bool: return not dm.quests.is_active(), 3000)
	dm.quests.clear_pending()
	dm.held_requests = 0
	if dm.flow.state == IN_BATTLE:
		dm.finish_battle()
	_log += "진입 %s: '%s' (던전 %d, 전투 %d/%d)\n" % [stage, _ui().debug_enter(stage), dm.flow.dungeon_no, dm.flow.battle_index, dm.flow.battle_total]


func _run() -> void:
	var items: Node = root.get_node("ItemManager")
	await _frames(30)
	RenderingServer.render_loop_enabled = false
	var ui = _ui()
	var room = ui.room
	await _wait_until(func() -> bool: return _dm().flow.state == IN_BATTLE, 1200)
	await _frames(200)
	# 사전 배치: 바닥 물건 일부를 선반에 (낙하 확인용), 한 개를 전달 영역에 (흩어짐 확인용)
	var floor_items: Array = items.items.values().filter(func(it) -> bool: return it.state == 0)
	for i in mini(4, floor_items.size() - 1):
		var shelf = room.shelves[i % room.shelves.size()]
		items.floor_into(floor_items[i], shelf.state, i)
		if room.views.has(floor_items[i].instance_id):
			room.views[floor_items[i].instance_id].queue_free()
			room.views.erase(floor_items[i].instance_id)
	_dm().delivery.put(floor_items[floor_items.size() - 1])
	room.refresh()
	# 긴급 요청: 디버그 메뉴 '긴급 요청 발생' 과 같은 경로 (요청 시작 시 전달 영역 물건이 흩어진다)
	var zone_before: int = _dm().delivery.items.size()
	_log += "긴급 요청 발생: '%s'\n" % _dm().debug_spawn_quest()
	_log += "전달 영역 물건: 요청 시작 전 %d개 → 시작 후 %d개 (흩어짐)\n" % [zone_before, _dm().delivery.items.size()]
	await _sequence("urgent", 36, 2, "SS-01_urgent_intro_mid", 3)
	await _frames(40)
	await _shot("SS-01b_urgent_after", "긴급 요청 등장 연출 종료 후")
	await _shot("SS-08_after_scatter", "판매(전달) 영역 물건이 흩어진 뒤")
	room.player.global_position = room.zone_click_rect.get_center()
	await _frames(20)
	room.open_inventory()  # 전달 영역 위에서 열면 보자기 + 전달구 창
	await _frames(20)
	await _shot("SS-09_bag_zone_urgent", "보자기 + 전달구 창 + 긴급 요청 패널")
	room.close_inventory()
	# 요청 시간 초과 → 실제 실패 → 실제 쓰러짐 (주입 없음)
	_log += "쓰러짐 전 선반 보관 %d개\n" % items.items.values().filter(func(it) -> bool: return it.state == 2).size()
	await _wait_until(_say_visible, 3000)
	await _frames(18)
	await _shot("SS-05_hero_down_message", "용사 쓰러짐 메시지 (요청 시간 초과)")
	await _shot("SS-07_drop_after_down", "쓰러짐 직후 선반 아이템 낙하 · 실패 처리")
	await _frames(120)
	await _shot("SS-07b_after_fail", "실패 처리 종료 후")
	_log += "쓰러짐 후 선반 보관 %d개, 실패 횟수 %d, 요청 진행 중=%s\n" % [items.items.values().filter(func(it) -> bool: return it.state == 2).size(), _dm().failures.count, str(_dm().quests.is_active())]
	# 중간 보스 · 보스: 6전투 이상 던전에서 실제 전투 시작 함수로 진입 (신호는 게임이 보낸다)
	ui._start_dungeon(8)
	await _frames(30)
	_log += "던전 %d 중간 보스 전투 번호 %s / 총 %d\n" % [_dm().flow.dungeon_no, str(_dm().flow.midboss_battles), _dm().flow.battle_total]
	if not _dm().flow.midboss_battles.is_empty():
		if _dm().flow.state == IN_BATTLE:
			_dm().finish_battle()
		_dm().flow.battle_index = _dm().flow.midboss_battles[0] - 1
		await _enter("battle")
		await _wait_until(_say_visible, 1500)
		await _frames(45)
		await _shot("SS-04_midboss_intro", "중간 보스 등장 메시지")
		await _frames(100)
		await _shot("SS-04b_midboss_later", "중간 보스 메시지 시작 후 약 2초 뒤")
	await _enter("boss")
	await _wait_until(_say_visible, 1500)
	await _frames(45)
	await _shot("SS-03_boss_intro", "보스 등장 메시지")
	await _frames(100)
	await _shot("SS-03b_boss_later", "보스 메시지 시작 후 약 2초 뒤")
	# 마을 판매 -> 다음 던전 시작
	ui._open_village()
	await _sequence("sale", 36, 2, "SS-02_sale_panel_mid", 3)
	await _frames(40)
	await _shot("SS-02b_sale_after", "마을 판매 패널 연출 종료 후")
	ui._finish_village()
	await _wait_until(_say_visible, 1500)
	await _frames(25)
	await _shot("SS-06_dungeon_start", "던전 시작 메시지 (하단 용사 영역 중앙)")
	await _frames(100)
	await _shot("SS-06b_dungeon_start_later", "던전 시작 메시지 종료 후")
	var f := FileAccess.open(_out.path_join("state.txt"), FileAccess.WRITE)
	f.store_string(_log)
	f.close()
	quit(0)
