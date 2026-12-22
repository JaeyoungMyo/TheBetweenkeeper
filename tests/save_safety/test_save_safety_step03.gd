# TEST-RENEW-STEP03 저장 · 정산 안전성 보강. 실패는 파일 자리를 비어 있지 않은 폴더로 막아 주입한다.
# 실행: godot --headless --path . -s res://tests/save_safety/run_save_safety.gd
extends TestBase

var _dir := ""


func _setup(tag: String) -> void:
	_dir = "user://save_step03_%s_%d/" % [tag, randi()]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_dir))
	SaveService.path = _dir + "save.dat"
	SaveService.settle_path = _dir + "settlement.cfg"
	MetaService.path = _dir + "meta.cfg"
	MetaService.levels = {}
	MetaService.points = 100
	MetaService.rebirths = 0
	MetaService.sp_residual = 0
	MetaService.banked_runs = []
	MetaService.unreadable = false
	MetaService.save_error = false


func _data(run_id: int, marker: String) -> Dictionary:
	return {"version": SaveData.VERSION, "run_id": run_id, "point": "dungeon_clear", "dungeon_no": 1, "failures": 0, "augments": {}, "bag_size": 2, "tutorial_done": true, "village_visits": 0, "items": [], "shelves": [], "run_sp": 0, "run_rebirth": 0, "marker": marker}


func _commit(marker: String, run_id := 7001) -> bool:
	return SaveService._write_run(_data(run_id, marker))


func _marker(p: String) -> String:
	var f := FileAccess.open_encrypted_with_pass(p, FileAccess.READ, SaveCodec.KEY)
	if f == null:
		return "<unreadable>"
	var d := SaveCodec.decode(f.get_as_text())
	f.close()
	return str(d.get("marker", "<none>"))


func _raw(p: String, text: String) -> void:
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string(text)
	f.close()


## 비어 있지 않은 폴더는 지우거나 파일로 덮을 수 없다
func _block(p: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(p))
	_raw(p + "/blocker", "x")


func _fill_slots(base: String) -> void:
	for i in SafeStore.WORK_SLOTS:
		_raw(base if i == 0 else "%s.%d" % [base, i], "occupied")


func _journal(values: Dictionary) -> void:
	var cfg := ConfigFile.new()
	for k in values:
		cfg.set_value("settle", k, values[k])
	cfg.save(SaveService.settle_path)


func _rec(over := {}) -> Dictionary:
	var v := {"run_id": 7001, "sp": 3, "rebirth": 0, "rebirth_flag": false, "jv": 2, "endings": "", "fragments": "", "cands": ""}
	v.merge(over, true)
	return v


# --- SafeStore: 교체 · 복사 · 백업 회전 실패 ---

func test_step03_replace_keeps_target_when_old_slot_cannot_be_cleared() -> void:
	_setup("replace")
	var dst := _dir + "a.dat"
	_raw(dst, "keep")
	_raw(_dir + "new.dat", "new")
	_block(SafeStore.old_of(dst))
	expect(not SafeStore.replace(_dir + "new.dat", dst), "replace fails")
	expect(FileAccess.get_file_as_string(dst) == "keep", "target unchanged")
	expect(FileAccess.get_file_as_string(_dir + "new.dat") == "new", "source not consumed")


func test_step03_copy_fails_without_free_work_slot() -> void:
	_setup("slots")
	var src := _dir + "src.dat"
	var dst := _dir + "dst.dat"
	_raw(src, "source")
	_raw(dst, "keep")
	_fill_slots(SafeStore.copying_of(dst))
	expect(not SafeStore.copy(src, dst), "copy fails")
	expect(FileAccess.get_file_as_string(dst) == "keep", "target unchanged")
	expect(FileAccess.get_file_as_string(SafeStore.copying_of(dst)) == "occupied", "existing work file not touched")


func test_step03_commit_keeps_main_when_backup_cannot_be_rotated() -> void:
	_setup("bak")
	expect(_commit("m1"), "first save")
	_block(SafeStore.bak_of(SaveService.path))
	expect(not _commit("m2"), "save reports failure")
	expect(_marker(SaveService.path) == "m1", "main keeps the last good save")
	expect(not FileAccess.file_exists(SafeStore.writing_of(SaveService.path)), "own work file cleaned up")


func test_step03_commit_keeps_main_when_old_slot_is_blocked() -> void:
	_setup("old")
	expect(_commit("m1"), "first save")
	_block(SafeStore.old_of(SaveService.path))
	expect(not _commit("m2"), "save reports failure")
	expect(_marker(SaveService.path) == "m1", "main unchanged")


