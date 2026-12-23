# 스킬 화면 검수 캡처 (CAMP-ATMOSPHERE-01 STEP04-P04). 메인 메뉴의 스킬 화면을 열고, 구매 상태를 실제 구매 (MetaService.upgrade) 로 만든 뒤 PNG 로 저장한다.
# 사용: tools/isolated_run.sh xvfb-run -a godot --path . --resolution 1920x1080 -s res://tools/capture_skill.gd -- --mode=tree|locked|buyable|mid|max [--select=magic_light] --out=<png>
# tree: 전체 트리 (SP 500, 구매 없음). locked: 선행 미충족 설명. buyable: sp_gain 1레벨 뒤 구매 가능. mid: 마력 조명 2레벨. max: 마력 조명 5레벨.
extends SceneTree

const WAIT_FRAMES := 60
var _frames := 0
var _mode := "tree"
var _out := "user://skill.png"
var _select := "magic_light"
var _panel = null


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mode="):
			_mode = a.substr(7)
		elif a.begins_with("--out="):
			_out = a.substr(6)
		elif a.begins_with("--select="):
			_select = a.substr(9)
	root.add_child(load("res://scenes/main_menu.tscn").instantiate())


func _process(_delta: float) -> bool:
	_frames += 1
	var meta: Node = root.get_node("/root/MetaService")
	if _frames == 3:
		meta.path = "user://meta_capture.cfg"
		meta.reset_all()
		meta.points = 500
		if _mode != "tree" and _mode != "locked":
			meta.upgrade("sp_gain")
		var buys: int = {"buyable": 0, "mid": 2, "max": 5}.get(_mode, 0)
		meta.points = 500 if buys > 0 else meta.points
		for i in buys:
			meta.upgrade("magic_light")
		if _mode == "buyable":
			meta.points = 20  # 4 SP 레벨 1 을 살 수 있는 SP
		if _mode == "tree":
			meta.points = 200
	if _frames == 10:
		var menu: Node = root.get_child(root.get_child_count() - 1)
		menu._open_skills()
		_panel = menu._skills
		_panel._sel_id = _select
		_panel.refresh()
	if _frames == WAIT_FRAMES:
		var img := root.get_texture().get_image()
		var err := img.save_png(_out)
		print("CAPTURE %s size=%s mode=%s points=%d levels=%s err=%s" % [_out, img.get_size(), _mode, root.get_node("/root/MetaService").points, str(root.get_node("/root/MetaService").levels), err])
		print("SCREEN %s" % str(DisplayServer.window_get_size()))
		quit(0)
	return false
