# TUT-QA-01 증빙 캡처 드라이버 (제품 코드 변경 없음). 튜토리얼 씬을 열고 단계마다 실제 렌더 화면을 PNG 로 저장한다.
# 단계 완료 조건은 실제 입력 없이 강제로 넘긴다 (manifest 의 실행 방식 = forced). 정상 조작 증빙이 아님.
# 실행: QA_OUT=<출력 폴더> xvfb-run -a -s "-screen 0 1536x864x24" godot --path . -s res://qa/tools/tutorial_capture.gd
extends SceneTree

const TUT := "res://scenes/storage/tutorial_storage.tscn"
const SETTLE := 8

var _frame := 0
var _last := -2
var _settle := 0
var _shots := 0
var _out := ""
var _log: FileAccess
var _rows: Array = []
var _started := false
var _end_frames := 0


func _initialize() -> void:
	_out = OS.get_environment("QA_OUT")
	DirAccess.make_dir_recursive_absolute(_out + "/normal")
	_log = FileAccess.open(_out + "/capture.log", FileAccess.WRITE)
	_log.store_line("start QA_OUT=%s viewport=%s" % [_out, str(root.get_visible_rect().size)])
	# R03: 기본 해상도 1280×720 으로 캡처 (창 크기만 지정, 제품 설정 미변경)
	DisplayServer.window_set_size(Vector2i(1280, 720))
	change_scene_to_file(TUT)


func _process(_delta: float) -> bool:
	_frame += 1
	var tut = current_scene
	if tut == null or not tut.has_method("_show_step") or not ("_steps" in tut):
		return false
	if not _started:
		_started = true
		_log.store_line("tutorial scene entered frame=%d steps=%d" % [_frame, tut._steps.size()])
	var step: int = tut._step
	if step != _last:
		_last = step
		_settle = 0
	_settle += 1
	if _settle == SETTLE and step < tut._steps.size():
		_shoot(tut, step)
	if _settle == SETTLE + 60 and step < tut._steps.size():
		_shoot_mid(tut, step)
		# 단계 완료 조건을 실제 입력 없이 강제로 넘긴다 (manifest 에 forced 로 기록)
		tut._step = step + 1
		tut._show_step()
		_rows.append({"step": step, "forced": true})
	if step >= tut._steps.size():
		_end_frames += 1
		if _end_frames > 30:
			_finish()
			return true
	return false


func _shoot(tut, step: int) -> void:
	var text := str(tut._steps[step].get("text", "")).replace("\n", " ")
	var name := "normal/%03d_S%02d_before.png" % [_shots + 1, step]
	var img := root.get_texture().get_image()
	img.save_png(_out + "/" + name)
	_shots += 1
	_log.store_line("SHOT %s size=%dx%d step=%d text=%s" % [name, img.get_width(), img.get_height(), step, text.left(60)])


func _shoot_mid(tut, step: int) -> void:
	var name := "normal/%03d_S%02d_mid.png" % [_shots + 1, step]
	var img := root.get_texture().get_image()
	img.save_png(_out + "/" + name)
	_shots += 1
	_log.store_line("SHOT %s size=%dx%d step=%d mid-state (after 60 frames, forced)" % [name, img.get_width(), img.get_height(), step])


func _finish() -> void:
	_log.store_line("done shots=%d" % _shots)
	_log.close()
	quit(0)
