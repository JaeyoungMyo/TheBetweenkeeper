# 실제 입력 하네스 (MAP-LAYOUT-01 STEP 06). 실제 게임 씬 (scenes/game/game.tscn) 에 키 입력 액션을 주입해 검증한다.
# 사용: tools/isolated_run.sh xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --resolution 1280x720 -s res://tools/input_harness.gd -- --case=p01
# 결과는 "HARNESS <id> PASS|FAIL ..." 줄로 출력한다. 하나라도 FAIL 이면 종료 코드 1.
extends SceneTree

const SETTLE := 3       # 위치 변경 뒤 기다리는 프레임
const PRESS_FRAMES := 2 # 키를 누르고 있는 프레임 수

var _case := "p01"
var _want := Vector2i.ZERO
var _steps: Array = []
var _i := 0
var _wait := 0
var _pressing := ""
var _pressing_list: Array = []  # R04: 여러 키를 동시에 누를 때 전부 떼기 위한 목록
var _press_left := 0
var _room: Node = null
var _fails := 0
var _ctx := {}
var _last_vp := Vector2.ZERO
var _off := Vector2.ZERO  # 워프 보정 오프셋 (보정 단계에서 측정)


func _initialize() -> void:
	var want := Vector2i.ZERO
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--case="):
			_case = a.substr(7)
		if a.begins_with("--window="):  # 예: --window=1280x720 (검증용: 프로젝트 창 덮어쓰기 1536x864 를 실행 중에 바꾼다)
			var parts := a.substr(9).split("x")
			want = Vector2i(int(parts[0]), int(parts[1]))
	_want = want
	var game: Node = load("res://scenes/game/game.tscn").instantiate()
	root.add_child(game)
	_steps = _build_steps()
	if _want != Vector2i.ZERO:  # 창 크기는 모든 케이스의 첫 단계에서 바꾼다 (창이 생긴 뒤여야 적용됨)
		var pre: Array = [{"op": "call", "fn": func(): DisplayServer.window_set_size(_want); root.get_window().size = _want}, {"op": "call", "fn": func(): pass}, {"op": "call", "fn": func(): pass}, {"op": "call", "fn": func(): print("SIZE2 display=", DisplayServer.window_get_size(), " window=", root.get_window().size, " vp=", root.get_visible_rect().size)}]
		_steps = pre + _steps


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
			for a in _pressing_list:
				Input.action_release(a)
			_pressing_list = []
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
			# action 하나 또는 actions 목록 (동시에 누름). frames 로 누르는 프레임 수를 정한다
			var acts: Array = step["actions"] if step.has("actions") else [step["action"]]
			for a in acts:
				Input.action_press(a)
			_pressing_list = acts
			_pressing = str(acts[0])
			_press_left = int(step.get("frames", PRESS_FRAMES))
		"check":
			var ok: bool = step["fn"].call()
			if not ok:
				_fails += 1
			print("HARNESS %s %s %s %s" % [_case, step["id"], "PASS" if ok else "FAIL", step.get("msg", "")])
			_maybe_cap(step["id"], ok)
			_wait = 1
		"call":
			step["fn"].call()
			_wait = 1
		"mdown":
			_press(_resolve(step), true)
			_wait = 2
		"mmove":
			_motion(_resolve(step))
			_wait = 1
		"mup":
			_press(_resolve(step), false)
			_wait = SETTLE
		"setup":
			step["fn"].call()
			_wait = 3
		"until":
			if not step.has("_t0"):
				step["_t0"] = Time.get_ticks_msec()
			var ok: bool = step["fn"].call()
			var timed_out: bool = Time.get_ticks_msec() - int(step["_t0"]) > int(step.get("ms", 8000))
			if not ok and not timed_out:
				_i -= 1  # 조건이 참이 될 때까지 같은 단계를 다시 본다
			else:
				if not ok:
					_fails += 1
				print("HARNESS %s %s %s %s" % [_case, step["id"], "PASS" if ok else "FAIL", step.get("msg", "")])
				_maybe_cap(step["id"], ok)
			_wait = 1
		"warp":
			root.get_viewport().warp_mouse(step["pos"])
			_wait = 2
		"calib":
			_off = root.get_viewport().get_mouse_position() - step["pos"]
			print("HARNESS %s CALIB offset=%s" % [_case, _off])
			_wait = 1
		"blockers":
			var pt: Vector2 = _resolve(step)
			for n in _all(root):
				if n is Control and n.is_visible_in_tree() and n.mouse_filter != Control.MOUSE_FILTER_IGNORE and n.get_global_rect().has_point(pt):
					print("HARNESS %s BLOCK %s filter=%s rect=%s" % [_case, n.get_path(), n.mouse_filter, n.get_global_rect()])
			_wait = 1
		"dump":
			print("HARNESS %s k=%s DUMP %s open=%s mode=%s player=%s vp_mouse=%s global_mouse=%s" % [_case, root.get_window().size, step["id"], _room.inventory_open(), (_room.inventory.mode if _room.inventory != null else -9), _room.player.position, root.get_viewport().get_mouse_position(), _room.get_global_mouse_position()])
			_wait = 1
		"click":
			_mouse(_resolve(step), true)
			_mouse(_resolve(step), false)
			_wait = SETTLE
	return false


func _mouse(vp: Vector2, down: bool) -> void:
	# 뷰포트 좌표 → 창 픽셀 (canvas_items 축척 k). 창 픽셀로 마우스를 옮기고 이벤트도 창 픽셀로 보낸다
	var sp := vp
	var vpt := root.get_viewport()
	vpt.warp_mouse(sp - _off)  # Xvfb 에서 워프는 상수 오프셋이 있다 (측정값 _off 로 보정)
	var mm := InputEventMouseMotion.new()
	mm.position = sp * _k()
	mm.global_position = sp * _k()
	vpt.push_input(mm)
	# 실제 마우스와 같은 순서: 먼저 움직임 (위치 갱신), 그다음 버튼
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = down
	ev.position = sp * _k()
	ev.global_position = sp * _k()
	vpt.push_input(ev)


func inventory_mode() -> int:
	return _room.inventory.mode if _room.inventory_open() else -1


func _build_steps() -> Array:
	if _case == "p01":
		return _p01()
	if _case == "p02":
		return _p02()
	if _case == "p02d":
		return _p02_drag()
	if _case == "p02m":
		return _p02_multi()
	if _case == "p03":
		return _quest_case("p03", false, 99.0, true)
	if _case == "p04":
		return _quest_case("p04", true, 99.0, true)
	if _case == "p04f":
		return _quest_case("p04f", true, 2.0, false)
	if _case == "p05":
		return _p05()
	if _case == "p06":
		return _p06()
	if _case == "p07":
		return _p07()
	if _case == "p08":
		return _p08()
	if _case == "p09":
		return _p09()
	if _case == "p09x":
		return _p09x()
	if _case == "hud":
		return _hud()
	if _case == "hud7":
		return _hud7()
	if _case == "hud5":
		return _hud5()
	if _case == "r04":
		return _r04()
	if _case == "r02":
		return _r02()
	if _case == "r02a":
		return _r02a()
	if _case == "size":
		return [{"op": "call", "fn": func(): print("SIZE window=", DisplayServer.window_get_size(), " vp=", root.get_visible_rect().size, " k=", _k())}]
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


## VillageFlow 를 파싱 시점에 참조하면 autoload 전에 컴파일되어 실패하므로, 실행 중에만 상수를 읽는다
func _vs(n: String) -> int:
	return int(load("res://scripts/village/village_flow.gd").get_script_constant_map()["State"][n])


## DungeonFlow 상수도 실행 중에만 읽는다 (파싱 시점 참조는 autoload 전 컴파일 실패를 부른다)
func _ds(n: String) -> int:
	return int(load("res://scripts/dungeon/dungeon_flow.gd").get_script_constant_map()["State"][n])


func _dui() -> Node:
	return _find_named(root, "DungeonUi")


func _find_named(n: Node, nm: String) -> Node:
	if n.name == nm:
		return n
	for c in n.get_children():
		var f := _find_named(c, nm)
		if f != null:
			return f
	return null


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


