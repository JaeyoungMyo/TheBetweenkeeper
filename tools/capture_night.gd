# 야간 밝기 검수 캡처 (CAMP-ATMOSPHERE-01 STEP01). 실제 게임 씬을 띄우고 수면 (휴식) 상태를 진행률로 맞춘 뒤 PNG 로 저장한다.
# 사용: tools/isolated_run.sh godot --path . --resolution 1920x1080 -s res://tools/capture_night.gd -- --progress=0.165 [--night-dark=0.45] --out=<png>
# --progress 를 생략하면 수면 상태가 아니다 (기본 밝기 기준 화면). 진행률은 0~1 이고, 1.0 은 0.992 로 찍는다 (수면 끝은 0초라 마을로 넘어가므로 100%에 가장 가까운 수면 프레임).
extends SceneTree

const WAIT_FRAMES := 90
const ITEM_SAMPLE := ["potion_hp", "sword", "candle", "crown", "bread", "helmet", "coal", "scroll", "bow", "milk"]
var _frames := 0
var _out := "user://night.png"
var _progress := -1.0
var _room: Node = null
var _flow = null
var _total := 60.0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
		elif a.begins_with("--progress="):
			_progress = minf(a.substr(11).to_float(), 0.992)
	root.add_child(load("res://scenes/game/game.tscn").instantiate())


func _process(_delta: float) -> bool:
	_frames += 1
	if _room == null:
		_room = _find_room(root)
		return false
	var dm := root.get_node("/root/DungeonManager")
	if _frames == 10:
		for i in ITEM_SAMPLE.size():
			var id: String = ITEM_SAMPLE[i]
			_room.add_item(load("res://data/items/%s.tres" % id), Vector2(300 + i * 90, 440), false, true)
	if _progress >= 0.0 and _frames >= 15:
		if _flow == null:
			_flow = dm.flow
			_flow.begin_sleep()
			_total = _flow.sleep_total()
		_flow.sleep_left = _total * (1.0 - _progress)  # 매 프레임 같은 진행률로 맞춘다 (틱으로 흐르는 만큼 되돌림)
	if _frames == WAIT_FRAMES:
		var img := root.get_texture().get_image()
		var err := img.save_png(_out)
		print("CAPTURE %s size=%s progress=%.3f dark=%.2f err=%s" % [_out, img.get_size(), _progress, NightDim.max_dark(), err])
		if _flow != null:
			print("DEBUG state=%s left=%.3f total=%.3f world=%s current=%s" % [_flow.state, _flow.sleep_left, _flow.sleep_total(), _room.world.modulate, NightDim.current])
		quit(0)
	return false


func _find_room(n: Node) -> Node:
	if n.has_method("add_shelf") and n.has_method("enter_last_request"):
		return n
	for c in n.get_children():
		var f := _find_room(c)
		if f != null:
			return f
	return null
