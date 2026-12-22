# TEST-RENEW-STEP04 주요 화면의 입력 · 상태 전환 · 진입과 복귀.
# "입력" 은 push_input 으로 보낸 실제 이벤트다. 함수를 직접 부르는 검증은 이름이나 주석에 표시한다.
extends TestBase

const DIR := "user://ui_step04/"
const MENU := "res://scenes/main_menu.tscn"

var tree: SceneTree
var _saved := {}
var _old_size := Vector2i.ZERO


func _snap() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	_saved = {"save": SaveService.path, "settle": SaveService.settle_path, "meta": MetaService.path,
		"points": MetaService.points, "endings": MetaService.codex_endings.duplicate(), "skills": MetaService.codex_skills.duplicate(),
		"levels": MetaService.levels.duplicate(true), "choice": EconomyManager.ending_choice.duplicate(true), "phase": EconomyManager.true_phase}
	SaveService.path = DIR + "save.dat"
	SaveService.settle_path = DIR + "settlement.cfg"
	MetaService.path = DIR + "meta.cfg"
	for f in ["save.dat", "save.dat.bak", "save.dat.old", "settlement.cfg", "meta.cfg"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + f))


func _restore() -> void:
	SaveService.path = _saved["save"]
	SaveService.settle_path = _saved["settle"]
	MetaService.path = _saved["meta"]
	MetaService.points = _saved["points"]
	MetaService.codex_endings = _saved["endings"]
	MetaService.codex_skills = _saved["skills"]
	MetaService.levels = _saved["levels"]
	EconomyManager.ending_choice = _saved["choice"]
	EconomyManager.true_phase = _saved["phase"]
	GameSession.continue_requested = false
	GameSession.after_tutorial_scene = ""
	tree.paused = false


func _frames(n := 2) -> void:
	for i in n:
		await tree.process_frame


func _key(code: Key) -> void:
	for pressed in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = pressed
		tree.root.push_input(ev)


## 헤드리스 창은 64×64 라서 그대로면 클릭이 화면 밖으로 버려진다. 클릭하는 테스트는 화면 크기를 맞추고 되돌린다
func _screen(on: bool) -> void:
	if on and _old_size == Vector2i.ZERO:
		_old_size = tree.root.size
		tree.root.size = Vector2i(1280, 720)
	elif not on and _old_size != Vector2i.ZERO:
		tree.root.size = _old_size
		_old_size = Vector2i.ZERO


## 일시정지 메뉴는 Input 상태를 조회하므로 push_input 이 아니라 액션으로 누른다
func _pause_key() -> void:
	Input.action_press("pause")
	await _frames(3)
	Input.action_release("pause")
	await _frames(3)


func _click(pos: Vector2) -> void:
	var move := InputEventMouseMotion.new()
	move.position = pos
	move.global_position = pos
	tree.root.push_input(move)
	for pressed in [true, false]:
		var btn := InputEventMouseButton.new()
		btn.position = pos
		btn.global_position = pos
		btn.button_index = MOUSE_BUTTON_LEFT
		btn.pressed = pressed
		tree.root.push_input(btn)


## 앞선 테스트가 남긴 화면은 클릭을 가로채고 화면 전환 판정을 흐리므로 먼저 치운다
func _menu() -> Node:
	await _drop_scene()
	EndingPlayback.return_to = {}  # 남아 있으면 메뉴가 열리자마자 도감을 띄운다
	var menu = load(MENU).instantiate()
	tree.root.add_child(menu)
	await _frames()
	return menu


func _children_of(node: Node, script_name: String) -> Array:
	return node.get_children().filter(func(c: Node) -> bool:
		return c.get_script() != null and String(c.get_script().resource_path).get_file() == script_name)


func _scene_path() -> String:
	return "" if tree.current_scene == null else tree.current_scene.scene_file_path


func _drop_scene() -> void:
	if tree.current_scene != null:
		tree.current_scene.queue_free()
	await _frames()
	tree.paused = false


func _save_bytes() -> PackedByteArray:
	return FileAccess.get_file_as_bytes(SaveService.path)


# --- 메인 메뉴: 하위 화면 진입 · 복귀 ---

