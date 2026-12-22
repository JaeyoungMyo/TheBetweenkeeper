# 테스트 환경 격리 (TEST-RENEW-STEP06). 앞 테스트가 남긴 전역 상태가 다음 테스트의 결과를 바꾸지 않게 한다.
# 테스트가 끝난 뒤 (단언이 모두 평가된 뒤) 에만 치우므로 제품의 정리 동작 검증을 대신하지 않는다.
# TEST_LEAK=1 이면 테스트가 남긴 것을 "LEAK" 줄로 알려 준다. 남긴 테스트를 고치는 것은 테스트의 책임이다.
extends RefCounted

var tree: SceneTree
var _nodes: Array = []
var _meta_path := ""
var _save_path := ""
var _settle_path := ""
var _binds := {}
var _events := {}


func _init(t: SceneTree) -> void:
	tree = t
	_nodes = tree.root.get_children()
	_meta_path = _node("MetaService").path
	_save_path = _node("SaveService").path
	_settle_path = _node("SaveService").settle_path
	for action in InputMap.get_actions():
		_binds[action] = _bind_text(action)
		_events[action] = InputMap.action_get_events(action)
	_seed_random()


## 제품은 실행마다 randomize 한다. 테스트에서만 PBT 시드로 고정해 분기 · 결과를 재현한다
func _seed_random() -> void:
	var value: int = load("res://tests/support/pbt.gd").base_seed()
	seed(value)
	var eco := tree.root.get_node_or_null("EconomyManager")
	if eco != null:
		eco.rng.seed = value


func _bind_text(action: StringName) -> String:
	return str(InputMap.action_get_events(action).map(func(e: InputEvent) -> String: return e.as_text()))


func _node(name: String) -> Node:
	return tree.root.get_node(name)


## 치운 것의 목록을 돌려준다 (비어 있으면 남긴 것이 없음)
func restore() -> PackedStringArray:
	var left := PackedStringArray()
	for child in tree.root.get_children():
		if not child in _nodes:
			# queue_free 만 하고 끝난 화면은 다음 테스트 동안에도 신호를 받으므로 바로 해제한다
			var script: Script = child.get_script()
			left.append("node:" + (child.scene_file_path if child.scene_file_path != "" else (script.resource_path if script != null else child.get_class())).get_file())
			child.free()
	for action in InputMap.get_actions():
		if Input.is_action_pressed(action):
			left.append("pressed:" + action)
			Input.action_release(action)
		if _binds.has(action) and _bind_text(action) != _binds[action]:
			left.append("binding:" + action)
			InputMap.action_erase_events(action)
			for ev: InputEvent in _events[action]:
				InputMap.action_add_event(action, ev)
	if tree.paused:
		left.append("paused")
		tree.paused = false
	if not EndingPlayback.return_to.is_empty():
		left.append("EndingPlayback.return_to")
		EndingPlayback.return_to = {}
	if not EndingPlayback.request.is_empty():
		left.append("EndingPlayback.request")
		EndingPlayback.request = {}
	if GameSession.continue_requested or GameSession.after_tutorial_scene != "":
		left.append("GameSession")
		GameSession.continue_requested = false
		GameSession.after_tutorial_scene = ""
	if GrowthUi.any_open:
		left.append("GrowthUi.any_open")
		GrowthUi.any_open = false
	if DebugClock.active:
		left.append("DebugClock")
		DebugClock.exit()
	if DebugPlay.active:
		left.append("DebugPlay")
		DebugPlay.active = false
	if LastRequestMode.running:
		left.append("LastRequestMode.running")
		LastRequestMode.running = false
	if EndingCodex.debug_all_unlocked or GameSession.debug_dungeon:
		left.append("debug flag")
		EndingCodex.debug_all_unlocked = false
		GameSession.debug_dungeon = false
	tree.root.gui_release_focus()
	_seed_random()
	var meta := _node("MetaService")
	if meta.path != _meta_path:
		left.append("MetaService.path")
		meta.path = _meta_path
	if not meta.levels.is_empty():
		left.append("MetaService.levels")
	meta.reset_all()
	var save := _node("SaveService")
	if save.path != _save_path or save.settle_path != _settle_path:
		left.append("SaveService.path")
		save.path = _save_path
		save.settle_path = _settle_path
	var magic := _node("MagicService")
	magic.clear()
	var dm := _node("DungeonManager")
	dm.flow.state = DungeonFlow.State.READY
	dm.flow.dungeon_no = 0
	dm.flow.battle_index = 0
	dm.flow.battle_total = 0
	dm.flow.midboss_battles.clear()
	dm.no_failures = false
	dm.failures.reset()
	dm.set_process(true)
	return left
