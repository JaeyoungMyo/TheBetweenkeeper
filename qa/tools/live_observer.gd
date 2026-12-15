# TUT-QA-01-R01 관찰 도구 (읽기 전용). 게임 상태를 바꾸지 않는다.
# 명령 파일 (QA_CMD) 한 줄: "shot <파일 경로>" 는 현재 화면을 PNG 로 저장, "quit" 는 종료.
# 상태 (QA_OUT/state.json) 를 주기적으로 기록한다. 입력은 외부 xdotool 이 실제 키 · 마우스로 보낸다.
extends SceneTree

var _out := ""
var _cmd := ""
var _tick := 0
var _log: FileAccess


func _initialize() -> void:
	_out = OS.get_environment("QA_OUT")
	_cmd = OS.get_environment("QA_CMD")
	DirAccess.make_dir_recursive_absolute(_out)
	_log = FileAccess.open(_out + "/observer.log", FileAccess.WRITE)
	_log.store_line("observer start")
	change_scene_to_file("res://scenes/main_menu.tscn")


func _process(_delta: float) -> bool:
	_tick += 1
	if _tick % 6 == 0:
		_write_state()
	if FileAccess.file_exists(_cmd):
		var f := FileAccess.open(_cmd, FileAccess.READ)
		var line := f.get_line().strip_edges()
		f = null
		DirAccess.remove_absolute(_cmd)
		if line.begins_with("shot "):
			var rel := line.substr(5)
			DirAccess.make_dir_recursive_absolute((_out + "/" + rel).get_base_dir())
			root.get_texture().get_image().save_png(_out + "/" + rel)
			_log.store_line("shot %s tick=%d" % [rel, _tick])
			_log.flush()
		elif line == "quit":
			_log.store_line("quit")
			_log.close()
			quit(0)
			return true
	return false


func _screen_pos(n: Node2D) -> Array:
	var v: Vector2 = n.get_global_transform_with_canvas().origin
	return [v.x, v.y]


func _rect(c: Control) -> Array:
	var r := c.get_global_rect()
	return [r.position.x, r.position.y, r.size.x, r.size.y, c.visible]


func _write_state() -> void:
	var sc = current_scene
	var d := {"scene": sc.scene_file_path if sc else "", "tick": _tick}
	if sc != null and "_step" in sc:
		d["step"] = sc._step
		d["steps"] = sc._steps.size()
		if sc._step < sc._steps.size():
			var st: Dictionary = sc._steps[sc._step]
			d["has_check"] = st.has("check")
			d["has_enter"] = st.has("enter")
			d["info"] = bool(st.get("info", false))
		d["completed"] = sc.completed if "completed" in sc else false
	if sc != null and "player" in sc and sc.player != null:
		d["player"] = [sc.player.position.x, sc.player.position.y]
		d["player_screen"] = _screen_pos(sc.player)
	if sc != null and "_guide_button" in sc and is_instance_valid(sc._guide_button):
		d["guide_button"] = _rect(sc._guide_button)
	if sc != null and "_skip_button" in sc and is_instance_valid(sc._skip_button):
		d["skip_button"] = _rect(sc._skip_button)
	if sc != null and "tutorial_items" in sc:
		var arr := []
		for it in sc.tutorial_items:
			if it != null and is_instance_valid(it) and "position" in it:
				arr.append([it.position.x, it.position.y, int(it.state)])
		d["items"] = arr
	var f := FileAccess.open(_out + "/state.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f = null