func test_step03_failed_recovery_copy_keeps_backup_and_blocks() -> void:
	_setup("recover")
	expect(_commit("m1") and _commit("m2"), "two saves")
	_raw(SaveService.path, "garbage")
	var bak := SafeStore.bak_of(SaveService.path)
	var before := FileAccess.get_file_as_bytes(bak)
	_fill_slots(SafeStore.copying_of(SaveService.path))
	expect(SaveService.load_save().is_empty(), "nothing loaded")
	expect(SaveService.last_status == SafeStore.Status.CORRUPT, "reported as corrupt, not missing")
	expect(FileAccess.get_file_as_bytes(bak) == before, "backup candidate kept byte for byte")


func test_step03_abandon_reports_failure_when_corrupt_main_cannot_be_preserved() -> void:
	_setup("abandon")
	_raw(SaveService.path, "evidence")
	_fill_slots(SafeStore.copying_of(SaveService.path + SafeStore.SUFFIX_CORRUPT))
	expect(not SaveService.abandon_run(), "abandon fails")
	expect(FileAccess.get_file_as_string(SaveService.path) == "evidence", "original not deleted")


# --- 메타 데이터를 읽을 수 없을 때 ---

func test_step03_unreadable_meta_never_pays_and_keeps_run_and_journal() -> void:
	_setup("meta")
	expect(_commit("m1"), "run saved")
	_block(MetaService.path)
	MetaService.load_meta()
	expect(MetaService.unreadable, "meta flagged unreadable")
	expect(not MetaService.save_meta() and MetaService.save_error, "meta write refused")
	expect(not SaveService.settle_run(9, 7001, 0, false), "settlement fails")
	expect(MetaService.points == 100 and MetaService.banked_runs.is_empty(), "nothing paid")
	expect(_marker(SaveService.path) == "m1", "run file kept")
	expect(SaveService.settlement_state()["state"] == "pending", "journal kept for retry")
	expect(FileAccess.file_exists(MetaService.path + "/blocker"), "unreadable meta untouched")
	MetaService.unreadable = false


# --- 정산 저널 ---

func test_step03_journal_with_bad_fields_blocks_without_paying() -> void:
	_setup("journal")
	for bad: Dictionary in [{"jv": "2"}, {"jv": 0}, {"endings": 5}, {"endings": "XYZ"}, {"fragments": "G1"}, {"sp": -1}, {"run_id": 0}]:
		_journal(_rec(bad))
		var before := FileAccess.get_file_as_bytes(SaveService.settle_path)
		expect(SaveService.settlement_state()["state"] == "broken", "broken: %s" % str(bad))
		expect(not SaveService.recover_settlement(), "entry blocked: %s" % str(bad))
		expect(not SaveService.settle_run(5, 7002, 0, false), "no new settlement: %s" % str(bad))
		expect(FileAccess.get_file_as_bytes(SaveService.settle_path) == before, "journal kept: %s" % str(bad))
	expect(MetaService.points == 100, "nothing paid")


func test_step03_newer_journal_version_is_not_interpreted() -> void:
	_setup("newer")
	_journal(_rec({"jv": SaveService.JOURNAL_VERSION + 1}))
	var before := FileAccess.get_file_as_bytes(SaveService.settle_path)
	expect(SaveService.settlement_state()["state"] == "broken", "blocked")
	expect(not SaveService.recover_settlement() and MetaService.points == 100, "not paid")
	expect(FileAccess.get_file_as_bytes(SaveService.settle_path) == before, "kept as is")


func test_step03_other_runs_pending_journal_is_not_overwritten() -> void:
	_setup("other")
	_journal(_rec({"run_id": 7001, "sp": 3}))
	var before := FileAccess.get_file_as_bytes(SaveService.settle_path)
	expect(not SaveService.settle_run(50, 7002, 0, false), "rejected")
	expect(MetaService.points == 100, "nothing paid")
	expect(FileAccess.get_file_as_bytes(SaveService.settle_path) == before, "pending record preserved")


func test_step03_recovery_that_cannot_record_stays_pending() -> void:
	_setup("record")
	_journal(_rec())
	_fill_slots(SafeStore.writing_of(SaveService.settle_path))
	expect(not SaveService.recover_settlement(), "recovery reports failure")
	expect(MetaService.points == 100, "nothing paid")
	expect(SaveService.settlement_state()["state"] == "pending", "record still pending")


# --- 디버그 플레이는 실제 파일을 건드리지 않는다 ---