func test_step04_menu_panels_open_once_block_background_and_return_focus() -> void:
	_snap()
	_screen(true)
	SaveService.save_point("dungeon_clear")  # 새 게임 클릭이 통하면 확인창이 생긴다
	var menu = await _menu()
	var rows: Array = menu._rows
	_click(rows[1].get_global_rect().get_center())
	await _frames()
	expect(_children_of(menu, "codex_panel.gd").is_empty(), "control: the menu starts with no panel open")
	var control := _children_of(menu, "new_game_confirm.gd")
	expect(control.size() == 1 and control[0].visible, "control: with no panel open the same click reaches new game")
	for c in control:
		c.free()
	menu._confirm = null
	for spec: Array in [[2, "skill_panel.gd"], [3, "codex_panel.gd"], [5, "settings_panel.gd"]]:
		var row: Button = rows[spec[0]]
		row.grab_focus()
		_key(KEY_ENTER)
		await _frames()
		var found := _children_of(menu, spec[1])
		expect(found.size() == 1 and found[0].visible, "%s opens from the keyboard" % spec[1])
		if found.size() != 1:
			continue
		var panel: Control = found[0]
		_click(rows[1].get_global_rect().get_center())  # 배경의 새 게임 자리
		await _frames()
		expect(_scene_path() == "" and _children_of(menu, "new_game_confirm.gd").is_empty(), "%s blocks the background menu" % spec[1])
		for c in _children_of(menu, "new_game_confirm.gd"):
			c.free()
			menu._confirm = null
		if not panel.visible:  # 바깥 클릭으로 닫히는 화면이면 다시 연다
			row.pressed.emit()
			await _frames()
		row.pressed.emit()  # 중복 진입 (직접 신호)
		await _frames()
		expect(_children_of(menu, spec[1]).size() == 1, "%s is never created twice" % spec[1])
		_key(KEY_ESCAPE)
		await _frames()
		expect(not panel.visible, "%s closes with Esc" % spec[1])
		expect(row.has_focus(), "focus returns to the opening row of %s" % spec[1])
	menu.free()
	_screen(false)
	_restore()


func test_step04_skill_caption_refreshes_after_skill_screen_closes() -> void:
	_snap()
	MetaService.points = 7
	var menu = await _menu()
	var row: Button = menu._rows[2]
	expect(row.text.contains("7"), "caption shows current points: %s" % row.text)
	row.pressed.emit()
	await _frames()
	MetaService.points = 3  # 화면 안에서 포인트를 쓴 상태
	_key(KEY_ESCAPE)
	await _frames()
	expect(row.text.contains("3") and not row.text.contains("7"), "caption refreshed: %s" % row.text)
	menu.free()
	_restore()


# --- 메인 메뉴: 저장 상태에 따른 흐름 ---

func test_step04_continue_enters_game_once_even_when_pressed_twice() -> void:
	_snap()
	SaveService.save_point("dungeon_clear")
	var menu = await _menu()
	expect(not menu._rows[0].disabled, "continue enabled")
	menu._rows[0].grab_focus()
	_key(KEY_ENTER)
	_key(KEY_ENTER)
	expect(GameSession.continue_requested, "continue flag set")
	await _frames(3)
	expect(_scene_path() == "res://scenes/game/game.tscn", "game scene opened: %s" % _scene_path())
	var games := tree.root.get_children().filter(func(c: Node) -> bool: return c.scene_file_path == "res://scenes/game/game.tscn")
	expect(games.size() == 1, "one game scene only (%d)" % games.size())
	menu.free()
	await _drop_scene()
	_restore()


func test_step04_new_game_without_run_starts_clean_on_the_judged_route() -> void:
	_snap()
	SaveService.village_visits = 5
	var menu = await _menu()
	expect(menu._rows[0].disabled, "nothing to continue")
	var route: Dictionary = preload("res://scripts/prologue/prologue_route.gd").judge(preload("res://scripts/prologue/prologue_route.gd").read_trace())
	menu._rows[1].grab_focus()
	_key(KEY_ENTER)
	expect(SaveService.village_visits == 0 and not GameSession.continue_requested, "run state reset")
	expect(_children_of(menu, "new_game_confirm.gd").is_empty(), "no confirmation without a run")
	await _frames(3)
	var expected := "res://scenes/game/game.tscn"
	if route["first"] and route["prologue"]:
		expected = preload("res://scripts/prologue/prologue_route.gd").HOST_SCENE
	elif route["first"] and route["tutorial"]:
		expected = preload("res://scripts/prologue/prologue_route.gd").TUTORIAL_SCENE
	expect(_scene_path() == expected, "scene %s, expected %s" % [_scene_path(), expected])
	menu.free()
	await _drop_scene()
	_restore()


