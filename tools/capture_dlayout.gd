# 화면 캡처 도구 (MAP-LAYOUT-01 V02). 실제 게임 씬 (scenes/game/game.tscn) 을 띄우고 N 프레임 뒤 PNG 로 저장한다.
# 사용: tools/isolated_run.sh godot --path . --resolution 1280x720 -s res://tools/capture_dlayout.gd -- [--dlayout] --out=<png> [--extra-shelves=N]
extends SceneTree

const WAIT_FRAMES := 60
var _frames := 0
var _out := "user://capture.png"
var _extra := 0
var _room: Node = null


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
		elif a.begins_with("--extra-shelves="):
			_extra = int(a.substr(16))
	var game: Node = load("res://scenes/game/game.tscn").instantiate()
	root.add_child(game)


func _process(_delta: float) -> bool:
	_frames += 1
	if _room == null:
		_room = _find_room(root)
		if _room != null:
			for i in _extra:
				_room.add_shelf()
	if _frames == WAIT_FRAMES:
		var img := root.get_texture().get_image()
		var err := img.save_png(_out)
		print("CAPTURE %s size=%s err=%s" % [_out, img.get_size(), err])
		quit(0)
	return false


func _find_room(n: Node) -> Node:
	if n.has_method("add_shelf") and n.has_method("enter_last_request"):
		return n
	for c in n.get_children():
		var f := _find_room(c)
		if f != null:
			return f
	return null
