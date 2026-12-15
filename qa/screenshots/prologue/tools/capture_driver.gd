# PRO-QA-01 캡처 드라이버 (scratchpad, 저장소 밖). 정상 경로: 메인 메뉴 → 새 게임 (메뉴 버튼과 같은 함수) → 프롤로그 →
# 완료 후 튜토리얼. 스킵 모드는 프롤로그 경과 시간에 ESC 를 두 번 (연속 입력) 보낸다. 캡처는 실제 게임 창 (뷰포트 전체).
extends SceneTree

var mode := "normal"
var out := ""
var phase := 0
var player = null
var sched: Array = []
var si := 0
var want := ""
var t_enter := 0.0
var wall := 0.0
var key_sent := []
var log_lines: Array = []
var tut_seen_at := -1.0
var shot_n := {}
var idx := 0
var shots_after := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	mode = args[0]
	out = args[1]
	RenderingServer.frame_post_draw.connect(_on_post_draw)
	_build_schedule()
	change_scene_to_file("res://scenes/main_menu.tscn")


func _build_schedule() -> void:
	if mode == "normal":
		var bounds := [0.0, 4.0, 10.0, 14.0, 18.0, 20.0, 23.0, 26.2, 27.1, 28.0]
		var names := ["c01", "c02", "c03", "c04", "c05a", "c05b", "c06", "black", "logo"]
		for i in names.size():
			var a: float = bounds[i]
			var b: float = bounds[i + 1]
			sched.append([a + 0.15, "%s_enter" % names[i]])
			sched.append([(a + b) * 0.5, "%s_mid" % names[i]])
			sched.append([b - 0.15, "%s_end" % names[i]])
		for x in [0.1, 0.3, 0.5]:
			sched.append([x, "c01_fade_%.1f" % x])
		for x in [14.1, 14.2, 14.3]:
			sched.append([x, "c04_flash_%.1f" % x])
		for x in [18.1, 18.3, 18.5]:
			sched.append([x, "c05a_shake_%.1f" % x])
		for x in [23.2, 23.4, 26.0, 26.4]:
			sched.append([x, "contract_%.1f" % x])
		for x in [27.4, 27.6]:
			sched.append([x, "logo_hold_%.1f" % x])
	else:
		sched.append([1.0, "c01_mid"])
		sched.append([2.9, "c01_before_esc"])
		sched.append([3.0, "esc1_pressed"])
		sched.append([3.05, "esc2_pressed"])
		sched.append([3.25, "after_skip_0.2"])
		sched.append([3.6, "after_skip_0.5"])
	sched.sort_custom(func(a, b): return a[0] < b[0])


func _on_post_draw() -> void:
	if want != "":
		var img := root.get_viewport().get_texture().get_image()
		var path := "%s/%s" % [out, want]
		img.save_png(path)
		log_lines.append("%s|%dx%d" % [want, img.get_width(), img.get_height()])
		want = ""


func _find_player(n: Node):
	if n.has_method("elapsed") and n.has_method("events"):
		return n
	for c in n.get_children():
		var r = _find_player(c)
		if r != null:
			return r
	return null


func _process(delta: float) -> bool:
	wall += delta
	if wall > 120.0:
		_finish("timeout")
		return false
	var cs := current_scene
	if phase == 0:
		if cs != null and cs.scene_file_path.ends_with("main_menu.tscn") and wall > 1.0:
			phase = 1
			t_enter = wall
			cs._new_game()
		return false
	if phase == 1:
		if cs != null and cs.scene_file_path.ends_with("prologue_host.tscn"):
			player = _find_player(cs)
			if player != null:
				phase = 2
				log_lines.append("prologue_started wall=%.2f" % wall)
		elif cs != null and cs.scene_file_path.ends_with("tutorial_storage.tscn"):
			phase = 3
		return false
	if phase == 2:
		if player == null or not is_instance_valid(player):
			phase = 3
			return false
		var el: float = player.elapsed()
		if want == "" and si < sched.size() and el >= sched[si][0]:
			var item = sched[si]
			si += 1
			if item[1].begins_with("esc"):
				_send_esc()
				log_lines.append("key ESC at elapsed=%.3f (%s)" % [el, item[1]])
			else:
				want = "%03d_t%05.2f_%s.png" % [idx, el, item[1]]
				idx += 1
				log_lines.append("capture elapsed=%.3f %s" % [el, item[1]])
		if si >= sched.size() and el > 28.5 and mode == "normal":
			phase = 3
		if si >= sched.size() and mode == "skip":
			phase = 3
		return false
	if phase == 3:
		var cs2 := current_scene
		if cs2 != null and cs2.scene_file_path.ends_with("tutorial_storage.tscn"):
			if tut_seen_at < 0.0:
				tut_seen_at = wall
				log_lines.append("tutorial_entered wall=%.2f" % wall)
				shots_after = 0
			if shots_after < 1 and wall - tut_seen_at > 0.3 and want == "":
				want = "%03d_tutorial_first_entry.png" % idx
				idx += 1
				shots_after += 1
			if wall - tut_seen_at > 1.6 and shots_after >= 1 and want == "":
				_finish("ok")
		elif tut_seen_at < 0.0 and wall > 60.0:
			_finish("no_tutorial")
		return false
	return false


func _send_esc() -> void:
	var ev := InputEventKey.new()
	ev.keycode = KEY_ESCAPE
	ev.physical_keycode = KEY_ESCAPE
	ev.pressed = true
	Input.parse_input_event(ev)


func _finish(reason: String) -> void:
	var f := FileAccess.open("%s/capture_log.txt" % out, FileAccess.WRITE)
	f.store_line("finish=%s" % reason)
	for l in log_lines:
		f.store_line(l)
	if player != null and is_instance_valid(player):
		f.store_line("events=%s" % str(player.events()))
	f.close()
	quit(0)