func test_step04_pending_choice_blocks_new_game_and_leads_to_continue() -> void:
	_snap()
	EconomyManager.ending_choice = {"ev": {"candidates": ["H01", "H02"]}, "sel": ""}
	SaveService.save_point("ending_choice")
	var before := _save_bytes()
	var menu = await _menu()
	menu._rows[1].grab_focus()
	_key(KEY_ENTER)
	await _frames()
	var dialogs := _children_of(menu, "new_game_confirm.gd")
	expect(dialogs.size() == 1 and dialogs[0].visible, "pending choice dialog shown")
	var dlg = dialogs[0]
	expect(dlg._title.visible and dlg._title.text == "아직 끝나지 않은 모험" and dlg._ok.text == "결말 선택하기", "explains the pending choice: %s / %s" % [dlg._title.text, dlg._ok.text])
	await tree.create_timer(NewGameConfirm.ARM_SECONDS + 0.1).timeout
	_key(KEY_ESCAPE)
	await _frames()
	expect(not dlg.visible and menu._rows[1].has_focus(), "cancel returns to new game")
	expect(_save_bytes() == before, "save untouched after cancel")
	_key(KEY_ENTER)
	await tree.create_timer(NewGameConfirm.ARM_SECONDS + 0.1).timeout
	expect(_children_of(menu, "new_game_confirm.gd").size() == 1, "dialog reused")
	dlg._ok.grab_focus()
	_key(KEY_ENTER)
	expect(GameSession.continue_requested, "confirm continues the run instead of erasing it")
	expect(_save_bytes() == before, "save kept")
	await _frames(3)
	expect(_scene_path() == "res://scenes/game/game.tscn", "game opened: %s" % _scene_path())
	menu.free()
	await _drop_scene()
	_restore()


func test_step04_pending_true_ending_uses_its_own_dialog() -> void:
	_snap()
	EconomyManager.true_phase = TrueEnding.REQUEST
	SaveService.save_point("dungeon_clear")
	var before := _save_bytes()
	var menu = await _menu()
	menu._rows[1].grab_focus()
	_key(KEY_ENTER)
	await _frames()
	var dialogs := _children_of(menu, "new_game_confirm.gd")
	var t: Dictionary = EndingCodex.texts()["true_ending"]
	expect(dialogs.size() == 1 and dialogs[0]._title.text == str(t["pending_title"]), "true ending pending title")
	expect(_save_bytes() == before, "save untouched")
	menu.free()
	_restore()


func test_step04_unreadable_run_file_refuses_new_game_and_keeps_it() -> void:
	_snap()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SaveService.path + "/blocker"))
	var menu = await _menu()
	menu._rows[1].grab_focus()
	_key(KEY_ENTER)
	await _frames(3)
	expect(menu._notice_label != null and menu._notice_label.visible and menu._notice_label.text.contains("읽지 못해"), "reason shown")
	expect(_scene_path() == "" and _children_of(menu, "new_game_confirm.gd").is_empty(), "no new game, no confirmation")
	expect(DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(SaveService.path + "/blocker")), "original kept")
	menu.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveService.path + "/blocker"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveService.path))
	_restore()


func test_step04_broken_settlement_record_blocks_new_game_and_continue() -> void:
	_snap()
	SaveService.save_point("dungeon_clear")
	var f := FileAccess.open(SaveService.settle_path, FileAccess.WRITE)
	f.store_string("garbage")
	f.close()
	var before := _save_bytes()
	var menu = await _menu()
	expect(menu._notice_label != null and menu._notice_label.visible, "notice on entering the menu")
	for row: int in [0, 1]:
		menu._rows[row].grab_focus()
		_key(KEY_ENTER)
		await _frames(3)
		expect(_scene_path() == "", "row %d does not leave the menu" % row)
	expect(_children_of(menu, "new_game_confirm.gd").is_empty() and _save_bytes() == before, "run kept")
	menu.free()
	_restore()


