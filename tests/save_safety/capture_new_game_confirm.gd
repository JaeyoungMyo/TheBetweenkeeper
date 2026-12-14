# QA 증거용 캡처 (프로덕션 리소스 아님). 실행 예: xvfb-run godot --rendering-method gl_compatibility --display-driver x11 --path . -s res://tests/save_safety/capture_new_game_confirm.gd -- 1280 720 /tmp/out.png
extends SceneTree


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var w := int(args[0])
	var h := int(args[1])
	var out := args[2]
	DisplayServer.window_set_size(Vector2i(w, h))
	var bg := ColorRect.new()
	bg.color = Color("#2b3a4a")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var c := NewGameConfirm.new()
	root.add_child(c)
	c.open("진행 중인 탐험과 아직 정산되지 않은 SP를 포기하고 새 게임을 시작할까요? 이미 정산된 SP와 영구 스킬은 유지됩니다.")
	for i in 30:
		await process_frame
	root.get_texture().get_image().save_png(out)
	print("CAPTURED %dx%d %s" % [w, h, out])
	quit(0)
