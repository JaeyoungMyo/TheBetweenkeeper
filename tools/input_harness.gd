# 실제 입력 하네스 (MAP-LAYOUT-01 STEP 06). 실제 게임 씬 (scenes/game/game.tscn) 에 키 입력 액션을 주입해 검증한다.
# 사용: tools/isolated_run.sh xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --resolution 1280x720 -s res://tools/input_harness.gd -- --case=p01
# 결과는 "HARNESS <id> PASS|FAIL ..." 줄로 출력한다. 하나라도 FAIL 이면 종료 코드 1.
extends SceneTree

const SETTLE := 3       # 위치 변경 뒤 기다리는 프레임
const PRESS_FRAMES := 2 # 키를 누르고 있는 프레임 수

var _case := "p01"
var _steps: Array = []
var _i := 0
var _wait := 0
var _pressing := ""
var _press_left := 0
var _room: Node = null
var _fails := 0
var _ctx := {}
var _off := Vector2.ZERO  # 워프 보정 오프셋 (보정 단계에서 측정)


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--case="):
			_case = a.substr(7)
	var game: Node = load("res://scenes/game/game.tscn").instantiate()
	root.add_child(game)
	_steps = _build_steps()


func _process(_delta: float) -> bool:
	if _room == null:
		_room = _find_room(root)
		if _room == null:
			return false
		_wait = 60  # 게임 씬이 완전히 뜰 때까지 대기
		return false
	if _wait > 0:
		_wait -= 1
		return false
	if _pressing != "":
		_press_left -= 1
		if _press_left <= 0:
			Input.action_release(_pressing)
			_pressing = ""
			_wait = SETTLE
		return false
	if _i >= _steps.size():
		print("HARNESS %s DONE fails=%d" % [_case, _fails])
		quit(1 if _fails > 0 else 0)
		return false
	var step: Dictionary = _steps[_i]
	_i += 1
	match step["op"]:
		"place":
			_room.player.position = step["pos"]
			_wait = SETTLE
		"press":
			Input.action_press(step["action"])
			_pressing = step["action"]
			_press_left = PRESS_FRAMES
		"check":
			var ok: bool = step["fn"].call()
			if not ok:
				_fails += 1
			print("HARNESS %s %s %s %s" % [_case, step["id"], "PASS" if ok else "FAIL", step.get("msg", "")])
			_wait = 1
		"call":
			step["fn"].call()
			_wait = 1
		"warp":
			root.get_viewport().warp_mouse(step["pos"])
			_wait = 2
		"calib":
			_off = root.get_viewport().get_mouse_position() - step["pos"]
			print("HARNESS %s CALIB offset=%s" % [_case, _off])
			_wait = 1
		"blockers":
			var pt: Vector2 = step["screen"]
			for n in _all(root):
				if n is Control and n.is_visible_in_tree() and n.mouse_filter != Control.MOUSE_FILTER_IGNORE and n.get_global_rect().has_point(pt):
					print("HARNESS %s BLOCK %s filter=%s rect=%s" % [_case, n.get_path(), n.mouse_filter, n.get_global_rect()])
			_wait = 1
		"dump":
			print("HARNESS %s k=%s DUMP %s open=%s mode=%s player=%s vp_mouse=%s global_mouse=%s" % [_case, root.get_window().size, step["id"], _room.inventory_open(), (_room.inventory.mode if _room.inventory != null else -9), _room.player.position, root.get_viewport().get_mouse_position(), _room.get_global_mouse_position()])
			_wait = 1
		"click":
			_mouse(step["screen"], true)
			_mouse(step["screen"], false)
			_wait = SETTLE
	return false


func _mouse(vp: Vector2, down: bool) -> void:
	# 뷰포트 좌표 → 창 픽셀 (canvas_items 축척 k). 창 픽셀로 마우스를 옮기고 이벤트도 창 픽셀로 보낸다
	var sp := vp
	var vpt := root.get_viewport()
	vpt.warp_mouse(sp - _off)  # Xvfb 에서 워프는 상수 오프셋이 있다 (측정값 _off 로 보정)
	var mm := InputEventMouseMotion.new()
	mm.position = sp
	mm.global_position = sp
	vpt.push_input(mm)
	# 실제 마우스와 같은 순서: 먼저 움직임 (위치 갱신), 그다음 버튼
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = down
	ev.position = sp
	ev.global_position = sp
	vpt.push_input(ev)


func inventory_mode() -> int:
	return _room.inventory.mode if _room.inventory_open() else -1


func _build_steps() -> Array:
	if _case == "p01":
		return _p01()
	if _case == "p02":
		return _p02()
	return []


