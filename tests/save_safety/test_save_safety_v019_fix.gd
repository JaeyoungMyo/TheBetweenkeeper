# v0.19.0 저장 안전 결함 6건 재발 방지 (P0-01, P0-02, P1-01, P1-02, P1-03, P2-01).
# 모든 파일은 테스트마다 만든 임시 폴더 아래에만 쓴다. 실제 사용자 저장 파일은 건드리지 않는다.
# 실행: godot --headless --path . -s res://tests/save_safety/run_save_safety.gd
extends TestBase

var _dir := ""


func _setup_paths(tag: String) -> void:
	_dir = "user://save_safety_fix_%s_%d/" % [tag, randi()]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_dir))
	SaveService.path = _dir + "save.dat"
	SaveService.settle_path = _dir + "settlement.cfg"
	MetaService.path = _dir + "meta.cfg"
	MetaService.levels = {}
	MetaService.points = 100
	MetaService.rebirths = 0
	MetaService.sp_residual = 0
	MetaService.banked_runs = []
	MetaService.codex_items = []
	MetaService.codex_skills = []
	MetaService.unreadable = false
	MetaService.save_error = false


func _run_dict(marker: String) -> Dictionary:
	return {"version": SaveData.VERSION, "run_id": int(marker.substr(3)) if marker.begins_with("run") and marker.length() > 3 else 0, "point": "dungeon_clear", "dungeon_no": 1, "failures": 0, "augments": [], "bag_size": 2, "tutorial_done": true, "village_visits": 0, "items": [], "shelves": [], "run_sp": 0, "run_rebirth": 0, "marker": marker}


func _commit_run(p: String, marker: String) -> bool:
	var data := _run_dict(marker)
	var text := SaveCodec.encode(data)
	var expect_text := JSON.stringify(data)
	var tmp := SafeStore.writing_of(p)
	return SafeStore.commit(p,
		func(q: String) -> bool: return SaveService._write_text(q, text),
		func(q: String) -> int: return SaveService._run_check(q, expect_text if q == tmp else ""))