# --- 도감의 스킬 아이콘 표시 ---

func test_step04_every_skill_has_its_own_icon_file() -> void:
	var missing: Array = []
	for s: Dictionary in MetaService.SKILLS:
		var id := str(s["id"])
		var known: bool = SkillPanel.ICON_FILES.has(id) or SkillPanel.ICON_NUMBERS.has(id)
		if not known or not ResourceLoader.exists(SkillPanel.icon_path(id), "Texture2D"):
			missing.append(id)
	expect(missing.is_empty(), "skills that would show a fallback icon: %s" % str(missing))


func test_step04_codex_skill_is_hidden_until_unlocked_then_shows_its_icon() -> void:
	_snap()
	MetaService.levels = {}
	MetaService.codex_skills = []
	var codex := CodexPanel.new()
	tree.root.add_child(codex)
	codex.show_panel()
	codex.open_at(2, 0)
	await _frames()
	var id := str(MetaService.SKILLS[0]["id"])
	expect(codex._d_q.visible and codex._d_icon.texture == null and not codex._d_drawn.visible, "locked skill shows only the question mark")
	MetaService.codex_skills = [id]
	codex.open_at(2, 0)
	await _frames()
	expect(not codex._d_q.visible and codex._d_icon.texture == load(SkillPanel.icon_path(id)), "unlocked skill shows its own icon")
	codex.free()
	_restore()


func test_step04_drawn_icon_keeps_the_last_assigned_kind_and_ignores_mouse() -> void:
	var icon := SkillIcon.new()
	tree.root.add_child(icon)
	icon.set_kind("speed", Color.RED)
	icon.set_kind("bag", Color.BLUE)  # 직접 호출
	expect(icon.kind == "bag" and icon.tint == Color.BLUE, "latest kind and color win")
	expect(icon.mouse_filter == Control.MOUSE_FILTER_IGNORE, "icon never takes clicks")
	icon.free()


# --- 엔딩 선택 화면 잔여 ---

func test_step04_choice_reopen_clears_selection_and_esc_is_swallowed() -> void:
	await _drop_scene()
	_screen(true)
	var choice := EndingChoice.new()
	tree.root.add_child(choice)
	var got: Array = []
	choice.confirmed.connect(func(id: String) -> void: got.append(id))
	var leaked := [false]
	var probe := _EscProbe.new()
	probe.hit = leaked
	tree.root.add_child(probe)
	tree.root.move_child(probe, choice.get_index())  # 선택 화면보다 입력을 늦게 받는다
	choice.open(["H01", "H02"])
	await tree.create_timer(EndingChoice.ARM_SEC + 0.1).timeout
	expect(choice._cards.keys().size() == 2 and choice._cards.has("H01") and choice._cards.has("H02"), "one card per candidate")
	_click(choice._cards["H01"].get_global_rect().get_center())
	await _frames()
	expect(choice.selected_id() == "H01", "mouse click selects")
	_click(choice._cards["H02"].get_global_rect().get_center())
	await _frames()
	expect(choice.selected_id() == "H02" and got.is_empty(), "selection can change before confirming")
	_key(KEY_ESCAPE)
	await _frames()
	expect(not leaked[0] and choice.visible and got.is_empty(), "Esc neither closes, confirms nor reaches screens behind")
	choice.open(["H01", "H02"])
	await _frames()
	expect(choice.selected_id() == "" and choice._confirm_btn.disabled, "reopening starts with nothing selected and unarmed")
	probe.free()
	choice.free()
	_screen(false)


class _EscProbe extends Node:
	var hit: Array

	func _unhandled_input(event: InputEvent) -> void:
		if event.is_action_pressed("ui_cancel"):
			hit[0] = true


# --- 던전 화면 ---

func _dungeon_room() -> Node:
	var room = load("res://scenes/storage/storage_room.tscn").instantiate()
	tree.root.add_child(room)
	await _frames(3)
	room.get_node("DungeonUi").scene_transitions_enabled = false
	room.get_node("DungeonUi").run_clear_auto_return = false
	return room