func _p01() -> Array:
	var zone := WorldView.delivery_zone()
	var c := zone.get_center()
	var steps := []
	# 전달 영역 한가운데에서 E: 전달 모드
	steps.append({"op": "place", "pos": c})
	steps.append({"op": "press", "action": "open_shelf"})
	steps.append({"op": "check", "id": "P01-a", "msg": "E inside portal opens ZONE mode",
		"fn": func(): return _room.inventory_open() and _room.inventory.mode == InventoryMode.Mode.ZONE})
	steps.append({"op": "press", "action": "open_shelf"})
	steps.append({"op": "check", "id": "P01-a2", "msg": "E again closes the window",
		"fn": func(): return not _room.inventory_open()})
	# 영역 밖 (방 가운데 빈 자리): 전달 모드가 아니어야 한다
	steps.append({"op": "place", "pos": Vector2(600, 330)})
	steps.append({"op": "press", "action": "open_shelf"})
	steps.append({"op": "check", "id": "P01-b", "msg": "E outside portal is not ZONE mode",
		"fn": func(): return not (_room.inventory_open() and _room.inventory.mode == InventoryMode.Mode.ZONE)})
	steps.append({"op": "press", "action": "open_shelf"})
	steps.append({"op": "call", "fn": func(): pass})
	# 경계: 왼쪽 가장자리 바로 밖 (x=349) 과 안 (x=352), 가운데 높이
	steps.append({"op": "place", "pos": Vector2(zone.position.x - 1.0, c.y)})
	steps.append({"op": "press", "action": "open_shelf"})
	steps.append({"op": "check", "id": "P01-c-out", "msg": "x = left edge - 1 is outside ZONE",
		"fn": func(): return not (_room.inventory_open() and _room.inventory.mode == InventoryMode.Mode.ZONE)})
	steps.append({"op": "press", "action": "open_shelf"})
	steps.append({"op": "place", "pos": Vector2(zone.position.x + 2.0, c.y)})
	steps.append({"op": "press", "action": "open_shelf"})
	steps.append({"op": "check", "id": "P01-c-in", "msg": "x = left edge + 2 is inside ZONE",
		"fn": func(): return _room.inventory_open() and _room.inventory.mode == InventoryMode.Mode.ZONE})
	steps.append({"op": "press", "action": "open_shelf"})
	return steps


func _find_room(n: Node) -> Node:
	if n.has_method("add_shelf") and n.has_method("enter_last_request"):
		return n
	for c in n.get_children():
		var f := _find_room(c)
		if f != null:
			return f
	return null


func _p02() -> Array:
	# 150% 카메라 아래 마우스 클릭: 화면 좌표 → 월드 좌표가 기대와 같고, 포탈 클릭만 전달 창을 연다
	var steps := []
	steps.append({"op": "warp", "pos": Vector2(500, 400)})
	steps.append({"op": "calib", "pos": Vector2(500, 400)})
	var zone := WorldView.delivery_zone()
	var c := zone.get_center()
	var s_center := WorldView.to_screen(c, WorldView.zoom())
	steps.append({"op": "place", "pos": Vector2(600, 330)})
	steps.append({"op": "check", "id": "P02-a", "msg": "mouse world point matches camera transform at the map centre",
		"fn": func():
			_mouse(Vector2(640, 360), false)
			var w: Vector2 = _room.get_global_mouse_position()
			var want := WorldView.to_world(Vector2(640, 360), WorldView.zoom())
			_ctx["w"] = w
			return w.distance_to(want) < 0.5})
	steps.append({"op": "place", "pos": c})
	steps.append({"op": "click", "screen": s_center})
	steps.append({"op": "dump", "id": "after-click"})
	steps.append({"op": "blockers", "screen": s_center})
	steps.append({"op": "check", "id": "P02-b", "msg": "click on the portal (screen %s) opens ZONE" % s_center,
		"fn": func(): return _room.inventory_open() and _room.inventory.mode == InventoryMode.Mode.ZONE})
	steps.append({"op": "press", "action": "open_shelf"})
	steps.append({"op": "click", "screen": WorldView.to_screen(Vector2(600, 330), WorldView.zoom())})
	steps.append({"op": "check", "id": "P02-c", "msg": "click on empty floor does not open ZONE",
		"fn": func(): return not (_room.inventory_open() and _room.inventory.mode == InventoryMode.Mode.ZONE)})
	return steps


func _all(n: Node) -> Array:
	var out := [n]
	for c in n.get_children():
		out.append_array(_all(c))
	return out
