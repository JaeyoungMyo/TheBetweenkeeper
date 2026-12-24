# 프롤로그 재생기 (P-03): 타임라인 · 구간 경계 · 자막 · 게시문 · 계약서 · 흰 전환 · 음향 이벤트 ·
# 종료 신호 1회 · 스킵 · 진입 입력 방어 · 원화 누락 · 포커스 정지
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


## 목표 시각까지 작은 걸음으로 진행
func _run_to(p, t: float) -> void:
	var guard := 0
	while p.elapsed() < t - 0.0001 and p.is_running() and guard < 100000:
		p.advance(0.02)
		guard += 1


func test_timeline_file_matches_approved_plan() -> void:
	var entries: Array = _lib().load_timeline()
	expect(entries.size() == 8, "eight segments: seven cuts, black (logo removed by request)")
	var starts := [0, 4, 10, 14, 18, 20, 23, 26.2]
	var ends := [4, 10, 14, 18, 20, 23, 26.2, 27.1]
	for i in min(entries.size(), 8):
		expect(is_equal_approx(float(entries[i]["start"]), starts[i]), "segment %d start" % i)
		expect(is_equal_approx(float(entries[i]["end"]), ends[i]), "segment %d end" % i)
	expect(_lib().validate(entries) == "", "timeline is contiguous")
	expect(is_equal_approx(_lib().total_sec(entries), 27.1), "total is 27.1 seconds")


func test_timeline_resources_exist() -> void:
	for e in _lib().load_timeline():
		if e.has("file"):
			expect(ResourceLoader.exists(e["file"]), "resource exists: %s" % e["file"])


func test_segment_boundaries() -> void:
	var entries: Array = _lib().load_timeline()
	var cases := {0.0: 0, 3.999: 0, 4.0: 1, 9.999: 1, 10.0: 2, 13.999: 2, 14.0: 3, 17.999: 3,
		18.0: 4, 19.999: 4, 20.0: 5, 22.999: 5, 23.0: 6, 26.199: 6, 26.2: 7, 27.099: 7,
		27.1: -1}
	for t in cases:
		expect(_lib().cut_index_at(entries, t) == cases[t], "segment index at %s" % str(t))


func test_validate_rejects_gap_and_bad_shape() -> void:
	expect(_lib().validate([]) != "", "empty timeline is an error")
	expect(_lib().validate([{"file": "a", "start": 0, "end": 2}, {"file": "b", "start": 3, "end": 5}]) != "", "gap is an error")
	expect(_lib().validate([{"file": "a", "start": 1, "end": 2}]) != "", "must start at 0")
	expect(_lib().validate([{"file": "a", "start": 0}]) != "", "missing end is an error")
	expect(_lib().validate([{"start": 0, "end": 2}]) != "", "cut without file is an error")
	expect(_lib().validate([{"kind": "black", "start": 0, "end": 2}]) == "", "black segment needs no file")


func test_scene_instantiates_without_autoplay() -> void:
	var packed = load(SCENE)
	expect(packed != null, "scene loads")
	var p = packed.instantiate()
	p.autoplay = false
	Engine.get_main_loop().root.add_child(p)
	expect(not p.is_running(), "scene does not start by itself when autoplay is off")
	_unmount(p)


func test_full_run_completes_exactly_once_in_order() -> void:
	var p = _mount()
	var got := _collect(p)
	p.start(_lib().load_timeline())
	expect(p.is_running(), "running after start")
	var seen: Array = []
	var guard := 0
	while p.is_running() and guard < 5000:
		p.advance(0.05)
		var c: int = p.current_cut()
		if seen.is_empty() or seen[-1] != c:
			seen.append(c)
		guard += 1
	expect(seen == [0, 1, 2, 3, 4, 5, 6, 7], "segments shown in order (no logo): %s" % str(seen))
	expect(got == ["completed"], "completed signal once: %s" % str(got))
	expect(p.last_reason == "completed", "last reason completed")
	p.advance(5.0)
	expect(got.size() == 1, "no second signal after the end")
	expect(not p.audio_playing(), "audio cleaned up at the end")
	_unmount(p)


func test_subtitles_follow_the_plan() -> void:
	var p = _mount()
	p.start(_lib().load_timeline())
	_run_to(p, 2.0)
	expect(p.subtitle_text() == "언젠가 나도 모험가가 되고 싶었다.", "CUT01 subtitle")
	_run_to(p, 5.0)
	expect(p.subtitle_text() == "", "CUT02 has no subtitle")
	expect(p.board_visible(), "CUT02 shows the notice board")
	_run_to(p, 12.0)
	expect(p.subtitle_text() == "드디어 나도 용사의 동료가 되었다!", "CUT03 subtitle")
	expect(not p.board_visible(), "board hidden after CUT02")
	_run_to(p, 15.0)
	expect(p.subtitle_text() == "", "CUT04 is subtitle-free")
	_unmount(p)


