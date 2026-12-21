# 디자인 검수용 캡처 (TUT-V3-01-P05-R01 샘플). 실제 튜토리얼 씬을 띄우고 PNG 로 저장한다.
# --sample: 하단 통합 대화창 배치 (TutorialStorage.bottom_guide). 없으면 기존 좌측 말풍선 배치.
# 사용: tools/isolated_run.sh xvfb-run -a godot --path . --resolution 1280x720 -s res://tools/design/capture_tutorial_move.gd -- --sample --out=<png>
extends SceneTree

const WAIT_FRAMES := 90
var _frames := 0
var _out := "user://tutorial_move.png"
var _scene: Node = null
var _open_shelf := false  # --shelf: 보자기 · 선반 창을 연 상태로 찍는다 (HUD · 하단 대화창 충돌 확인)


func _initialize() -> void:
	var sample := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
		elif a == "--sample":
			sample = true
		elif a == "--shelf":
			_open_shelf = true
	var packed: PackedScene = load("res://scenes/storage/tutorial_storage.tscn")
	_scene = packed.instantiate()
	_scene.auto_return = false
	_scene.bottom_guide = sample
	root.add_child(_scene)


func _process(_delta: float) -> bool:
	_frames += 1
	if _open_shelf and _frames == WAIT_FRAMES - 20:
		_scene.open_inventory()
	if _frames == WAIT_FRAMES:
		var img := root.get_texture().get_image()
		var err := img.save_png(_out)
		print("CAPTURE %s size=%s err=%s" % [_out, img.get_size(), err])
		quit(0)
	return false