func test_step03_debug_play_never_touches_real_save_files() -> void:
	_setup("debug")
	var old_settings: String = SaveService.settings_path
	SaveService.settings_path = _dir + "settings.cfg"
	_raw(SaveService.settings_path, "[progress]\n")
	expect(_commit("real") and MetaService.save_meta(), "real files")
	var files := [SaveService.path, MetaService.path, SaveService.settings_path]
	var before := files.map(func(p: String) -> PackedByteArray: return FileAccess.get_file_as_bytes(p))
	var was := [DebugPlay.active, DebugPlay.save_text, DebugPlay.save_present]
	DebugPlay.active = true
	DebugPlay.save_present = false
	DebugPlay.save_text = ""
	expect(SaveService.load_save().is_empty(), "no debug save yet")
	expect(_commit("debug", 8001) and SaveService.has_save(), "debug save stays in memory")
	expect(str(SaveService.load_save().get("marker", "")) == "debug", "debug save loads from memory")
	DebugPlay.save_text = "garbage"
	expect(SaveService.load_save().is_empty() and SaveService.last_status == SafeStore.Status.CORRUPT, "broken debug save reported")
	SaveService.mark_tutorial_done()
	SaveService.clear_prologue_seen()
	expect(SaveService.mark_prologue_seen(), "prologue mark succeeds without writing")
	expect(not SaveService.main_blocked() and SaveService.settlement_state()["state"] == "none", "real state not consulted")
	expect(SaveService.abandon_run() and not SaveService.has_save(), "debug abandon")
	DebugPlay.active = was[0]
	DebugPlay.save_text = was[1]
	DebugPlay.save_present = was[2]
	expect(files.map(func(p: String) -> PackedByteArray: return FileAccess.get_file_as_bytes(p)) == before, "real files unchanged")
	SaveService.settings_path = old_settings


# --- 에필로그 감상 기록 저장 실패 ---

func test_step03_epilogue_retries_once_then_leaves_when_meta_save_fails() -> void:
	_setup("epilogue")
	var tree := Engine.get_main_loop() as SceneTree
	var seen: bool = MetaService.epilogue_seen
	EndingPlayback.request = {"id": "EPI", "source": "epilogue", "special": false, "full": true}
	var scene = load("res://scenes/ending/ending.tscn").instantiate()
	tree.root.add_child(scene)
	scene._epi_mark = true  # 최초 자동 재생 (감상 기록 대상)
	MetaService.unreadable = true
	scene._end_epilogue()
	expect(scene._epi_active and scene._hint.visible, "first failure stays on screen and shows the retry hint")
	scene._end_epilogue()
	expect(not scene._epi_active, "second failure does not trap the player")
	expect(MetaService.epilogue_seen, "seen flag kept in memory for the next successful save")
	MetaService.unreadable = false
	expect(MetaService.save_meta(), "next save works")
	await tree.process_frame
	await tree.process_frame
	if tree.current_scene != null:
		tree.current_scene.queue_free()
	scene.queue_free()
	MetaService.epilogue_seen = seen
	EndingPlayback.request = {}


# --- 엔딩 선택 화면: 정산 전 확정 입력 ---

func test_step03_ending_choice_confirms_once_and_unlocks_only_after_error() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var choice := EndingChoice.new()
	tree.root.add_child(choice)
	var got: Array = []
	choice.confirmed.connect(func(id: String) -> void: got.append(id))
	choice.open(["H01", "H02"])
	choice._cards["H01"].pressed.emit()
	expect(choice.selected_id() == "" and choice._confirm_btn.disabled, "input ignored right after opening")
	await tree.create_timer(EndingChoice.ARM_SEC + 0.2).timeout
	choice._confirm_btn.pressed.emit()
	expect(got.is_empty(), "no confirm without a selection")
	choice._cards["H02"].pressed.emit()
	expect(choice.selected_id() == "H02" and got.is_empty(), "selecting a card does not settle")
	choice._confirm_btn.pressed.emit()
	choice._confirm_btn.pressed.emit()
	expect(got == ["H02"], "confirmed exactly once (got %s)" % str(got))
	choice._cards["H01"].pressed.emit()
	expect(choice.selected_id() == "H02", "selection locked while settling")
	choice.show_error("저장 실패")
	expect(choice._error.text == "저장 실패" and not choice._confirm_btn.disabled, "failure shown and retry allowed")
	choice._confirm_btn.pressed.emit()
	expect(got == ["H02", "H02"], "retry confirms once more")
	choice.queue_free()
	await tree.process_frame
