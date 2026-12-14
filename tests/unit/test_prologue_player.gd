# 프롤로그 재생기 (P-02): 타임라인 · 컷 경계 · 종료 신호 1회 · 스킵 · 진입 입력 방어 · 원화 누락 · 포커스
extends TestBase

const SCRIPT := "res://scripts/prologue/prologue_player.gd"
const SCENE := "res://scenes/prologue/prologue.tscn"


func _lib():
	return load(SCRIPT)


func _mount(autoplay := false):
	var p = load(SCRIPT).new()
	p.autoplay = autoplay
	Engine.get_main_loop().root.add_child(p)
	return p


func _unmount(p) -> void:
	Engine.get_main_loop().root.remove_child(p)
	p.free()


func _key(code: int, pressed := true, echo := false) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.pressed = pressed
	ev.echo = echo
	return ev


func _collect(p) -> Array:
	var got: Array = []
	p.finished.connect(func(reason: String) -> void: got.append(reason))
	return got


## 입장 입력 방어 시간(0.3초)을 지난 뒤 재생 진행
func _pass_grace(p) -> void:
	p.advance(0.5)


func test_timeline_file_matches_approved_plan() -> void:
	var entries: Array = _lib().load_timeline()
	expect(entries.size() == 7, "seven cuts in the timeline")
	var expected := [
		["cut_01.png", 0, 4], ["cut_02.png", 4, 10], ["cut_03.png", 10, 14], ["cut_04.png", 14, 18],
		["cut_05a.png", 18, 20], ["cut_05b.png", 20, 23], ["cut_06.png", 23, 28],
	]
	for i in min(entries.size(), expected.size()):
		var e: Dictionary = entries[i]
		expect(String(e["file"]).ends_with(expected[i][0]), "cut %d file" % i)
		expect(float(e["start"]) == expected[i][1] and float(e["end"]) == expected[i][2], "cut %d time" % i)
	expect(_lib().validate(entries) == "", "timeline is contiguous")
	expect(_lib().total_sec(entries) == 28.0, "total is 28 seconds")


func test_timeline_resources_exist() -> void:
	for e in _lib().load_timeline():
		expect(ResourceLoader.exists(e["file"]), "resource exists: %s" % e["file"])


func test_cut_index_boundaries() -> void:
	var entries: Array = _lib().load_timeline()
	var cases := {0.0: 0, 3.999: 0, 4.0: 1, 9.999: 1, 10.0: 2, 13.999: 2, 14.0: 3, 17.999: 3,
		18.0: 4, 19.999: 4, 20.0: 5, 22.999: 5, 23.0: 6, 27.999: 6, 28.0: -1}
	for t in cases:
		expect(_lib().cut_index_at(entries, t) == cases[t], "cut index at %s" % str(t))


func test_validate_rejects_gap_and_bad_shape() -> void:
	expect(_lib().validate([]) != "", "empty timeline is an error")
	expect(_lib().validate([{"file": "a", "start": 0, "end": 2}, {"file": "b", "start": 3, "end": 5}]) != "", "gap is an error")
	expect(_lib().validate([{"file": "a", "start": 1, "end": 2}]) != "", "must start at 0")
	expect(_lib().validate([{"file": "a", "start": 0}]) != "", "missing end is an error")


func test_scene_instantiates_without_autoplay() -> void:
	var packed = load(SCENE)
	expect(packed != null, "scene loads")
	var p = packed.instantiate()
	p.autoplay = false
	Engine.get_main_loop().root.add_child(p)
	expect(not p.is_running(), "scene does not start by itself when autoplay is off")
	_unmount(p)


func test_full_run_completes_exactly_once() -> void:
	var p = _mount()
	p.autoplay = false
	var got := _collect(p)
	p.start(_lib().load_timeline())
	expect(p.is_running(), "running after start")
	var seen: Array = []
	var guard := 0
	while p.is_running() and guard < 2000:
		p.advance(0.05)
		var c: int = p.current_cut()
		if seen.is_empty() or seen[-1] != c:
			seen.append(c)
		guard += 1
	expect(seen == [0, 1, 2, 3, 4, 5, 6], "cuts shown in order: %s" % str(seen))
	expect(got == ["completed"], "completed signal once: %s" % str(got))
	expect(p.last_reason == "completed", "last reason completed")
	p.advance(5.0)
	expect(got.size() == 1, "no second signal after the end")
	_unmount(p)


func test_skip_with_escape_emits_once() -> void:
	var p = _mount()
	var got := _collect(p)
	p.start(_lib().load_timeline())
	_pass_grace(p)
	p._unhandled_input(_key(KEY_ESCAPE))
	p._unhandled_input(_key(KEY_ESCAPE))
	expect(got == ["skipped"], "skip signal once: %s" % str(got))
	_unmount(p)


func test_enter_and_keypad_enter_skip() -> void:
	for code in [KEY_ENTER, KEY_KP_ENTER]:
		var p = _mount()
		var got := _collect(p)
		p.start(_lib().load_timeline())
		_pass_grace(p)
		p._unhandled_input(_key(code))
		expect(got == ["skipped"], "skip with key %d" % code)
		_unmount(p)


func test_entry_grace_ignores_early_input() -> void:
	var p = _mount()
	var got := _collect(p)
	p.start(_lib().load_timeline())
	p._unhandled_input(_key(KEY_ESCAPE))
	expect(got.is_empty() and p.is_running(), "input during grace is ignored")
	_pass_grace(p)
	p._unhandled_input(_key(KEY_ESCAPE))
	expect(got == ["skipped"], "input after grace skips")
	_unmount(p)


func test_echo_and_release_are_ignored() -> void:
	var p = _mount()
	var got := _collect(p)
	p.start(_lib().load_timeline())
	_pass_grace(p)
	p._unhandled_input(_key(KEY_ESCAPE, true, true))
	p._unhandled_input(_key(KEY_ESCAPE, false))
	expect(got.is_empty() and p.is_running(), "key repeat and release do not skip")
	_unmount(p)


func test_missing_resource_reports_error_not_completion() -> void:
	var p = _mount()
	var got := _collect(p)
	p.start([{"file": "res://art/prologue/missing_cut.png", "start": 0, "end": 28}])
	expect(got == ["error"], "missing resource -> error: %s" % str(got))
	expect(p.last_reason == "error", "last reason is error")
	expect(not p.is_running(), "not stuck in running state")
	p.advance(30.0)
	expect(got == ["error"], "no completion after an error")
	_unmount(p)


func test_invalid_timeline_reports_error() -> void:
	var p = _mount()
	var got := _collect(p)
	p.start([])
	expect(got == ["error"], "empty timeline -> error")
	_unmount(p)


func test_focus_loss_pauses_timeline() -> void:
	var p = _mount()
	p.start(_lib().load_timeline())
	p.advance(1.0)
	var before: float = p.elapsed()
	p.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	p.advance(5.0)
	expect(is_equal_approx(p.elapsed(), before), "timeline paused while unfocused")
	p.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	p.advance(1.0)
	expect(p.elapsed() > before, "timeline resumes on focus")
	_unmount(p)