## 끌기 동작 (움직임 이벤트에 왼쪽 버튼 마스크를 실어 보낸다). 워프 보정은 _mouse 와 같다
func _motion(vp: Vector2) -> void:
	var vpt := root.get_viewport()
	vpt.warp_mouse(vp - _off)
	var mm := InputEventMouseMotion.new()
	mm.position = vp * _k()
	mm.global_position = vp * _k()
	mm.relative = vp - _last_vp  # 끌기 거리 판정은 상대 이동량을 쓴다
	_last_vp = vp
	mm.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(mm)


func _p02_drag() -> Array:
	# P02 드래그: 보자기 칸 → 포탈 (전달 영역) 끌어 놓기. 실제 게임 드래그 경로 (_get_drag_data → 포탈 _drop_data)
	var steps := []
	steps.append({"op": "warp", "pos": Vector2(500, 400)})
	steps.append({"op": "calib", "pos": Vector2(500, 400)})
	var zone := WorldView.delivery_zone()
	var spot := Vector2(600, 330)  # 방 안 빈자리 (포탈 · 선반과 떨어짐)
	steps.append({"op": "setup", "fn": func():
		_ctx["it"] = _room.add_item(load("res://data/items/wooden_sword.tres"), spot)
		_im().try_pick_up(_ctx["it"], _ctx["it"].world_position)
		_room.player.position = spot})
	steps.append({"op": "check", "id": "P02-d0", "msg": "sword is carried in the bag before the drag",
		"fn": func(): return _im().carried_ids.has(_ctx["it"].instance_id)})
	steps.append({"op": "setup", "fn": func():
		_dm().spawn_quest_now({"quantity": 1, "line_max": 1, "time_limit": 99.0, "sp": 1, "fixed_lines": [{"item_kind": "wooden_sword", "required": 1}]})})
	steps.append({"op": "setup", "fn": func(): _room.player.position = zone.get_center()})
	steps.append({"op": "press", "action": "open_shelf"})
	steps.append({"op": "setup", "fn": func(): pass})
	steps.append({"op": "check", "id": "P02-d1", "msg": "ZONE window is open for the drag",
		"fn": func(): return _room.inventory_open() and _room.inventory.mode == InventoryMode.Mode.ZONE})
	steps.append({"op": "setup", "fn": func():
		_ctx["from"] = _room.inventory.bag_slot(0).get_global_rect().get_center()
		_ctx["to"] = _room.inventory._zone_drop.get_global_rect().get_center()
		print("HARNESS p02d FROM=%s TO=%s" % [_ctx["from"], _ctx["to"]])})
	steps.append({"op": "blockers", "key": "from"})
	steps.append({"op": "mdown", "key": "from"})
	steps.append({"op": "call", "fn": func(): print("HARNESS p02d PRESS slot_pending=%s slot_id=%s" % [_room.inventory.bag_slot(0)._press_pending, _room.inventory.bag_slot(0).item_id])})
	for i in range(1, 9):
		steps.append({"op": "mmove", "key": "from", "to": "to", "t": i / 8.0})
		if i == 2 or i == 8:
			steps.append({"op": "call", "fn": func(): print("HARNESS p02d DRAG i=%d dragging=%s" % [i, root.get_viewport().gui_is_dragging()])})
	steps.append({"op": "blockers", "key": "to"})
	steps.append({"op": "call", "fn": func(): print("HARNESS p02d CANDROP zone=%s map=%s" % [_room.inventory.can_drop("zone", _room.inventory.bag_slot(0).make_drag_data()), _room.inventory.can_drop("map", _room.inventory.bag_slot(0).make_drag_data())])})
	steps.append({"op": "mup", "key": "to"})
	steps.append({"op": "call", "fn": func(): print("HARNESS p02d RELEASE last_drop=%s carried=%s delivery=%s dragging=%s" % [_room.inventory.last_drop, _im().carried_ids, _dm().delivery.items.size(), root.get_viewport().gui_is_dragging()])})
	steps.append({"op": "check", "id": "P02-d2", "msg": "dragged sword left the bag",
		"fn": func(): return not _im().carried_ids.has(_ctx["it"].instance_id)})
	steps.append({"op": "check", "id": "P02-d3", "msg": "portal absorbed the dragged sword (moved=1, sucked contains it)",
		"fn": func(): return int(_room.inventory.last_drop.get("moved", 0)) == 1 and _room.inventory.last_drop.get("sucked", []).has(_ctx["it"].instance_id)})
	return steps




## 끌기 좌표: key (ctx 의 점) 또는 from→to 보간 (t). 실행 시점에 풀어서 쓴다
## 캡처 (CAP_DIR 가 있을 때만): 지정한 확인 단계가 통과한 순간의 화면을 저장한다
const CAP_IDS := {
	"p03-b": "cap_normal_delivery", "p04-b": "cap_urgent_success", "p04f-b": "cap_urgent_fail",
	"P05-a": "cap_reject_spit", "P06-c": "cap_portal_scatter", "P07-d": "cap_village_sale",
	"P08-b": "cap_six_shelves", "P09-c": "cap_village_end",
	"H01": "h01_default", "H02": "h02_normal_request", "H03": "h03_urgent_request", "H05": "h05_village",
	"H07-floor": "h07_drop_under_skillbar", "I06-drop": "i06_drop_in_hud_area", "H10": "h10_portal_open_with_request",
	"H09-s1": "h09_shelf1_top", "H09-s2": "h09_shelf2_top", "H09-s3": "h09_shelf3_top",
	"H13": "h13_urgent_portal_combo", "H08": "h08_bag_open", "H07": "h07_all_skills_unlocked",
	"I06-icon": "i06_drop_under_skill_icons", "I06-pick": "i06_picked_under_skill_icons", "H05v": "h05_village_open", "H04": "h04_sleep"}


func _maybe_cap(id: String, ok: bool) -> void:
	var dir := OS.get_environment("CAP_DIR")
	if dir == "" or not ok or not CAP_IDS.has(id):
		return
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, CAP_IDS[id]])


func _resolve(step: Dictionary) -> Vector2:
	if step.has("t"):
		return _ctx[step["key"]].lerp(_ctx[step["to"]], step["t"])
	if step.has("key"):
		return _ctx[step["key"]]
	if step.has("screen"):
		return step["screen"]
	return step["pos"]


func _im():
	return root.get_node("ItemManager")


func _dm():
	return root.get_node("DungeonManager")


## 끌기용 버튼 입력: Input 싱글턴으로 보내 버튼 상태도 함께 갱신한다 (드래그 시작 판정)
## 창 픽셀 축척: Input.parse_input_event 의 마우스 좌표는 창 픽셀이라, 뷰포트 좌표에 창/뷰포트 비율을 곱한다
func _k() -> Vector2:
	return Vector2(DisplayServer.window_get_size()) / root.get_visible_rect().size


func _press(vp: Vector2, down: bool) -> void:
	var vpt := root.get_viewport()
	vpt.warp_mouse(vp - _off)
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	ev.pressed = down
	ev.position = vp * _k()
	ev.global_position = vp * _k()
	_last_vp = vp
	Input.parse_input_event(ev)


## R04 이동 · 대시 · 충돌 (150% 맵, 실제 이동 키 · 대시 키 · E 줍기 입력)
## 판정: 경계 밖으로 나가지 않음 (벽 여유 m), 벽에 막힌 뒤 반대로 즉시 빠져나옴 (고착 없음)
func _r04() -> Array:
	var steps := []
	var room := WorldView.room()
	var m := 4.0
	steps += _r04_wall("R04-L", Vector2(60, 200), ["move_left"], 180, ["move_right"], room, m)
	steps += _r04_wall("R04-R", Vector2(760, 200), ["move_right"], 180, ["move_left"], room, m)
	steps += _r04_wall("R04-T", Vector2(400, 40), ["move_up"], 180, ["move_down"], room, m)
	steps += _r04_wall("R04-B", Vector2(400, room.end.y - 40), ["move_down"], 180, ["move_up"], room, m)
	steps += _r04_wall("R04-TL", Vector2(60, 60), ["move_left", "move_up"], 180, ["move_right", "move_down"], room, m)
	steps += _r04_wall("R04-BR", Vector2(760, room.end.y - 33), ["move_right", "move_down"], 180, ["move_left", "move_up"], room, m)
	steps += _r04_shelf(room, m)
	steps += _r04_dash(room, m)
	steps += _r04_portal(m)
	steps += _r04_item_wall(room, m)
	return steps


