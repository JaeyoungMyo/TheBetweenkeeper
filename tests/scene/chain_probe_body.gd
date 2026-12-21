# 5-4-R1b 실제 scene 전환 체인 본문 (chain_probe.gd 가 적재). scene 전환을 끄지 않는다.
# 흐름: D10 클리어 → INTRO → 전반부 종료 → REQUEST (게임 씬 이어하기) → 배달구 → CONFIRMED · 정산 → POST → 후반부 종료 → 에필로그 (최초 1회) → 메인 메뉴
# 저장 · 메타는 격리 폴더만 쓴다.
extends RefCounted

const DIR := "user://scene_chain_probe/"
const ROOM := "res://scenes/storage/storage_room.tscn"
const ENDING := "res://scenes/ending/ending.tscn"
const GAME := "res://scenes/game/game.tscn"
const MENU := "res://scenes/main_menu.tscn"

var _fails := 0
var _checks := 0
var tree: SceneTree


func _check(cond: bool, msg: String) -> void:
	_checks += 1
	if cond:
		print("PROBE_OK %s" % msg)
	else:
		_fails += 1
		print("PROBE_FAIL %s" % msg)


func _frames(n: int) -> void:
	for i in n:
		await tree.process_frame



func _scene_is(path: String) -> bool:
	return tree.current_scene != null and tree.current_scene.scene_file_path == path


func _walk_to_pod(room) -> bool:
	var lr = room.last_request
	var target: Vector2 = lr.pod_rect().get_center()
	for i in 1500:
		if lr.is_completed():
			break
		var d: Vector2 = target - room.player.feet_position()
		Input.action_press("move_right", 1.0 if d.x > 6.0 else 0.0)
		Input.action_press("move_left", 1.0 if d.x < -6.0 else 0.0)
		Input.action_press("move_down", 1.0 if d.y > 6.0 else 0.0)
		Input.action_press("move_up", 1.0 if d.y < -6.0 else 0.0)
		await tree.process_frame
	for a in ["move_right", "move_left", "move_down", "move_up"]:
		Input.action_release(a)
	return lr.is_completed()


func run(t: SceneTree) -> void:
	tree = t
	await tree.process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	for f in ["save.dat", "settlement.cfg", "meta.cfg"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + f))
	SaveService.path = DIR + "save.dat"
	SaveService.settle_path = DIR + "settlement.cfg"
	MetaService.path = DIR + "meta.cfg"
	MetaService.points = 0
	MetaService.banked_runs = []
	MetaService.codex_endings = ["N00", "H01", "H02", "H03", "H04", "H05"]
	MetaService.ending_fragments = []
	MetaService.save_error = false
	MetaService.unreadable = false
	EconomyManager.true_phase = TrueEnding.NONE
	EconomyManager.true_plan = {}
	EconomyManager.run_id = 9601
	EconomyManager.run_sp = 30
	EconomyManager.true_eligible = TrueEnding.pin_at_run_start(MetaService.codex_endings, false)
	TrueEnding.ENTRY_ENABLED = true
	DebugPlay.active = false

	tree.change_scene_to_file(ROOM)
	await _frames(3)
	var room = tree.current_scene
	var dungeon = room.get_node("DungeonUi")
	dungeon.run_clear_auto_return = false
	# R3: 가방에 실제 아이템 1개를 넣어 REQUEST 재접속 때 비어 있지 않은 상태를 확인한다
	var bag_item := ItemInstance.new(4711, load("res://data/items/sword.tres"), 0)
	bag_item.state = ItemInstance.State.INCOMING
	ItemManager.items[4711] = bag_item
	ItemManager.carried_ids.clear()
	ItemManager.carried_ids.append(4711)
	# R3: 실제 최종 전투 자연 종료 (start_dungeon → start_battle → 마지막 전투 finish_battle → run_cleared)
	DungeonManager.start_dungeon(DungeonManager.LAST_DUNGEON)
	DungeonManager.start_battle()
	DungeonManager.flow.battle_index = DungeonManager.flow.battle_total
	DungeonManager.finish_battle()
	await _frames(3)
	_check(EconomyManager.true_phase == TrueEnding.INTRO, "final battle natural end enters INTRO")
	_check(_scene_is(ENDING), "INTRO scene is shown")
	_check(str(tree.current_scene._source) == "true_intro" and tree.current_scene._cuts.size() == 4, "INTRO scene plays part a (4 cuts)")
	_check(SaveService.peek_point() == TrueEnding.POINT_INTRO, "INTRO saved before playback")

	# 전반부 종료 (정상 종료 경로 = ending._leave)
	# R3: 전반부는 실제 ESC 입력으로 끝낸다 (입장 보호 시간 이후)
	await tree.create_timer(0.6).timeout
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	Input.parse_input_event(esc)
	await _frames(3)
	_check(TrueEnding.resume_kind(SaveService.peek_point()) == "request", "ESC ends INTRO and saves REQUEST (real input)")
	await _frames(1)
	_check(TrueEnding.resume_kind(SaveService.peek_point()) == "request", "intro finished -> REQUEST saved")
	_check(_scene_is(GAME), "game scene shown after INTRO")

	# 창고 복귀 (이어하기 경로)
	var game_room = tree.current_scene
	var ui = game_room.find_child("DungeonUi", true, false)
	_check(ui != null and EconomyManager.true_phase == TrueEnding.REQUEST, "returned to storage with REQUEST phase")
	_check(ui != null and ui.room.shelves.size() >= 1, "REQUEST reconnect keeps shelves (non-empty)")
	_check(ItemManager.carried_ids == [4711] and ItemManager.items.has(4711), "REQUEST reconnect keeps the bag item")
	await _frames(2)
	_check(await _walk_to_pod(ui.room), "real walk into the delivery pod")
	await tree.create_timer(LastRequestMode.FADE_IN_SEC + LastRequestMode.FADE_HOLD_SEC + 0.8).timeout
	await _frames(3)
	_check(MetaService.codex_endings.count("T00") == 1, "T00 granted exactly once")
	_check(MetaService.banked_runs.size() == 1, "exactly one settlement")
	_check(EconomyManager.true_phase == TrueEnding.POST and SaveService.peek_point() == TrueEnding.POINT_POST, "POST saved after settlement")
	_check(_scene_is(ENDING) and str(tree.current_scene._source) == "true_clear" and tree.current_scene._cuts.size() == 6, "postgame plays part b (6 cuts)")

	# 후반부 종료 → 완료 저장 → 메인 메뉴
	tree.current_scene._leave()
	await _frames(3)
	_check(EconomyManager.true_phase == TrueEnding.NONE and SaveService.peek_point() == TrueEnding.POINT_DONE, "postgame finished -> done saved")
	# 0.25.4~: 최초 진엔딩이면 완료 저장 뒤 에필로그 1컷이 먼저 뜨고, 새 입력으로 메뉴에 간다
	_check(_scene_is(ENDING) and tree.current_scene._epi_active, "epilogue shown once after postgame")
	await tree.create_timer(0.6).timeout
	var key := InputEventKey.new()
	key.keycode = KEY_SPACE
	key.physical_keycode = KEY_SPACE
	key.pressed = true
	Input.parse_input_event(key)
	await _frames(3)
	_check(MetaService.epilogue_seen, "epilogue marked seen (real input)")
	_check(_scene_is(MENU), "main menu after epilogue")
	print("PROBE_DONE tests=%d failed=%d" % [_checks, _fails])
	tree.quit(1 if _fails > 0 else 0)