func test_step04_express_delivery_only_accepts_a_carried_wanted_item() -> void:
	_snap()
	DungeonManager.rng.seed = 1
	var room = await _dungeon_room()
	var ui = room.get_node("DungeonUi")
	ui.start_run()
	expect(DungeonManager.debug_spawn_quest() == "" and DungeonManager.quests.is_active(), "urgent request active")
	var wanted: ItemData
	var other: ItemData
	for file in DirAccess.get_files_at("res://data/items"):
		if not file.ends_with(".tres"):
			continue
		var data: ItemData = load("res://data/items/" + file)
		var probe := ItemInstance.new(9999, data, 0)
		if ui.wants_for_quest(probe):
			wanted = data
		else:
			other = data
	expect(wanted != null and other != null, "found a wanted and an unwanted item")
	if wanted != null and other != null:
		var no := ItemManager.create_item(other, 0)
		var yes := ItemManager.create_item(wanted, 0)
		expect(not ui._express_deliver(yes.instance_id), "not carried: refused")
		ItemManager.carried_ids.append(no.instance_id)
		expect(not ui._express_deliver(no.instance_id) and ItemManager.carried_ids.has(no.instance_id), "unwanted item stays in the bag")
		ItemManager.carried_ids.append(yes.instance_id)
		expect(ui._express_deliver(yes.instance_id), "wanted item accepted")
		expect(not ItemManager.carried_ids.has(yes.instance_id), "it left the bag")
		expect(not ui._express_deliver(yes.instance_id), "cannot be delivered twice")
	room.free()
	_restore()


func test_step04_pending_choice_screen_pauses_resumes_and_survives_save_failure() -> void:
	_snap()
	MetaService.codex_endings = ["N00"]
	var room = await _dungeon_room()
	var ui = room.get_node("DungeonUi")
	var ev := {"auto_grant": [], "candidates": ["H01", "H02"], "fragments_new": [], "primary": "H01", "reason": "", "t00_branch": false,
		"eligible": ["H01", "H02"]}
	EconomyManager.ending_choice = {"ev": ev, "sel": ""}
	await _pause_key()
	expect(tree.paused, "control: the pause action pauses the game")
	await _pause_key()
	expect(not tree.paused, "control: and resumes it")
	ui.resume_ending_choice()  # 게임 화면이 이어하기 때 부르는 진입점
	await _frames()
	var screens := _children_of(ui, "ending_choice.gd")
	expect(screens.size() == 1 and tree.paused, "choice screen open and game paused")
	var screen = screens[0]
	await tree.create_timer(EndingChoice.ARM_SEC + 0.1, true).timeout
	await _pause_key()
	await _pause_key()
	_key(KEY_ESCAPE)
	await _frames()
	expect(tree.paused and screen.visible, "pause action and Esc cannot unpause or close the choice")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SaveService.path + "/blocker"))
	screen._cards["H02"].pressed.emit()
	screen._confirm_btn.pressed.emit()
	await _frames()
	expect(screen._error.text != "" and not screen._confirm_btn.disabled, "save failure is shown and retry allowed")
	expect(str(EconomyManager.ending_choice.get("sel", "?")) == "", "nothing recorded as confirmed")
	expect(MetaService.codex_endings == ["N00"], "no ending granted")
	room.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveService.path + "/blocker"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveService.path))
	_restore()


func test_step04_true_ending_resume_requests_the_matching_part_without_paying() -> void:
	_snap()
	var room = await _dungeon_room()
	var ui = room.get_node("DungeonUi")
	var points := MetaService.points
	ui.resume_true_intro()
	expect(EndingPlayback.request.get("part") == "a" and EndingPlayback.request.get("source") == "true_intro", "intro resumes part a")
	tree.paused = true
	ui.resume_true_post()
	expect(EndingPlayback.request.get("part") == "b" and EndingPlayback.request.get("source") == "true_clear", "post resumes part b")
	expect(not tree.paused and MetaService.points == points, "unpaused and nothing paid")
	EndingPlayback.request = {}
	room.free()
	_restore()
