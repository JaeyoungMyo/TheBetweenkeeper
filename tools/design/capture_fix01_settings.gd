# TUT-V3-01-FIX-01 P01 검증용: 설정창 조작 탭 캡처 (마우스 조작 항목 · 우클릭 줄 표시 확인).
# 사용: tools/isolated_run.sh xvfb-run -a godot --path . --resolution 1280x720 -s res://tools/design/capture_fix01_settings.gd -- --out=<png>
extends SceneTree

var _frames := 0
var _out := "user://fix01_settings.png"
var _panel: Node = null


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
	_panel = load("res://scripts/ui/settings_panel.gd").new()
	root.add_child(_panel)


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 5:
		_panel.show_panel()
		_panel._select_tab(_panel.TAB_CONTROLS)
	if _frames == 30:
		root.get_texture().get_image().save_png(_out)
		print("CAPTURE %s" % _out)
		quit(0)
	return false