func _r04_wall(id: String, start: Vector2, acts: Array, frames: int, rev: Array, room: Rect2, m: float) -> Array:
	var s := []
	s.append({"op": "place", "pos": start})
	s.append({"op": "press", "actions": acts, "frames": frames})
	s.append({"op": "call", "fn": func(): _ctx[id + "e"] = _room.player.position})
	s.append({"op": "check", "id": id + "-a", "msg": "벽 방향으로 계속 밀어도 경계 밖으로 나가지 않음",
		"fn": func(): return room.grow(m).has_point(_ctx[id + "e"]) and _ctx[id + "e"].distance_to(start) >= 20.0})
	s.append({"op": "press", "actions": rev, "frames": 40})
	s.append({"op": "call", "fn": func(): _ctx[id + "r"] = _room.player.position})
	s.append({"op": "check", "id": id + "-b", "msg": "반대 방향으로 즉시 빠져나옴 (고착 없음)",
		"fn": func(): return _ctx[id + "e"].distance_to(_ctx[id + "r"]) >= 10.0})
	return s


func _r04_shelf(room: Rect2, m: float) -> Array:
	var s := []
	s.append({"op": "setup", "fn": func():
		var b: Rect2 = _room.shelves[0].bounds()
		_ctx["sb"] = b
		_room.player.position = Vector2(b.get_center().x, b.end.y + 24)})
	s.append({"op": "press", "actions": ["move_up"], "frames": 120})
	s.append({"op": "call", "fn": func(): _ctx["se"] = _room.player.position})
	s.append({"op": "check", "id": "R04-S1", "msg": "선반 아래에서 위로 밀어도 선반 안으로 들어가지 않음",
		"fn": func(): return not _ctx["sb"].has_point(_ctx["se"]) and _ctx["se"].y >= _ctx["sb"].end.y - 2.0})
	s.append({"op": "press", "actions": ["move_down"], "frames": 40})
	s.append({"op": "call", "fn": func(): _ctx["sr"] = _room.player.position})
	s.append({"op": "check", "id": "R04-S2", "msg": "선반에서 떨어져 나올 수 있음 (고착 없음)",
		"fn": func(): return _ctx["se"].distance_to(_ctx["sr"]) >= 10.0})
	return s


func _r04_dash(room: Rect2, m: float) -> Array:
	var s := []
	# 대시 스킬 해금은 상태 강제 (MetaService.levels). 실제 입력은 이동 · 대시 키
	s.append({"op": "setup", "fn": func():
		root.get_node("MetaService").levels["dash"] = 1  # 자동 로드는 파싱 시점에 이름으로 쓰지 않는다
		_room.player.position = Vector2(200, 250)})
	s.append({"op": "press", "actions": ["move_right"], "frames": 10})
	s.append({"op": "call", "fn": func(): _ctx["d0"] = _room.player.position})
	s.append({"op": "press", "action": "dash", "frames": 2})
	s.append({"op": "until", "id": "R04-D0", "ms": 3000, "msg": "대시가 끝날 때까지 대기 (대시 쿨다운 시작 후 대시 상태 해제)",
		"fn": func(): return _room.player.dash_wait() > 0.0 and _room.player._dash_left <= 0.0})
	s.append({"op": "call", "fn": func(): _ctx["d1"] = _room.player.position})
	s.append({"op": "check", "id": "R04-D1", "msg": "대시가 실제로 이동시킴 (30px 이상)",
		"fn": func(): return _ctx["d1"].x - _ctx["d0"].x >= 30.0})
	s.append({"op": "setup", "fn": func(): _room.player.position = Vector2(700, 200)})
	s.append({"op": "press", "actions": ["move_right"], "frames": 10})
	s.append({"op": "press", "action": "dash", "frames": 2})
	s.append({"op": "until", "id": "R04-D2w", "ms": 3000, "msg": "대시 대기",
		"fn": func(): return _room.player.dash_wait() > 0.0 and _room.player._dash_left <= 0.0})
	s.append({"op": "call", "fn": func(): _ctx["d2"] = _room.player.position})
	s.append({"op": "check", "id": "R04-D2", "msg": "벽 쪽으로 대시해도 경계 밖으로 나가지 않음",
		"fn": func(): return room.grow(m).has_point(_ctx["d2"])})
	return s


func _r04_portal(m: float) -> Array:
	var z := WorldView.delivery_zone()
	var s := []
	s.append({"op": "place", "pos": Vector2(z.position.x - 40, z.get_center().y)})
	s.append({"op": "press", "actions": ["move_right"], "frames": 90})
	s.append({"op": "call", "fn": func(): _ctx["pz"] = _room.player.position})
	s.append({"op": "check", "id": "R04-P1", "msg": "포탈 구역 (전달 구역) 을 통과해 들어감 (막힘 · 고착 없음)",
		"fn": func(): return _ctx["pz"].x > z.position.x + 20.0})
	return s


func _r04_item_wall(room: Rect2, m: float) -> Array:
	var s := []
	s.append({"op": "setup", "fn": func():
		var it = _room.add_item(load("res://data/items/wooden_sword.tres"), Vector2(room.position.x + 20, 200))
		_ctx["it"] = it
		_room.player.position = Vector2(room.position.x + 70, 200)})
	s.append({"op": "press", "actions": ["move_left"], "frames": 40})
	s.append({"op": "check", "id": "R04-I0", "msg": "벽 쪽 아이템 위치가 바닥 안에 있음",
		"fn": func(): return room.grow(m).has_point(_ctx["it"].world_position)})
	s.append({"op": "call", "fn": func(): print("R04-DIAG player=%s item=%s dist=%s" % [_room.player.position, _ctx["it"].world_position, _room.player.position.distance_to(_ctx["it"].world_position)])})
	s.append({"op": "press", "action": "interact", "frames": 2})
	s.append({"op": "until", "id": "R04-I1", "ms": 3000, "msg": "벽 쪽 아이템을 E 로 줍는다",
		"fn": func(): return _im().carried_ids.has(_ctx["it"].instance_id)})
	return s


## 자동 줍기 확인 (R02 진단): 바닥 아이템 3개, 자동 줍기 키 한 번
func _r02a() -> Array:
	var steps := []
	steps.append({"op": "setup", "fn": func():
		root.get_node("MetaService").levels["auto_pick"] = 1
		_ctx["ids"] = []
		for i in range(3):
			var it = _room.add_item(load("res://data/items/wooden_sword.tres"), Vector2(200 + 30 * i, 200))
			_ctx["ids"].append(it)
		_room.player.position = Vector2(230, 260)})
	steps.append({"op": "setup", "fn": func(): print("R02A-PRE carried=%d floor=%d states=%s room=%s" % [_im().carried_ids.size(), _dm().floor_count(), str(_ctx["ids"].map(func(x): return x.state)), str(_im().has_room())])})
	steps.append({"op": "press", "action": "auto_pick", "frames": 2})
	steps.append({"op": "setup", "fn": func(): print("R02A-POST carried=%d floor=%d states=%s cd=%s" % [_im().carried_ids.size(), _dm().floor_count(), str(_ctx["ids"].map(func(x): return x.state)), str(_room._auto_cd)])})
	steps.append({"op": "check", "id": "R02A-1", "msg": "auto_pick picks floor items", "fn": func(): return _im().carried_ids.size() > 0})
	return steps


