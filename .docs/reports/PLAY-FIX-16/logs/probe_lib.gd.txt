# AI-BATCH-03 일회용 점검 공통부: 실제 장면에 마우스 · 키 이벤트를 넣고 CHECK 줄을 남긴다
extends SceneTree
var out := ""
var size_w := Vector2i(1920, 1080)
var _last := Vector2.ZERO

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
	_go.call_deferred()

func _go() -> void:
	await frames(2)
	if "--small" in OS.get_cmdline_user_args():
		size_w = Vector2i(1280, 720)
	DisplayServer.window_set_size(size_w)
	DisplayServer.window_set_position(Vector2i(0, 0))
	await frames(10)
	await run()
	print("PROBE DONE")
	quit()

func run() -> void:
	pass

func frames(n: int) -> void:
	for i in n:
		await process_frame

func wait(sec: float) -> void:
	await create_timer(sec, true).timeout

func au(n: String) -> Node:
	return root.get_node("/root/" + n)

func check(id: String, ok: bool, detail := "") -> void:
	print("CHECK %s %s | %s" % [id, "PASS" if ok else "FAIL", detail])

func shot(n: String) -> void:
	await frames(4)
	root.get_texture().get_image().save_png(out + "/" + n + ".png")

func key(k: Key, ctrl := false, shift := false, hold := 2) -> void:
	for p in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k; e.physical_keycode = k; e.pressed = p
		e.ctrl_pressed = ctrl; e.shift_pressed = shift
		Input.parse_input_event(e)
		await frames(hold)
	await frames(3)

func to_win(p: Vector2) -> Vector2:
	return root.get_final_transform() * p

func move(p: Vector2, mask := 0) -> void:
	var w := to_win(p)
	Input.warp_mouse(w)
	var m := InputEventMouseMotion.new()
	m.position = w; m.global_position = w; m.button_mask = mask
	m.relative = w - _last
	_last = w
	Input.parse_input_event(m)
	await frames(3)

func button(p: Vector2, down: bool, idx := MOUSE_BUTTON_LEFT, ctrl := false) -> void:
	var w := to_win(p)
	var e := InputEventMouseButton.new()
	e.button_index = idx; e.pressed = down; e.ctrl_pressed = ctrl
	e.button_mask = (MOUSE_BUTTON_MASK_LEFT if idx == MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT) if down else 0
	e.position = w; e.global_position = w
	Input.parse_input_event(e)
	await frames(3)

func click(p: Vector2, idx := MOUSE_BUTTON_LEFT, ctrl := false) -> void:
	await move(p)
	await button(p, true, idx, ctrl)
	await button(p, false, idx, ctrl)
	await frames(3)

func click_c(c: Control) -> void:
	await click(c.get_global_transform_with_canvas() * (c.size * 0.5))

func drag(a: Vector2, b: Vector2) -> void:
	await move(a)
	await button(a, true)
	for i in range(1, 11):
		await move(a.lerp(b, i / 10.0), MOUSE_BUTTON_MASK_LEFT)
	await button(b, false)
	await frames(6)

func all_nodes(n: Node, acc: Array = []) -> Array:
	acc.append(n)
	for c in n.get_children(true):
		all_nodes(c, acc)
	return acc

func texts(n: Node) -> Array:
	var t: Array = []
	for x in all_nodes(n):
		if (x is Label or x is Button or x is RichTextLabel) and x.is_visible_in_tree() and str(x.text) != "":
			t.append(str(x.text))
	return t

func button_with(n: Node, sub: String) -> BaseButton:
	for x in all_nodes(n):
		if x is Button and x.is_visible_in_tree() and str(x.text).contains(sub):
			return x
	return null

func scene(path: String) -> Node:
	var n: Node = load(path).instantiate()
	root.add_child(n)
	current_scene = n
	await frames(30)
	return n
