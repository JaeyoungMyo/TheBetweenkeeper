# 디자인 검수용: 하단 배치에서 가이드 표정 G01~G08 을 하나씩 바꿔 가며 PNG 로 저장한다 (TUT-V3-01-P05-R01 샘플).
# 사용: tools/isolated_run.sh xvfb-run -a godot --path . --resolution 1280x720 -s res://tools/design/capture_tutorial_poses.gd -- --dir=<폴더>
extends SceneTree

const POSES := ["G01", "G02", "G03", "G04", "G05", "G06", "G07", "G08"]
const SETTLE_FRAMES := 40
var _frames := 0
var _dir := "user://poses"
var _scene: Node = null
var _index := -1


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dir="):
			_dir = a.substr(6)
	DirAccess.make_dir_recursive_absolute(_dir)
	var packed: PackedScene = load("res://scenes/storage/tutorial_storage.tscn")
	_scene = packed.instantiate()
	_scene.auto_return = false
	_scene.bottom_guide = true
	root.add_child(_scene)


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames < 30:
		return false
	if _frames % SETTLE_FRAMES != 0:
		return false
	if _index >= 0:
		var img := root.get_texture().get_image()
		var path := "%s/pose-%s.png" % [_dir, POSES[_index]]
		img.save_png(path)
		print("CAPTURE %s" % path)
	_index += 1
	if _index >= POSES.size():
		quit(0)
		return false
	# 표정 이미지만 바꾼다 (연출 Tween 은 멈추고 기준 위치에 둔다)
	var guide_img: TextureRect = _scene.get("_guide_img")
	guide_img.texture = TutorialGuidePose.texture_for(POSES[_index])
	guide_img.position = _scene.get("_guide_base")
	return false