## R02 본편 진행: 던전 1 시작 → 전투 (시간 진행) · 입고 · 자동 줍기 · 자동 정리 · 요청 전달 (드래그) → 던전 끝 → 수면 → 마을 판매 → 던전 2 시작
## 입력: 이동 · 자동 줍기 · 자동 정리 · 가방 열기 · 마을 판매 끝내기 (Enter) 는 키, 요청 전달은 마우스 드래그 (실제 입력 이벤트)
## 상태 강제: 자동 줍기 · 자동 정리 스킬 해금 (MetaService.levels). 그 밖의 진행 (전투 · 입고 · 수면 · 판매) 은 게임 자체 흐름
func _r02() -> Array:
	var steps := []
	steps.append({"op": "setup", "fn": func():
		var ms = root.get_node("MetaService")
		ms.levels["auto_pick"] = 1
		ms.levels["auto_sort"] = 1
		var b := {"f": 0, "rel": [], "rel_at": 0, "last": -1, "states": [], "intake": 0, "results": [],
			"village_seen": false, "village_f": 0, "village_key": false, "drag": null, "drag_n": 0, "delivered": 0, "log": []}
		_ctx["b"] = b
		_dm().quest_result.connect(func(r: Dictionary) -> void: b["results"].append(str(r.get("result", ""))))
		_dm().intake_ready.connect(func(c: int, _k: Array) -> void: b["intake"] += c)})
	steps.append({"op": "until", "id": "R02-RUN", "ms": 1500000, "msg": "던전 1 전투 → 요청 → 수면 → 마을 판매 → 던전 2 전투 진입 (실제 입력)",
		"fn": func(): return _r02_tick(_ctx["b"])})
	steps.append({"op": "check", "id": "R02-1", "msg": "전투로 입고가 발생했다",
		"fn": func(): return int(_ctx["b"]["intake"]) >= 1})
	steps.append({"op": "check", "id": "R02-2", "msg": "요청이 실제 전달로 성공했다",
		"fn": func(): return _ctx["b"]["results"].has("success")})
	steps.append({"op": "check", "id": "R02-3", "msg": "수면 (휴식) 상태에 들어갔다",
		"fn": func(): return _ctx["b"]["states"].has(_ds("SLEEP"))})
	steps.append({"op": "check", "id": "R02-4", "msg": "마을 판매가 열렸다",
		"fn": func(): return bool(_ctx["b"]["village_seen"])})
	steps.append({"op": "check", "id": "R02-5", "msg": "마을 판매 후 던전 2 가 시작됐다 (진행 불능 없음)",
		"fn": func(): return _dm().flow.dungeon_no >= 2 and _dm().flow.state == _ds("IN_BATTLE")})
	steps.append({"op": "check", "id": "R02-6", "msg": "게임오버 없이 진행",
		"fn": func(): return _dm().flow.state != _ds("GAME_OVER")})
	return steps


## 한 프레임 진행. true 를 돌려주면 R02 종료 (정상 완료)
## 사람 플레이 흉내: 바닥 아이템으로 걸어가 E 로 줍고, 자동 정리로 가방을 비우고, 요청에 필요한 물건만 포탈로 끌어 넣는다
func _r02_tick(b: Dictionary) -> bool:
	b["f"] += 1
	if not b["rel"].is_empty() and b["f"] >= b["rel_at"]:
		for a in b["rel"]:
			Input.action_release(a)
		b["rel"] = []
	var ui = _dui()
	if ui == null:
		return false
	var flow = _dm().flow
	var st: int = flow.state
	if st != b["last"]:
		b["last"] = st
		b["states"].append(st)
		print("R02-EV f=%d state=%d dungeon=%d battles=%d/%d" % [b["f"], st, flow.dungeon_no, flow.battle_index, flow.battle_total])
	# 던전 끝 증강 제안: 창이 열리면 게임 트리가 멈춰 수면이 흐르지 않는다. 실제 Enter 키로 선택
	if load("res://scripts/ui/growth_ui.gd").any_open and b["f"] % 60 == 0:
		_r02_enter(b)
	if b["f"] % 240 == 0:
		var cnt := {}
		for it in _im().items.values():
			cnt[it.state] = int(cnt.get(it.state, 0)) + 1
		var kinds := []
		for id in _im().carried_ids:
			kinds.append("%s/want=%s" % [_im().items[id].data.item_id, _dui().wants_for_quest(_im().items[id])])
		print("R02-FLOOR f=%d state=%d floor=%d carried=%d kinds=%s quest=%s results=%s delivered=%d states=%s sort_cd=%.1f cap=%d open=%s" % [b["f"], st, _dm().floor_count(), _im().carried_ids.size(), kinds, _dm().quests.is_active(), b["results"], b["delivered"], cnt, _room._sort_cd, _im().capacity(), _room.inventory_open()])
	if ui._village_active:
		_r02_move(b, [])
		if not b["village_seen"]:
			b["village_seen"] = true
			b["village_f"] = b["f"]
		if not b["village_key"] and b["f"] - b["village_f"] > 120:
			_r02_key(b, "village_skip")  # Enter: 지금까지 넣은 것만 팔고 마을 판매 끝내기
			b["village_key"] = true
		return false
	var room = _room
	var zone := WorldView.delivery_zone()
	# 요청에 필요한 물건이 가방에 있으면 포탈 구역으로 가서 가방을 열고 끌어 넣는다 (P03 과 같은 순서: 구역에서 가방 열기)
	var need_ids: Array = []
	if _dm().quests.is_active():
		for id in _im().carried_ids:
			if ui.wants_for_quest(_im().items[id]):
				need_ids.append(id)
	if not need_ids.is_empty():
		var goal: Vector2 = zone.get_center()
		var to: Vector2 = goal - room.player.position
		if room.inventory_open():
			_r02_move(b, [])
			if b["drag"] == null:
				var id = need_ids[0]
				var from: Vector2 = _bag_slot_center_of(id)
				if from.x >= 0:
					b["drag"] = {"from": from, "to": room.inventory._zone_drop.get_global_rect().get_center(), "i": 0}
		elif to.length() > 14.0:
			_r02_move(b, _r02_dirs(to))
		else:
			_r02_move(b, [])
			if b["f"] % 30 == 0:
				_r02_key(b, "open_shelf")
	elif room.inventory_open():
		_r02_move(b, [])
		# 선반 창 (E 로 연 것): 가방 물건을 선반 칸으로 끌어 넣는다. 칸이 없으면 닫는다
		var drops: Array = room.inventory._shelf_drops()
		if not _im().carried_ids.is_empty() and not drops.is_empty() and b["drag"] == null:
			var from: Vector2 = _bag_slot_center_of(_im().carried_ids[0])
			if from.x >= 0:
				b["drag"] = {"from": from, "to": drops[0].get_global_rect().get_center(), "i": 0, "store": true}
		elif b["f"] % 30 == 0:
			_r02_key(b, "open_shelf")  # 할 일이 없으면 창을 닫는다 (열려 있으면 이동이 잠긴다)
	elif not _im().carried_ids.is_empty() and not _im().has_room():
		# 가방이 가득 찼다: 가장 가까운 선반 앞으로 가서 E 로 선반 창을 연다 (사람이 선반에 넣는 순서)
		var shelf = null
		var sbest := 1e9
		for sh in room.shelves:
			var dd: float = room.player.position.distance_to(sh.bounds().get_center())
			if dd < sbest:
				sbest = dd
				shelf = sh
		var sb: Rect2 = shelf.bounds()
		var stand := Vector2(sb.get_center().x, sb.end.y + 14.0)
		var to3: Vector2 = stand - room.player.position
		if to3.length() > 10.0:
			_r02_move(b, _r02_dirs(to3))
		else:
			_r02_move(b, [])
			if b["f"] % 30 == 0:
				_r02_key(b, "open_shelf")  # 선반 앞에서 E (창 토글): 가까우면 선반 모드로 연다
	else:
		# 바닥 줍기: 가장 가까운 바닥 아이템으로 걸어가 E
		var target = null
		var best := 1e9
		for it in _im().items.values():
			if it.state == ItemInstance.State.INCOMING and it.data.item_id != ScrollEffects.SCROLL_ITEM_ID:
				var d: float = room.player.position.distance_to(it.world_position)
				if d < best:
					best = d
					target = it
		if target != null and _im().has_room():
			var to2: Vector2 = target.world_position - room.player.position
			if to2.length() <= 14.0:
				_r02_move(b, [])
				if b["f"] % 12 == 0:
					_r02_key(b, "interact")
			else:
				_r02_move(b, _r02_dirs(to2))
		else:
			_r02_move(b, [])
	# 자동 정리: 가방을 선반으로 (쿨다운이 있어 주기적으로 누른다). 요청 물건은 가방에 남는다
	if not _im().carried_ids.is_empty() and b["f"] % 30 == 0 and not room.inventory_open():
		_r02_key(b, "auto_sort")
	if b["drag"] != null:
		var d: Dictionary = b["drag"]
		if d["i"] == 0:
			_press(d["from"], true)
		elif d["i"] <= 8:
			_motion(d["from"].lerp(d["to"], float(d["i"]) / 8.0))
		else:
			_press(d["to"], false)
			b["drag"] = null
			b["delivered"] += 1
			return false
		d["i"] += 1
	return false


