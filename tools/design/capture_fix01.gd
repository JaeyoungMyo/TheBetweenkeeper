# TUT-V3-01-FIX-01 검증용 캡처: 긴급 알림 배치 (P02) · 일시정지 중 힌트 숨김 (P03).
# 사용: tools/isolated_run.sh xvfb-run -a godot --path . --resolution 1280x720 -s res://tools/design/capture_fix01.gd -- --mode=banner|pause --out=<png>
extends SceneTree

var _frames := 0
var _mode := "banner"
var _out := "user://fix01.png"
var _scene: Node = null
var _report := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mode="):
			_mode = a.substr(7)
		elif a.begins_with("--out="):
			_out = a.substr(6)
	var packed: PackedScene = load("res://scenes/storage/tutorial_storage.tscn")
	_scene = packed.instantiate()
	_scene.auto_return = false
	root.add_child(_scene)


func _send_esc() -> void:
	for pressed in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = KEY_ESCAPE
		ev.physical_keycode = KEY_ESCAPE
		ev.pressed = pressed
		Input.parse_input_event(ev)


func _process(_delta: float) -> bool:
	_frames += 1
	if _mode == "banner" and _frames == 60:
		_scene._ui._announce("긴급 요청 발생!", Color(1, 0.85, 0.3))
	if _mode == "collapse" and _frames == 60:
		_scene._ui._announce("용사가 쓰러졌다! (1번째)", Color(1, 0.6, 0.4))  # DungeonUi 쓰러짐 알림과 같은 경로
	if _mode == "shelfpause":
		if _frames == 100:
			for it in _scene.tutorial_items:
				pass  # 바닥 아이템은 그대로 둔다
			_scene._store_new("potion_hp")  # 선반에 회복약을 둔다 (링 대상이 선반 위치가 되도록)
			_scene._target_kind = "potion_hp"
			_scene._update_goal_and_idle(0.0)
			_scene._update_goal_and_idle(7.0)
			_report += "locate=%s ring_before=%s\n" % [str(_scene.locate("potion_hp")["where"]), str(_scene._target_ring.visible)]
		if _frames == 130:
			paused = true
		if _frames == 142:
			_report += "paused ring=%s arrow=%s\n" % [str(_scene._target_ring.visible), str(_scene._target_arrow.visible)]
			paused = false
	if _mode == "growth":
		if _frames == 100:
			_scene._update_goal_and_idle(0.0)
			_scene._update_goal_and_idle(7.0)
			_report += "t0 ring=%s offers_before=%d\n" % [str(_scene._target_ring.visible), 0]
		if _frames == 110:
			var growth = _scene._ui.room.growth
			growth.open_run_end(Callable())  # 던전 클리어 때 여는 성장 선택 화면과 같은 경로
			_report += "growth_open paused=%s ring=%s\n" % [str(paused), str(_scene._target_ring.visible)]
		if _frames == 125:
			_report += "growth_shown paused=%s ring=%s\n" % [str(paused), str(_scene._target_ring.visible)]
		if _frames == 130:
			_scene._ui.room.growth.close()
		if _frames == 150:
			_report += "growth_closed paused=%s ring=%s idle=%.2f\n" % [str(paused), str(_scene._target_ring.visible), _scene._idle]
	if _mode == "esc":
		if _frames == 100:
			_scene._update_goal_and_idle(0.0)
			_scene._update_goal_and_idle(7.0)
			_report += "t0 ring=%s pausemenu=%s\n" % [str(_scene._target_ring.visible), str(_scene.find_child("PauseMenu", true, false) != null)]
		if _frames == 110:
			_send_esc()
		if _frames == 130:
			_report += "esc1 paused=%s ring=%s\n" % [str(paused), str(_scene._target_ring.visible)]
		if _frames == 150:
			_send_esc()
		if _frames == 170:
			_report += "esc2 paused=%s ring=%s\n" % [str(paused), str(_scene._target_ring.visible)]
	if _mode == "arrow":
		if _frames == 100:
			_scene._update_goal_and_idle(0.0)
			_scene._update_goal_and_idle(10.0)
			_report += "t0 ring=%s arrow=%s idle=%.2f\n" % [str(_scene._target_ring.visible), str(_scene._target_arrow.visible), _scene._idle]
		if _frames == 120:
			paused = true
		if _frames == 160:
			_report += "pause ring=%s arrow=%s\n" % [str(_scene._target_ring.visible), str(_scene._target_arrow.visible)]
			paused = false
		if _frames == 175:
			_report += "resumed ring=%s arrow=%s idle=%.2f\n" % [str(_scene._target_ring.visible), str(_scene._target_arrow.visible), _scene._idle]
	if _mode == "resume":
		if _frames == 100:
			_scene._update_goal_and_idle(0.0)
			_scene._update_goal_and_idle(7.0)
			_report += "t0 ring=%s idle=%.2f\n" % [str(_scene._target_ring.visible), _scene._idle]
		if _frames == 120:
			paused = true
			_report += "pause1 ring=%s idle=%.2f\n" % [str(_scene._target_ring.visible), _scene._idle]
		if _frames == 160:
			_report += "pause1_end ring=%s idle=%.2f\n" % [str(_scene._target_ring.visible), _scene._idle]
			paused = false
		if _frames == 175:
			_report += "resumed ring=%s idle=%.2f\n" % [str(_scene._target_ring.visible), _scene._idle]
		if _frames == 195:
			paused = true
			_report += "pause2 ring=%s\n" % str(_scene._target_ring.visible)
		if _frames == 215:
			paused = false
		if _frames == 225:
			_report += "resumed2_later ring=%s idle=%.2f\n" % [str(_scene._target_ring.visible), _scene._idle]
	if _mode == "pause":
		if _frames == 100:
			_scene._update_goal_and_idle(0.0)  # 단계 signature 기록
			_scene._update_goal_and_idle(7.0)  # 6초 이상 무진행 상태 (실제 대기와 같은 힌트 단계)
		if _frames == 130:
			_report += "before_pause ring=%s\n" % str(_scene._target_ring.visible)
			paused = true
		if _frames == 142:
			_report += "paused ring=%s arrow=%s\n" % [str(_scene._target_ring.visible), str(_scene._target_arrow.visible)]
			paused = false
	var capture_at := 75 if (_mode != "pause" and _mode != "shelfpause" and _mode != "resume" and _mode != "arrow" and _mode != "esc" and _mode != "growth") else (230 if _mode == "resume" else 125 if _mode == "esc" else 125 if _mode == "growth" else 190)
	if _frames == capture_at:
		var img := root.get_texture().get_image()
		img.save_png(_out)
		print("CAPTURE %s" % _out)
		print(_report)
		quit(0)
	return false