func test_contract_and_tail_texts() -> void:
	var p = _mount()
	p.start(_lib().load_timeline())
	_run_to(p, 24.0)
	expect(p.contract_lines() == ["제3조. 담당 업무", "아공간 관리인"], "contract two lines")
	_run_to(p, 26.5)
	expect(p.contract_lines().is_empty(), "contract hidden on the black beat")
	expect(p.big_text() == "…냥?", "black beat text")
	_run_to(p, 27.5)
	expect(not p.is_running(), "prologue ends after the black beat (no logo)")
	_unmount(p)


func test_white_flash_and_bgm_stop_at_cut04() -> void:
	var p = _mount()
	p.start(_lib().load_timeline())
	_run_to(p, 13.9)
	expect(p.events().has("bgm:play"), "prologue music starts on CUT01")
	_run_to(p, 14.02)
	expect(p.flash_alpha() > 0.5, "white flash at the start of CUT04")
	expect(p.events().has("bgm:stop"), "music stops at CUT04")
	_run_to(p, 15.0)
	expect(p.flash_alpha() == 0.0, "flash fades out")
	_unmount(p)


func test_sound_events_fire_once_each() -> void:
	var p = _mount()
	p.start(_lib().load_timeline())
	_run_to(p, 28.5)
	var ev: Array = p.events()
	expect(ev.count("bgm:play") == 1, "bgm play once")
	expect(ev.count("bgm:stop") == 1, "bgm stop once")
	expect(ev.has("sfx:drop"), "drop sound used (quest_fail_spill)")
	expect(ev.count("sfx:stamp") == 1, "stamp plays the approved contract_stamp once (TUT-06-S01)")
	expect(not ev.has("sfx:stamp:no_audio"), "stamp no longer missing audio")
	expect(ev.count("sfx:drop") == 1, "drop sound once")
	_unmount(p)


func test_skip_with_escape_emits_once_and_stops_audio() -> void:
	var p = _mount()
	var got := _collect(p)
	p.start(_lib().load_timeline())
	_pass_grace(p)
	expect(p.audio_playing(), "audio playing before skip")
	p._unhandled_input(_key(KEY_ESCAPE))
	p._unhandled_input(_key(KEY_ESCAPE))
	expect(got == ["skipped"], "skip signal once: %s" % str(got))
	expect(not p.audio_playing(), "audio stopped on skip")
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
	p.start([{"file": "res://assets/art/illustrations/prologue/missing_cut.png", "start": 0, "end": 28}])
	expect(got == ["error"], "missing resource -> error: %s" % str(got))
	expect(p.last_reason == "error", "last reason is error")
	expect(not p.is_running(), "not stuck in running state")
	p.advance(30.0)
	expect(got == ["error"], "no completion after an error")
	_unmount(p)


func test_missing_logo_falls_back_to_text() -> void:
	var p = _mount()
	var got := _collect(p)
	p.start([{"kind": "logo", "file": "res://art/none/logo.png", "fallback": "아공간 관리인", "start": 0, "end": 2}])
	expect(p.big_text() == "아공간 관리인", "logo missing -> text fallback")
	expect(p.events().has("logo:fallback"), "fallback recorded")
	p.advance(3.0)
	expect(got == ["completed"], "fallback segment still completes")
	_unmount(p)


func test_invalid_timeline_reports_error() -> void:
	var p = _mount()
	var got := _collect(p)
	p.start([])
	expect(got == ["error"], "empty timeline -> error")
	_unmount(p)


func test_focus_loss_pauses_timeline_and_audio() -> void:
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


func test_fit_rect_keeps_aspect_and_centers() -> void:
	var r: Rect2 = _lib().fit_rect(Vector2(1672, 941), Vector2(1280, 720))
	expect(abs(r.size.x / r.size.y - 1672.0 / 941.0) < 0.001, "aspect kept")
	expect(r.size.x <= 1280.0 and r.size.y <= 720.0, "fits inside the box")
	expect(abs(r.position.x - (1280.0 - r.size.x) * 0.5) < 0.01, "centered horizontally")


# P-06: 첫 자막이 처음부터 화면 아래 여백 36 을 두고 맞는다 (폭 1 에서 잰 줄바꿈 높이가 남아 717 로 굳던 결함)
# 실제 씬 (prologue.tscn) 을 붙이고 한 프레임 뒤에 시작한다 (게임 흐름과 같은 순서)
func test_subtitle_fits_above_bottom_margin_from_first_cut() -> void:
	var p = load("res://scenes/prologue/prologue.tscn").instantiate()
	p.autoplay = false
	Engine.get_main_loop().root.add_child(p)
	await Engine.get_main_loop().process_frame
	p.start(load(SCRIPT).load_timeline())
	var s: Label = p._subtitle
	expect(s.text == "언젠가 나도 모험가가 되고 싶었다.", "first cut subtitle is shown")
	expect(is_equal_approx(s.size.y, p.size.y - 36.0), "subtitle height ends 36 above the bottom at once (got %s, screen %s)" % [str(s.size.y), str(p.size.y)])
	expect(is_equal_approx(s.size.x, p.size.x), "subtitle width follows the screen")
	_unmount(p)