func _r02_dirs(to: Vector2) -> Array:
	var want: Array = []
	if to.x > 3.0:
		want.append("move_right")
	elif to.x < -3.0:
		want.append("move_left")
	if to.y > 3.0:
		want.append("move_down")
	elif to.y < -3.0:
		want.append("move_up")
	return want


## 이동 키를 원하는 조합으로 맞춘다 (바뀐 키만 누르고 뗀다)
func _r02_move(b: Dictionary, want: Array) -> void:
	var held: Array = b.get("held", [])
	for a in held:
		if not want.has(a):
			Input.action_release(a)
	for a in want:
		if not held.has(a):
			Input.action_press(a)
	b["held"] = want


## 증강 창 키 입력: Enter (선택) 를 실제 키 이벤트로 보낸다
func _r02_enter(b: Dictionary) -> void:
	var ev := InputEventKey.new()
	ev.keycode = KEY_ENTER
	ev.physical_keycode = KEY_ENTER
	ev.pressed = true
	Input.parse_input_event(ev)
	var up := InputEventKey.new()
	up.keycode = KEY_ENTER
	up.physical_keycode = KEY_ENTER
	up.pressed = false
	Input.parse_input_event(up)
	b["enter"] = int(b.get("enter", 0)) + 1


func _r02_key(b: Dictionary, action: String) -> void:
	Input.action_press(action)
	b["rel"].append(action)
	b["rel_at"] = b["f"] + 2


func _p02_multi() -> Array:
	# P02 다중 전달: 칸 두 개를 클릭으로 고르고, 고른 칸 하나를 끌면 고른 것 전부가 포탈로 간다
	var steps := []
	steps.append({"op": "warp", "pos": Vector2(500, 400)})
	steps.append({"op": "calib", "pos": Vector2(500, 400)})
	var zone := WorldView.delivery_zone()
	var spot := Vector2(600, 330)
	steps.append({"op": "setup", "fn": func():
		var a = _room.add_item(load("res://data/items/wooden_sword.tres"), spot)
		_im().try_pick_up(a, a.world_position)
		var b = _room.add_item(load("res://data/items/wooden_sword.tres"), spot)
		_im().try_pick_up(b, b.world_position)
		_ctx["a"] = a
		_ctx["b"] = b
		_room.player.position = spot})
	steps.append({"op": "check", "id": "P02-m0", "msg": "two swords carried before the multi drag",
		"fn": func(): return _im().carried_ids.size() == 2})
	steps.append({"op": "setup", "fn": func():
		_dm().spawn_quest_now({"quantity": 2, "line_max": 2, "time_limit": 99.0, "sp": 1, "fixed_lines": [{"item_kind": "wooden_sword", "required": 2}]})
		_room.player.position = zone.get_center()})
	steps.append({"op": "press", "action": "open_shelf"})
	steps.append({"op": "setup", "fn": func():
		_ctx["s0"] = _room.inventory.bag_slot(0).get_global_rect().get_center()
		_ctx["s1"] = _room.inventory.bag_slot(1).get_global_rect().get_center()
		_ctx["to"] = _room.inventory._zone_drop.get_global_rect().get_center()})
	steps.append({"op": "click", "key": "s0"})
	steps.append({"op": "click", "key": "s1"})
	steps.append({"op": "check", "id": "P02-m1", "msg": "both bag slots are selected",
		"fn": func(): return _room.inventory.selected_ids().size() == 2})
	steps.append({"op": "mdown", "key": "s0"})
	for i in range(1, 9):
		steps.append({"op": "mmove", "key": "s0", "to": "to", "t": i / 8.0})
	steps.append({"op": "mup", "key": "to"})
	steps.append({"op": "check", "id": "P02-m2", "msg": "multi drag moved both swords into the portal",
		"fn": func(): return int(_room.inventory.last_drop.get("moved", 0)) == 2 and _room.inventory.last_drop.get("sucked", []).size() == 2})
	steps.append({"op": "check", "id": "P02-m3", "msg": "bag is empty after the multi drag",
		"fn": func(): return _im().carried_ids.is_empty()})
	return steps


## 칸 · 아이템 헬퍼 -------------------------------------------------------
func _bag_slot_center_of(id: int) -> Vector2:
	var inv = _room.inventory
	for i in range(6):
		var s = inv.bag_slot(i)
		if s != null and s.item_id == id:
			return s.get_global_rect().get_center()
	return Vector2(-1, -1)


func _drag_steps(from_key: String, to_key: String) -> Array:
	var out := [{"op": "mdown", "key": from_key}]
	for i in range(1, 9):
		out.append({"op": "mmove", "key": from_key, "to": to_key, "t": i / 8.0})
	out.append({"op": "mup", "key": to_key})
	return out


## 요청 하나를 열고 (일반 · 긴급), 검을 보자기에서 포탈로 끌어 요청을 끝낸다
func _quest_case(prefix: String, alarm: bool, limit: float, deliver: bool) -> Array:
	var steps := []
	steps.append({"op": "warp", "pos": Vector2(500, 400)})
	steps.append({"op": "calib", "pos": Vector2(500, 400)})
	var zone := WorldView.delivery_zone()
	var spot := Vector2(600, 330)
	steps.append({"op": "setup", "fn": func():
		_dm().quest_result.connect(func(r: Dictionary) -> void: _ctx["res"] = r)
		_ctx["sword"] = _room.add_item(load("res://data/items/wooden_sword.tres"), spot)
		_im().try_pick_up(_ctx["sword"], _ctx["sword"].world_position)
		_dm().spawn_quest_now({"quantity": 1, "line_max": 1, "time_limit": limit, "sp": 1, "alarm": alarm, "fixed_lines": [{"item_kind": "wooden_sword", "required": 1}]})
		_room.player.position = zone.get_center()})
	steps.append({"op": "check", "id": prefix + "-a", "msg": "request opened (alarm=%s, limit=%s)" % [alarm, limit],
		"fn": func(): return _dm().quests.is_active() and _dm().quests.alarm_active() == alarm})
	steps.append({"op": "press", "action": "open_shelf"})
	steps.append({"op": "setup", "fn": func():
		_ctx["from"] = _bag_slot_center_of(_ctx["sword"].instance_id)
		_ctx["to"] = _room.inventory._zone_drop.get_global_rect().get_center()})
	if deliver:
		steps.append({"op": "setup", "fn": func(): pass})
		steps.append({"op": "setup", "fn": func(): pass})
		steps += _drag_steps("from", "to")
		steps.append({"op": "until", "id": prefix + "-b", "ms": 4000, "msg": "request completes with success",
			"fn": func(): return _ctx.has("res") and _ctx["res"].get("result", "") == "success"})
		steps.append({"op": "check", "id": prefix + "-c", "msg": "request is closed after success",
			"fn": func(): return not _dm().quests.is_active()})
	else:
		# 전달하지 않고 시간이 다 갈 때까지 기다린다 (긴급 요청 실패)
		steps.append({"op": "until", "id": prefix + "-b", "ms": 15000, "msg": "urgent request fails when time runs out",
			"fn": func(): return _ctx.has("res") and _ctx["res"].get("result", "") == "failed"})
	return steps