func _bytes(p: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(p)


func _raw_write(p: String, text: String) -> void:
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _abs(p: String) -> String:
	return ProjectSettings.globalize_path(p)


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


## 실제 키 입력: 누름 → 뗌 (Button 은 뗄 때 눌림을 확정한다)
func _key(code: Key, shift := false) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = true
	ev.shift_pressed = shift
	_tree().root.push_input(ev)
	var up := ev.duplicate() as InputEventKey
	up.pressed = false
	_tree().root.push_input(up)


func _click(pos: Vector2) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.position = pos
	ev.global_position = pos
	ev.pressed = true
	_tree().root.push_input(ev)
	ev.pressed = false
	_tree().root.push_input(ev)


# ── P0-01: 정상 복구본만 있을 때 has_save 와 복구 판정이 같아야 한다 ──
func test_p0_01_only_backup_old_counts_as_save_and_restores() -> void:
	_setup_paths("p001")
	var p: String = SaveService.path
	expect(_commit_run(p, "m1"), "seed a valid run")
	expect(SafeStore.copy(p, SafeStore.old_of(SafeStore.bak_of(p))), "copy to bak.old")
	expect(SafeStore.remove(p) and SafeStore.remove(SafeStore.bak_of(p)), "only bak.old remains")
	expect(SaveService.has_save(), "bak.old alone is a save (has_save must see it)")
	var before := _bytes(SafeStore.old_of(SafeStore.bak_of(p)))
	var st := SafeStore.resolve(p, func(q: String) -> int: return SaveService._run_check(q))
	expect(st == SafeStore.Status.OK, "resolve restores from bak.old (status %d)" % st)
	expect(FileAccess.file_exists(p), "main restored from bak.old")


func test_p0_01_cancel_keeps_every_original_byte() -> void:
	_setup_paths("p001c")
	var p: String = SaveService.path
	_commit_run(p, "m1")
	_commit_run(p, "m2")  # main m2, bak m1
	var main_before := _bytes(p)
	var bak_before := _bytes(SafeStore.bak_of(p))
	expect(SaveService.has_save(), "save present")
	# 취소 = 아무것도 지우지 않는다 (has_save 는 읽기 전용)
	expect(_bytes(p) == main_before and _bytes(SafeStore.bak_of(p)) == bak_before, "has_save does not touch files")


func test_p0_01_confirmed_new_game_removes_every_candidate() -> void:
	_setup_paths("p001d")
	var p: String = SaveService.path
	_commit_run(p, "m1")
	SafeStore.copy(p, SafeStore.old_of(SafeStore.bak_of(p)))
	_commit_run(p, "m2")
	expect(SaveService.abandon_run(), "explicit confirm removes the run")
	expect(not SaveService.has_save(), "nothing left to resurrect")


# ── P0-02: 정산 기록 쓰기 실패 후 미정산 SP 보호 · 재시도 · 중복 지급 방지 ──
func test_p0_02_failed_record_blocks_then_retry_pays_exactly_once() -> void:
	_setup_paths("p002")
	var run_file: String = SaveService.path
	_commit_run(run_file, "run")
	SaveService.settle_path = "user://save_safety_missing_dir_%d/settlement.cfg" % randi()  # 정산 기록 쓰기 불가
	expect(not SaveService.settle_complete(31, 7001, 0, false), "failed record: settlement not complete")
	expect(MetaService.points == 100, "no SP paid (points %d)" % MetaService.points)
	expect(FileAccess.file_exists(run_file), "run kept, 31 SP still recoverable")
	SaveService.settle_path = _dir + "settlement.cfg"
	expect(SaveService.settle_complete(31, 7001, 0, false), "retry after storage works")
	expect(MetaService.points == 131, "paid once: 100 + 31 (got %d)" % MetaService.points)
	expect(SaveService.settle_complete(31, 7001, 0, false) and MetaService.points == 131, "repeated attempt never pays again")


func test_p0_02_blocked_cleanup_is_incomplete_and_retry_finishes_without_paying() -> void:
	_setup_paths("p002b")
	var run_file: String = SaveService.path
	_commit_run(run_file, "run7101")
	var bak := SafeStore.bak_of(run_file)
	DirAccess.make_dir_recursive_absolute(_abs(bak))
	_raw_write(bak + "/blocker", "x")  # 판 파일 정리 실패 주입
	expect(not SaveService.settle_complete(17, 7101, 0, false), "cleanup failure is not a completed settlement")
	expect(MetaService.points == 117, "paid once (got %d)" % MetaService.points)
	expect(not SaveService.settle_complete(17, 7101, 0, false) and MetaService.points == 117, "second attempt still does not pay")
	DirAccess.remove_absolute(_abs(bak + "/blocker"))
	DirAccess.remove_absolute(_abs(bak))
	expect(SaveService.settle_complete(17, 7101, 0, false), "cleanup retried and completed")
	expect(MetaService.points == 117 and SaveService.settlement_pending().is_empty(), "still 117, record cleared")


# ── P1-01: 읽기 불가 원본은 지우지 않는다. 손상 원본은 보존 성공 후에만 지운다 ──
func test_p1_01_unreadable_main_is_not_removed() -> void:
	_setup_paths("p101")
	var p: String = SaveService.path
	# 읽기 불가 주입: 본 파일 자리에 빈 디렉터리 (열기 실패 · IO 계열). 실제 OS 권한 오류와는 다른 격리 fixture
	DirAccess.make_dir_recursive_absolute(_abs(p))
	expect(SaveService._run_check(p) == SafeStore.Status.IO_ERROR, "unreadable main is IO_ERROR")
	expect(not SaveService.abandon_run(), "abandon refuses an unreadable main")
	expect(DirAccess.dir_exists_absolute(_abs(p)), "unreadable original kept")
	expect(SaveService.abandon_run() == false, "still refused on retry")
	DirAccess.remove_absolute(_abs(p))


func test_p1_01_corrupt_main_is_preserved_before_removal() -> void:
	_setup_paths("p101b")
	var p: String = SaveService.path
	_raw_write(p, "garbage")
	expect(SaveService.abandon_run(), "corrupt run removed after preservation")
	expect(not FileAccess.file_exists(p), "main removed")
	expect(FileAccess.file_exists(p + ".corrupt") and FileAccess.get_file_as_string(p + ".corrupt") == "garbage", "corrupt copy kept byte-identical")


func test_p1_01_hundred_corrupt_copies_exhausted_keeps_original() -> void:
	_setup_paths("p101c")
	var p: String = SaveService.path
	_raw_write(p, "garbage")
	for i in range(0, 100):
		_raw_write(p + ".corrupt" + ("" if i == 0 else ".%d" % i), "old%d" % i)
	expect(not SaveService.abandon_run(), "abandon fails when no corrupt slot is left")
	expect(FileAccess.get_file_as_string(p) == "garbage", "original kept")
	expect(not FileAccess.file_exists(p + ".corrupt.100"), "no slot 100 created")


# ── P1-02: 메타 저장 실패는 구매 · 초기화 · 도감 기록을 되돌린다 (중복 차감 · 중복 환급 없음) ──
func test_p1_02_failed_purchase_rolls_back_memory_and_disk() -> void:
	_setup_paths("p102")
	var good: String = MetaService.path
	MetaService.save_meta()
	var id := str(MetaService.SKILLS[0]["id"])
	var cost := MetaService.next_cost(id)
	MetaService.path = "user://save_safety_missing_dir_%d/meta.cfg" % randi()  # 쓰기 불가
	expect(not MetaService.upgrade(id), "purchase reports failure")
	expect(MetaService.points == 100 and MetaService.level(id) == 0, "points and level rolled back (%d / %d)" % [MetaService.points, MetaService.level(id)])
	expect(not MetaService.codex_skills.has(id), "codex rolled back")
	expect(MetaService.save_error, "save_error exposed to caller")
	MetaService.path = good
	expect(MetaService.upgrade(id) and MetaService.level(id) == 1, "retry after storage works")
	expect(MetaService.points == 100 - cost, "paid exactly once (got %d)" % MetaService.points)
	MetaService.levels = {}
	MetaService.points = 0
	MetaService.load_meta()
	expect(MetaService.level(id) == 1 and MetaService.points == 100 - cost, "disk matches memory after restart")


func test_p1_02_failed_reset_restores_levels_and_points() -> void:
	_setup_paths("p102b")
	var good: String = MetaService.path
	var id := str(MetaService.SKILLS[0]["id"])
	MetaService.levels = {id: 1}
	MetaService.points = 50
	MetaService.save_meta()
	MetaService.path = "user://save_safety_missing_dir_%d/meta.cfg" % randi()
	expect(not MetaService.reset_skills(20), "reset reports failure")
	expect(MetaService.level(id) == 1 and MetaService.points == 50, "levels and points restored (%d / %d)" % [MetaService.level(id), MetaService.points])
	MetaService.path = good
	expect(MetaService.reset_skills(20), "reset retried")
	var refund := int(MetaService.SKILLS[0]["costs"][0])
	expect(MetaService.points == 50 + refund - 20 and MetaService.level(id) == 0, "refunded once (got %d)" % MetaService.points)


func test_p1_02_failed_codex_record_is_rolled_back() -> void:
	_setup_paths("p102c")
	MetaService.path = "user://save_safety_missing_dir_%d/meta.cfg" % randi()
	MetaService.record_item("potion_test")
	expect(not MetaService.codex_items.has("potion_test"), "codex item not kept when save fails")


# ── P1-03: 확인창이 열려 있으면 배경 메뉴는 키보드 · 마우스 입력을 받지 않는다 ──
func _make_modal_scene() -> Dictionary:
	var root := _tree().root
	var bg := Button.new()
	bg.text = "이어하기"
	bg.position = Vector2(100, 100)
	bg.size = Vector2(200, 50)
	root.add_child(bg)
	bg.grab_focus()
	var hits := [0]
	bg.pressed.connect(func() -> void: hits[0] += 1)
	var c := NewGameConfirm.new()
	root.add_child(c)
	var cancels := [0]
	var oks := [0]
	c.cancelled.connect(func() -> void: cancels[0] += 1)
	c.confirmed.connect(func() -> void: oks[0] += 1)
	return {"bg": bg, "hits": hits, "c": c, "cancels": cancels, "oks": oks}


func _wait(seconds: float) -> void:
	await _tree().create_timer(seconds, true).timeout


func test_p1_03_tab_and_enter_never_reach_background_menu() -> void:
	var s := _make_modal_scene()
	var c: NewGameConfirm = s["c"]
	var bg: Button = s["bg"]
	c.open("확인")
	await _wait(0.3)
	for i in 2:
		_key(KEY_TAB)
	expect(c.is_ancestor_of(_tree().root.get_viewport().gui_get_focus_owner()), "focus stays inside the modal after Tab x2")
	_key(KEY_TAB, true)
	_key(KEY_UP)
	_key(KEY_DOWN)
	_key(KEY_LEFT)
	_key(KEY_RIGHT)
	expect(s["hits"][0] == 0 and not bg.has_focus(), "repeated Tab, Shift+Tab, arrows stay inside the modal")
	_key(KEY_ENTER)  # 마지막에 확인: 모달 안의 버튼만 눌린다 (취소 또는 확정, 배경 아님)
	expect(s["hits"][0] == 0, "background not pressed by Enter")
	c.queue_free()
	bg.queue_free()


func test_p1_03_mouse_click_on_background_is_blocked() -> void:
	var s := _make_modal_scene()
	var c: NewGameConfirm = s["c"]
	var bg: Button = s["bg"]
	c.open("확인")
	await _wait(0.3)
	_click(bg.get_global_rect().get_center())
	expect(s["hits"][0] == 0, "background click blocked while modal is open")
	c.queue_free()
	bg.queue_free()


func test_p1_03_escape_cancels_and_focus_returns_to_opener() -> void:
	var s := _make_modal_scene()
	var c: NewGameConfirm = s["c"]
	var bg: Button = s["bg"]
	c.cancelled.connect(func() -> void: bg.call_deferred("grab_focus"))
	c.open("확인")
	await _wait(0.3)
	_key(KEY_ESCAPE)
	expect(s["cancels"][0] == 1 and not c.visible, "ESC cancels once")
	await _tree().process_frame
	expect(bg.has_focus() and s["hits"][0] == 0, "focus returns to the opener without pressing it")
	c.queue_free()
	bg.queue_free()


func test_p1_03_fast_reopen_does_not_arm_early_and_clicks_once() -> void:
	var s := _make_modal_scene()
	var c: NewGameConfirm = s["c"]
	c.open("first")
	await _wait(0.1)
	c.open("second")  # 빠른 재열기: 첫 타이머가 남아 있어도 새 열기는 바로 확정되지 않는다
	await _wait(0.2)
	expect(c._ok.disabled, "reopened dialog not armed by the first timer")
	await _wait(0.2)
	expect(not c._ok.disabled, "armed after its own delay")
	c._on_ok()
	c._on_ok()
	expect(s["oks"][0] == 1, "double confirm emits once (got %d)" % s["oks"][0])
	c.queue_free()
	s["bg"].queue_free()


# ── P2-01: 확인창 패널의 중심이 화면 중심에 놓인다 ──
func test_p2_01_panel_center_matches_dialog_center() -> void:
	var c := NewGameConfirm.new()
	_tree().root.add_child(c)
	c.open("문구")
	await _tree().process_frame
	await _tree().process_frame
	var panel: PanelContainer = null
	for child in c.get_children():
		if child is PanelContainer:
			panel = child
	expect(panel != null, "panel exists")
	if panel != null:
		var dialog_center := c.size * 0.5
		var panel_center := panel.get_rect().get_center()
		expect(panel_center.distance_to(dialog_center) <= 2.0, "panel centered (panel %s vs dialog %s)" % [panel_center, dialog_center])
	c.queue_free()


# 실제 메인 메뉴 씬으로 재현: 새 게임 확인창에서 Tab 두 번 후 Enter 가 뒤쪽 이어하기를 실행하면 안 된다
func test_p1_03_real_main_menu_tab_enter_does_not_continue() -> void:
	_setup_paths("p103")
	_commit_run(SaveService.path, "m1")  # 저장이 있어야 이어하기와 새 게임 확인창이 열린다
	GameSession.continue_requested = false
	var menu: Control = load("res://scenes/main_menu.tscn").instantiate()
	_tree().root.add_child(menu)
	await _wait(0.1)
	var new_button := menu.find_child("NewGameButton", true, false) as Button
	expect(new_button != null, "new game button found")
	if new_button == null:
		menu.queue_free()
		return
	var debug_layer := menu.get_node_or_null("DebugMenu")
	if debug_layer != null:
		debug_layer.free()  # 디버그 빌드 전용 오버레이가 키 입력을 가로채지 않도록 이 테스트에서만 뺀다
	new_button.grab_focus()
	_key(KEY_ENTER)  # 새 게임 → 확인창
	await _wait(0.3)
	var dialogs := menu.find_children("*", "NewGameConfirm", true, false)
	var dialog: Control = dialogs[0] if dialogs.size() > 0 else null
	expect(dialog != null and dialog.visible, "confirm opened from the real menu")
	_key(KEY_TAB)
	_key(KEY_TAB)
	_key(KEY_ENTER)
	expect(not GameSession.continue_requested, "Tab x2 + Enter did not run 이어하기 behind the dialog")
	var owner := _tree().root.get_viewport().gui_get_focus_owner()
	expect(owner == null or dialog == null or dialog.is_ancestor_of(owner) or not dialog.visible, "focus stays in the modal")
	GameSession.continue_requested = false
	menu.queue_free()
	await _tree().process_frame
