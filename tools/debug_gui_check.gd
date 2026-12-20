# 디버그 던전 시간 정지 · F1 메뉴 실동작 점검 (DEBUG-DUNGEON-01). 가상 화면 (Xvfb) 에서 실제 게임 루프로 돈다.
# 사용: tools/isolated_run.sh xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --resolution 1280x720 -s res://tools/debug_gui_check.gd -- --out=/abs/dir
# 출력: "GUICHECK <id> PASS|FAIL ..." 줄과 캡처 PNG (--out 디렉터리).
extends SceneTree

var _out := "/tmp"
var _frames := 0
var _step := 0
var _fails := 0
var _battle_before := -1
var _state_before := -1
var _ui: Node


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
	DebugPlay.enter()
	DebugClock.enter()
	GameSession.continue_requested = false
	GameSession.debug_dungeon = true
	change_scene_to_file("res://scenes/game/game.tscn")


func _check(id: String, ok: bool, detail: String) -> void:
	print("GUICHECK %s %s %s" % [id, "PASS" if ok else "FAIL", detail])
	if not ok:
		_fails += 1


func _key(code: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = true
	Input.parse_input_event(ev)
	var up := ev.duplicate() as InputEventKey
	up.pressed = false
	Input.parse_input_event(up)


func _shot(name: String) -> void:
	var img := root.get_texture().get_image()
	img.save_png(_out.path_join(name + ".png"))


func _process(_delta: float) -> bool:
	_frames += 1
	var scene := current_scene
	if scene == null:
		return false
	if _step == 0 and _frames == 120:
		var ui := scene.find_child("DungeonUi", true, false)
		if ui == null:
			_check("G00", false, "던전 화면을 찾지 못함")
			return _finish()
		_ui = ui
		var flow = _dm().flow
		_battle_before = flow.battle_index
		_state_before = flow.state
		_shot("gui_01_dungeon_frozen")
		_check("G01", DebugClock.frozen(), "던전 기본 정지 (실제 게임 루프)")
		_step = 1
		_frames = 0
	elif _step == 1 and _frames == 60 * 6:  # 실제 약 6초 대기 (게임 루프 실시간)
		var flow = _dm().flow
		_check("G02", flow.battle_index == _battle_before and flow.state == _state_before,
			"정지 중 6초 동안 자동 전투 · 단계 전환 없음 (battle %d -> %d)" % [_battle_before, flow.battle_index])
		_key(KEY_F1)
		_step = 2
		_frames = 0
	elif _step == 2 and _frames == 30:
		_shot("gui_02_f1_menu_open")
		var open: bool = _menu() != null and _menu().panel.visible
		_check("G03", open, "F1 메뉴 열림")
		_step = 3
		_frames = 0
	elif _step == 3 and _frames == 30:
		# 메뉴 상단 '시간' 버튼 (재개) 을 코드로 누른다 (실제 버튼 신호)
		var menu: Node = _menu()
		menu._toggle_time()
		menu._toggle_auto()
		_check("G04", not DebugClock.held and DebugClock.auto_events, "메뉴 토글로 재개 · 자동 이벤트 켬 (%s)" % DebugClock.time_text())
		_key(KEY_ESCAPE)
		_step = 4
		_frames = 0
	elif _step == 4 and _frames == 30:
		_shot("gui_03_running")
		var menu: Node = _menu()
		_check("G05", menu != null and not menu.panel.visible, "ESC 로 메뉴 닫힘, 입력 되돌림")
		_check("G06", not get_root().get_tree().paused, "SceneTree 전체 pause 가 걸리지 않음")
		_step = 5
		_frames = 0
	elif _step == 5 and _frames == 60 * 3:
		var flow = _dm().flow
		var moved: bool = flow.battle_index > _battle_before or flow.state != _state_before or _ui.get("_battle_timer") < _ui.get("_battle_len")
		_check("G07", moved, "재개 후 실제 전투 시계가 흐름 (battle %d -> %d, state %s, 남은 %.1f초)" % [_battle_before, flow.battle_index, str(flow.state), float(_ui.get("_battle_timer"))])
		_shot("gui_04_after_resume")
		# 실제 버튼 신호로 입고 · 긴급 요청 · 성공 연출 확인 (T03 · T04)
		var items_before: int = root.get_node("ItemManager").items.size()
		_press_button("일반 입고")
		var items_after: int = root.get_node("ItemManager").items.size()
		_check("G08", items_after > items_before, "'일반 입고' 버튼 → 실제 입고 경로로 아이템 증가 (%d -> %d)" % [items_before, items_after])
		_press_button("긴급 요청 발생")
		_check("G09", _dm().quests.is_active(), "'긴급 요청 발생' 버튼 → 요청 진행 (전투 중일 때)")
		_shot("gui_05_request_active")
		_press_button("요청 성공 연출 확인")
		_check("G10", not _dm().quests.is_active(), "'요청 성공 연출 확인' 버튼 → 요청 종료")
		# R01 D04: 주문서 패널에서 실제 버튼으로 적용 · 해제
		_press_button("주문서 8종 테스트")
		_check("G14", _menu()._scroll_panel.visible, "'주문서 8종 테스트' 버튼 → 주문서 패널 열림")
		_press_first_in_panel("적용")
		_check("G11", root.get_node("MagicService").is_active_effect("speed_x2"), "주문서 패널 '적용' (질풍) → 지속 효과 적용")
		_press_first_in_panel("해제")
		_check("G12", not root.get_node("MagicService").is_active_effect("speed_x2"), "주문서 패널 '해제' → 지속 효과 해제")
		_key(KEY_ESCAPE)
		# R01 D06: 요청 시간만 흐르게 (던전 시계는 정지 유지)
		_press_button("요청 시간")
		_check("G13", DebugClock.quest_clock, "'요청 시간' 버튼 → 요청 제한시간 흐름 켬 (던전 시계 설정은 그대로)")
		_press_button("요청 시간")
		_shot("gui_07_menu_final")
		return _finish()
	return false


func _finish() -> bool:
	DebugPlay.end()
	print("GUICHECK SUMMARY fails=%d" % _fails)
	quit(1 if _fails > 0 else 0)
	return true


func _dm() -> Node:
	return root.get_node("DungeonManager")


func _press_first_in_panel(text: String) -> void:
	# 주문서 패널 (스크롤 안) 에서 첫 번째로 보이는 해당 텍스트 버튼
	var box: Node = _menu()._scroll_box
	for row in box.get_children():
		for c in row.get_children():
			if c is Button and (c as Button).text == text and not (c as Button).disabled:
				(c as Button).pressed.emit()
				return
	_check("G98", false, "패널 버튼 없음: %s" % text)


func _press_button(text: String) -> void:
	# 메뉴 안의 버튼을 텍스트로 찾아 실제 클릭 신호 (pressed) 를 보낸다
	var found := _find_button(_menu(), text)
	if found == null:
		_check("G99", false, "버튼 없음: %s" % text)
		return
	found.pressed.emit()


func _find_button(node: Node, text: String) -> Button:
	if node is Button and (node as Button).text.begins_with(text):
		return node
	for c in node.get_children():
		var r := _find_button(c, text)
		if r != null:
			return r
	return null


func _menu():
	# 오토로드 (DebugHub) 를 경로로 찾는다 (-s 스크립트는 오토로드 이름을 컴파일 시점에 모른다)
	return root.get_node("DebugHub").menu