## P05 거부 · 반환: 요청에 필요 없는 달걀을 포탈에 놓으면 포탈이 뱉어내고, 요청은 그대로 진행된다
func _p05() -> Array:
	var steps := []
	steps.append({"op": "warp", "pos": Vector2(500, 400)})
	steps.append({"op": "calib", "pos": Vector2(500, 400)})
	var zone := WorldView.delivery_zone()
	var spot := Vector2(600, 330)
	steps.append({"op": "setup", "fn": func():
		_dm().quest_result.connect(func(r: Dictionary) -> void: _ctx["res"] = r)
		_ctx["egg"] = _room.add_item(load("res://data/items/herb.tres"), spot)
		_im().try_pick_up(_ctx["egg"], _ctx["egg"].world_position)
		_dm().spawn_quest_now({"quantity": 1, "line_max": 1, "time_limit": 99.0, "sp": 1, "alarm": false, "fixed_lines": [{"item_kind": "wooden_sword", "required": 1}]})
		_room.player.position = zone.get_center()})
	steps.append({"op": "press", "action": "open_shelf"})
	steps.append({"op": "setup", "fn": func():
		_ctx["from"] = _bag_slot_center_of(_ctx["egg"].instance_id)
		_ctx["to"] = _room.inventory._zone_drop.get_global_rect().get_center()})
	steps += _drag_steps("from", "to")
	steps.append({"op": "check", "id": "P05-a", "msg": "egg (not needed) is spat back, not absorbed",
		"fn": func(): return _room.inventory.last_drop.get("spat", []).size() == 1 and not _room.inventory.last_drop.get("sucked", []).has(_ctx["egg"].instance_id)})
	steps.append({"op": "check", "id": "P05-b", "msg": "egg left the bag and is on the floor (INCOMING)",
		"fn": func(): return not _im().carried_ids.has(_ctx["egg"].instance_id) and _ctx["egg"].state == ItemInstance.State.INCOMING})
	steps.append({"op": "check", "id": "P05-c", "msg": "egg is not counted in the portal",
		"fn": func(): return not _dm().delivery.items.has(_ctx["egg"])})
	steps.append({"op": "check", "id": "P05-d", "msg": "spat egg lands inside the floor and outside the portal (%s)" % "bounds check",
		"fn": func():
			var p: Vector2 = _ctx["egg"].world_position
			return WorldView.room().has_point(p) and not WorldView.delivery_zone().has_point(p)})
	steps.append({"op": "check", "id": "P05-e", "msg": "request is still active (rejection does not fail it)",
		"fn": func(): return _dm().quests.is_active()})
	return steps


## 요청 전환 (P06): 검 2개 요청에 1개만 넣고 시간이 다 가면, 포탈에 남은 검은 바닥으로 흩어지고 다음 요청이 정상으로 열린다
func _p06() -> Array:
	var steps := []
	steps.append({"op": "warp", "pos": Vector2(500, 400)})
	steps.append({"op": "calib", "pos": Vector2(500, 400)})
	var zone := WorldView.delivery_zone()
	var spot := Vector2(600, 330)
	steps.append({"op": "setup", "fn": func():
		_ctx["results"] = []
		_dm().quest_result.connect(func(r: Dictionary) -> void: _ctx["results"].append(r))
		_ctx["s1"] = _room.add_item(load("res://data/items/wooden_sword.tres"), spot)
		_ctx["s2"] = _room.add_item(load("res://data/items/wooden_sword.tres"), spot)
		_im().try_pick_up(_ctx["s1"], _ctx["s1"].world_position)
		_im().try_pick_up(_ctx["s2"], _ctx["s2"].world_position)
		_dm().spawn_quest_now({"quantity": 2, "line_max": 2, "time_limit": 12.0, "sp": 1, "alarm": true, "fixed_lines": [{"item_kind": "wooden_sword", "required": 2}]})
		_room.player.position = zone.get_center()})
	steps.append({"op": "press", "action": "open_shelf"})
	steps.append({"op": "setup", "fn": func():
		_ctx["from1"] = _bag_slot_center_of(_ctx["s1"].instance_id)
		_ctx["to"] = _room.inventory._zone_drop.get_global_rect().get_center()})
	steps += _drag_steps("from1", "to")
	steps.append({"op": "check", "id": "P06-a", "msg": "first sword waits in the portal (partial delivery)",
		"fn": func(): return _dm().delivery.items.has(_ctx["s1"])})
	steps.append({"op": "until", "id": "P06-b", "ms": 15000, "msg": "unfinished request ends with failure (time up)",
		"fn": func(): return _ctx["results"].any(func(r): return r.get("result", "") == "failed")})
	steps.append({"op": "check", "id": "P06-d", "msg": "request is closed after failure",
		"fn": func(): return not _dm().quests.is_active()})
	# 다음 요청: 검 1개 요청을 새로 열고, 남은 검 (s2) 을 끌어 성공시킨다
	steps.append({"op": "setup", "fn": func():
		_dm().spawn_quest_now({"quantity": 1, "line_max": 1, "time_limit": 99.0, "sp": 1, "alarm": false, "fixed_lines": [{"item_kind": "wooden_sword", "required": 1}]})
		_room.player.position = zone.get_center()})
	steps.append({"op": "check", "id": "P06-e", "msg": "next request opens after the failed one",
		"fn": func(): return _dm().quests.is_active()})
	steps.append({"op": "check", "id": "P06-c", "msg": "at the next request start the portal sword is scattered to the floor",
		"fn": func(): return not _dm().delivery.items.has(_ctx["s1"]) and _ctx["s1"].state == ItemInstance.State.INCOMING})
	steps.append({"op": "setup", "fn": func():
		_ctx["from2"] = _bag_slot_center_of(_ctx["s2"].instance_id)})
	steps += _drag_steps("from2", "to")
	steps.append({"op": "until", "id": "P06-f", "ms": 4000, "msg": "next request completes with success",
		"fn": func(): return _ctx["results"].any(func(r): return r.get("result", "") == "success")})
	return steps


## 마을 판매 (P07): 마을이 열리면 목록 (무기 1 초과분) 만 팔리고, 목록에 없는 것은 맵으로 던져지며, 목록이 비면 마을이 끝나 포탈이 닫힌다
func _p07() -> Array:
	var steps := []
	steps.append({"op": "warp", "pos": Vector2(500, 400)})
	steps.append({"op": "calib", "pos": Vector2(500, 400)})
	var zone := WorldView.delivery_zone()
	var spot := Vector2(600, 330)
	steps.append({"op": "setup", "fn": func():
		_ctx["keep"] = _room.add_item(load("res://data/items/wooden_sword.tres"), spot)
		_ctx["sell"] = _room.add_item(load("res://data/items/iron_sword.tres"), spot)
		_ctx["junk"] = _room.add_item(load("res://data/items/herb.tres"), spot)
		_im().try_pick_up(_ctx["keep"], _ctx["keep"].world_position)
		_im().try_pick_up(_ctx["sell"], _ctx["sell"].world_position)
		_im().try_pick_up(_ctx["junk"], _ctx["junk"].world_position)
		_room.player.position = zone.get_center()
		_dm().village_visit_ready.emit()})
	steps.append({"op": "until", "id": "P07-a", "ms": 8000, "msg": "village opens in SELL state with a weapon line",
		"fn": func():
			if _dui() == null or _dui().village == null:
				return false
			_dui().village.time_left = 9999.0  # 하네스 단계가 길어 시간이 끝나지 않게 연장 (규칙 값은 그대로)
			return _dui().village.state == _vs("SELL") and _dui().village.sell_list.get("무기", 0) >= 1})
	steps.append({"op": "press", "action": "open_shelf"})
	steps.append({"op": "setup", "fn": func():
		_ctx["fromj"] = _bag_slot_center_of(_ctx["junk"].instance_id)
		_ctx["froms"] = _bag_slot_center_of(_ctx["sell"].instance_id)
		_ctx["to"] = _room.inventory._zone_drop.get_global_rect().get_center()})
	steps += _drag_steps("fromj", "to")
	steps.append({"op": "check", "id": "P07-b", "msg": "unlisted egg is thrown to the map, not sold",
		"fn": func(): return _ctx["junk"].state == ItemInstance.State.INCOMING and _dui().village.sold == 0})
	steps.append({"op": "check", "id": "P07-c", "msg": "village is still open while the weapon line remains",
		"fn": func(): return _dui().village.state == _vs("SELL")})
	steps += _drag_steps("froms", "to")
	steps.append({"op": "check", "id": "P07-d", "msg": "listed dagger is sold (sold=1, item SOLD)",
		"fn": func(): return _dui().village.sold == 1 and _ctx["sell"].state == ItemInstance.State.SOLD})
	steps.append({"op": "call", "fn": func():
		var vr = load("res://scripts/village/village_rules.gd")
		var v = _dui().village
		var ids: Array = []
		var need: Dictionary = v.sell_list.duplicate()
		for id in _im().carried_ids:
			var it = _im().items[id]
			var cat = vr.sell_key(v.config, it)
			if int(need.get(cat, 0)) > 0:
				need[cat] = int(need[cat]) - 1
				ids.append(id)
		_ctx["rest"] = ids.size()
		_ctx["want"] = 1 + ids.size()
		_dui().deliver_ids(ids)})
	steps.append({"op": "call", "fn": func():
		_ctx["fin"] = false
		_dui().village.sell_finished.connect(func(_r): _ctx["fin"] = true)
		_dui()._village_end_btn.pressed.emit()})
	steps.append({"op": "until", "id": "P07-e", "ms": 4000, "msg": "village ends via the end button handler (signal call, see report)",
		"fn": func(): return _ctx["fin"]})
	steps.append({"op": "check", "id": "P07-e2", "msg": "remaining listed items were sold through the portal",
		"fn": func(): return _ctx["rest"] >= 1 and _dui().village.sold >= 2})

	steps.append({"op": "check", "id": "P07-f", "msg": "portal is closed after the village ends (zone_open false)",
		"fn": func(): return not _dui().zone_open()})
	steps.append({"op": "check", "id": "P07-g", "msg": "village sold exactly the listed count (no more)",
		"fn": func(): return _dui().village.sold == _ctx["want"]})
	return steps


## 최대 선반 6개 (P08): 6개까지 늘어나고, 선반마다 앞에서 E 로 그 선반이 열리며, 바닥 검 1개를 가방에 넣어 포탈에 전달한다
func _p08() -> Array:
	var steps := []
	steps.append({"op": "warp", "pos": Vector2(500, 400)})
	steps.append({"op": "calib", "pos": Vector2(500, 400)})
	steps.append({"op": "setup", "fn": func():
		while _room.shelves.size() < 6:
			_room.add_shelf()})
	steps.append({"op": "check", "id": "P08-a", "msg": "six shelves exist (maximum)",
		"fn": func(): return _room.shelves.size() == 6})
	for i in range(6):
		var pos: Vector2 = WorldView.shelf_positions()[i] + Vector2(0, 70)
		steps.append({"op": "place", "pos": pos})
		steps.append({"op": "press", "action": "open_shelf"})
		steps.append({"op": "check", "id": "P08-s%d" % (i + 1), "msg": "E at shelf %d opens that shelf" % (i + 1),
			"fn": func(): return _room.inventory_open() and _room.shelf == _room.shelves[i]})
		steps.append({"op": "press", "action": "open_shelf"})
	steps.append({"op": "check", "id": "P08-b", "msg": "all six shelves are distinct objects",
		"fn": func():
			var uniq := {}
			for sh in _room.shelves:
				uniq[sh.get_instance_id()] = true
			return uniq.size() == 6})
	# 전달: 검 요청을 열고 가방의 검을 포탈로 끌어 놓는다
	steps.append({"op": "setup", "fn": func():
		_ctx["results"] = []
		_dm().quest_result.connect(func(r: Dictionary) -> void: _ctx["results"].append(r))
		_ctx["sw"] = _room.add_item(load("res://data/items/wooden_sword.tres"), Vector2(600, 330))
		_im().try_pick_up(_ctx["sw"], _ctx["sw"].world_position)
		_dm().spawn_quest_now({"quantity": 1, "line_max": 1, "time_limit": 60.0, "sp": 1, "alarm": false, "fixed_lines": [{"item_kind": "wooden_sword", "required": 1}]})
		_room.player.position = WorldView.delivery_zone().get_center()})
	steps.append({"op": "press", "action": "open_shelf"})
	steps.append({"op": "setup", "fn": func():
		_ctx["from"] = _bag_slot_center_of(_ctx["sw"].instance_id)
		_ctx["to"] = _room.inventory._zone_drop.get_global_rect().get_center()})
	steps += _drag_steps("from", "to")
	steps.append({"op": "until", "id": "P08-c", "ms": 6000, "msg": "sword delivered after the six-shelf setup: result success",
		"fn": func(): return _ctx["results"].any(func(r): return r.get("result", "") == "success")})
	return steps


## 해상도 일치 (P09): 마을 끝내기 버튼을 실제 포인터로 누른다. 포인터 아래 Control 이 버튼인지, 눌린 뒤 마을이 끝나는지 본다
func _p09() -> Array:
	var steps := []
	steps.append({"op": "warp", "pos": Vector2(500, 400)})
	steps.append({"op": "calib", "pos": Vector2(500, 400)})
	var zone := WorldView.delivery_zone()
	steps.append({"op": "setup", "fn": func():
		_room.player.position = zone.get_center()
		_dm().village_visit_ready.emit()})
	steps.append({"op": "until", "id": "P09-a", "ms": 8000, "msg": "village opens (SELL)",
		"fn": func():
			if _dui() == null or _dui().village == null:
				return false
			_dui().village.time_left = 9999.0
			return _dui().village.state == _vs("SELL")})
	steps.append({"op": "setup", "fn": func():
		_ctx["fin"] = false
		_dui().village.sell_finished.connect(func(_r): _ctx["fin"] = true)
		_ctx["endbtn"] = _dui()._village_end_btn.get_global_rect().get_center()
		_ctx["btnpress"] = 0
		_dui()._village_end_btn.pressed.connect(func(): _ctx["btnpress"] += 1)})
	steps.append({"op": "mmove", "key": "endbtn"})
	for _i in range(6):
		steps.append({"op": "call", "fn": func(): pass})
	steps.append({"op": "check", "id": "P09-b", "msg": "pointer over the end button hits the button (hovered control)",
		"fn": func():
			var h = root.get_viewport().gui_get_hovered_control()
			print("P09MAP want=", _ctx["endbtn"], " mouse=", root.get_viewport().get_mouse_position(), " rect=", _dui()._village_end_btn.get_global_rect(), " hovered=", h, " vis=", _dui()._village_end_btn.is_visible_in_tree(), " stop=", _dui()._village_end_btn.mouse_filter)
			return h == _dui()._village_end_btn})
	steps.append({"op": "mmove", "key": "endbtn"})
	for _i in range(6):
		steps.append({"op": "call", "fn": func(): pass})
	steps.append({"op": "mdown", "key": "endbtn"})
	steps.append({"op": "mup", "key": "endbtn"})
	steps.append({"op": "until", "id": "P09-c", "ms": 4000, "msg": "real press on the end button ends the village",
		"fn": func(): return _ctx["fin"]})
	return steps


## 포인터 사상 진단 (P09 원인 찾기): 여러 점에 워프한 뒤 실제 포인터 위치와 아래 Control 을 기록한다
func _p09x() -> Array:
	var steps := []
	steps.append({"op": "warp", "pos": Vector2(500, 400)})
	steps.append({"op": "calib", "pos": Vector2(500, 400)})
	for pt in [Vector2(200, 150), Vector2(640, 360), Vector2(1000, 600), Vector2(1140, 245)]:
		steps.append({"op": "setup", "fn": func():
			_motion(pt)
			print("PTMAP want=", pt, " mouse=", root.get_viewport().get_mouse_position(), " k=", _k(), " off=", _off)})
		steps.append({"op": "check", "id": "PT-%d-%d" % [pt.x, pt.y], "msg": "pointer at %s" % pt, "fn": func():
			var h = root.get_viewport().gui_get_hovered_control()
			print("PTHOVER at ", pt, " hovered=", h)
			return true})
	return steps


## HUD · 입고 조사 (STEP 07): 실제 입력으로 상태를 만들고, 상태마다 캡처 단계 (H··) 를 통과시켜 화면을 저장한다
func _hud() -> Array:
	var steps := []
	steps.append({"op": "setup", "fn": func():
		while _room.shelves.size() < 3:
			_room.add_shelf()})
	steps.append({"op": "warp", "pos": Vector2(500, 400)})
	steps.append({"op": "calib", "pos": Vector2(500, 400)})
	steps.append({"op": "check", "id": "H01", "msg": "일반 플레이 (기본 HUD, 선반 3개)", "fn": func(): return _room.shelves.size() == 3})
	steps.append({"op": "setup", "fn": func():
		_dm().spawn_quest_now({"quantity": 1, "line_max": 1, "time_limit": 120.0, "sp": 1, "alarm": false, "fixed_lines": [{"item_kind": "wooden_sword", "required": 1}]})})
	steps.append({"op": "check", "id": "H02", "msg": "일반 요청 패널 표시", "fn": func(): return _dm().quests.is_active()})
	steps.append({"op": "setup", "fn": func():
		_dm().quests.fail_active()  # 일반 요청을 닫고 긴급 요청을 연다 (상태 전환)
		_dm().spawn_quest_now({"quantity": 1, "line_max": 1, "time_limit": 120.0, "sp": 1, "alarm": true, "fixed_lines": [{"item_kind": "wooden_sword", "required": 1}]})})
	steps.append({"op": "check", "id": "H03", "msg": "긴급 요청 (제목 · 게이지 · 경보)", "fn": func(): return _dm().quests.is_active()})
	# 바닥 입고 · HUD 간섭: 우하단 액티브 스킬 바 아래 바닥에 떨어뜨린다 (월드 (700,380)).
	steps.append({"op": "setup", "fn": func():
		_ctx["floor"] = _room.add_item(load("res://data/items/herb.tres"), Vector2(700, 380))
		_ctx["floor_pos0"] = Vector2(700, 380)})
	steps.append({"op": "check", "id": "I06-drop", "msg": "월드 (700,380) 바닥 아이템 (스킬 바 화면 영역 안) 이 입고 금지로 밀리지 않는다 (금지 영역 실제 적용 여부)", "fn": func(): return _ctx["floor"].world_position.distance_to(_ctx["floor_pos0"]) < 1.0})
	steps.append({"op": "check", "id": "H07-floor", "msg": "우하단 HUD 가 바닥 아이템을 가리는지 화면으로 확인", "fn": func(): return true})
	# 보자기 · 선반 · 포탈 팝업
	for i in range(3):
		var pos: Vector2 = WorldView.shelf_positions()[i] + Vector2(0, 70)
		steps.append({"op": "place", "pos": pos})
		steps.append({"op": "press", "action": "open_shelf"})
		steps.append({"op": "check", "id": "H09-s%d" % (i + 1), "msg": "선반 %d 팝업 표시" % (i + 1), "fn": func(): return _room.inventory_open()})
		steps.append({"op": "press", "action": "open_shelf"})
	steps.append({"op": "setup", "fn": func(): _room.player.position = WorldView.delivery_zone().get_center()})
	steps.append({"op": "press", "action": "open_shelf"})
	steps.append({"op": "check", "id": "H10", "msg": "포탈 열기 (요청 패널과 동시 표시)", "fn": func(): return _dui().zone_open() and _room.inventory_open()})
	steps.append({"op": "press", "action": "open_shelf"})
	steps.append({"op": "check", "id": "H13", "msg": "긴급 요청 + 포탈 동시 (복합)", "fn": func(): return _dm().quests.is_active() and _dm().quests.quest.alarm})
	return steps


## 액티브 스킬 전체 해금 (H07) · 보자기 · 마을 · 휴식 (STEP 07). 해금은 MetaService.levels 를 직접 세팅하는 상태 강제이며 보고서에 그렇게 적는다
func _hud7() -> Array:
	var steps := []
	steps.append({"op": "setup", "fn": func():
		while _room.shelves.size() < 3:
			_room.add_shelf()
		var ms = root.get_node("MetaService")
		for k in ["dash", "auto_pick", "auto_sort", "time_stop", "find_same"]:
			ms.levels[k] = 1})
	steps.append({"op": "warp", "pos": Vector2(500, 400)})
	steps.append({"op": "calib", "pos": Vector2(500, 400)})
	steps.append({"op": "check", "id": "H07", "msg": "액티브 스킬 전체 해금 (상태 강제) 시 우하단 HUD 가 보이고 5개 스킬이 해금됨", "fn": func(): return _room.skill_bar.visible and _room._has_active_skill("dash") and _room._has_active_skill("time_stop") and _room._has_active_skill("find_same")})
	steps.append({"op": "setup", "fn": func():
		_ctx["icon"] = _room.add_item(load("res://data/items/herb.tres"), Vector2(700, 380))
		_ctx["icon0"] = Vector2(700, 380)})
	steps.append({"op": "check", "id": "I06-icon", "msg": "스킬 바 화면 영역 (x984-1268,y542-634) 에 해당하는 월드 (700,380) 바닥 아이템이 밀리지 않음", "fn": func(): return _ctx["icon"].world_position.distance_to(_ctx["icon0"]) < 1.0})
	# HUD 아래 아이템 획득 (실제 입력): 플레이어를 아이템 옆에 세우고 Space 로 줍는다
	steps.append({"op": "place", "pos": Vector2(700, 372)})
	steps.append({"op": "press", "action": "interact"})
	steps.append({"op": "until", "id": "I06-pick", "ms": 3000, "msg": "스킬 바 아래 (700,380) 아이템을 Space 로 주워 보자기에 들어감 (실제 입력)", "fn": func(): return _im().carried_ids.has(_ctx["icon"].instance_id)})
	# 휴식 (수면) 상태 강제 후 확인
	steps.append({"op": "setup", "fn": func(): _dm().flow.begin_sleep()})
	steps.append({"op": "check", "id": "H04", "msg": "용사 휴식 (수면 상태 강제) 패널", "fn": func(): return _dm().flow.state == _ds("SLEEP")})
	steps.append({"op": "setup", "fn": func(): _dm().flow.wake_up()})
	return steps


## 마을 판매 (H05) · 보자기 열기 (H08) 화면 검수 (STEP 07)
func _hud5() -> Array:
	var steps := []
	steps.append({"op": "setup", "fn": func():
		while _room.shelves.size() < 3:
			_room.add_shelf()
		_room.player.position = Vector2(300, 300)
		_ctx["bagitem"] = _room.add_item(load("res://data/items/wooden_sword.tres"), Vector2(330, 330))
		_im().try_pick_up(_ctx["bagitem"], _ctx["bagitem"].world_position)})
	steps.append({"op": "warp", "pos": Vector2(500, 400)})
	steps.append({"op": "calib", "pos": Vector2(500, 400)})
	steps.append({"op": "press", "action": "open_shelf"})
	steps.append({"op": "check", "id": "H08", "msg": "보자기 열기 (E, 선반 밖) 화면", "fn": func(): return _room.inventory_open()})
	steps.append({"op": "press", "action": "open_shelf"})
	steps.append({"op": "setup", "fn": func():
		_dm().village_visit_ready.emit()})
	steps.append({"op": "until", "id": "H05v", "ms": 8000, "msg": "마을 판매 화면 (판매 목록 · 버튼 · 포탈)", "fn": func():
		if _dui() == null or _dui().village == null:
			return false
		_dui().village.time_left = 9999.0
		return _dui().village.state == _vs("SELL")})
	return steps
