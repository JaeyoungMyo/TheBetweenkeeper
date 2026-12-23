# 야간 밝기 · 조명 검수 캡처 (CAMP-ATMOSPHERE-01 STEP01 · STEP02). 실제 게임 씬을 띄우고 휴식 진행률을 맞춘 뒤 PNG 로 저장한다.
# 사용: tools/isolated_run.sh xvfb-run -a godot --path . --resolution 1280x720 -s res://tools/capture_night.gd -- \
#        [--progress=0.6] [--night-dark=0.45] [--light-range=R2] [--shelves=6] [--layout=cmp] [--rest-end] [--player=640,300] --out=<png>
# --progress 생략 = 수면이 아닌 평상시. 진행률 1.0 은 0.992 로 찍는다 (수면 끝은 0초라 마을로 넘어가므로 100%에 가장 가까운 수면 프레임).
# --layout=cmp : 바닥 아이템 (조명 안 · 밖) 과 선반 안 아이템을 놓는다. --rest-end : 휴식 중간에 강제로 휴식을 끝낸다 (복원 확인).
extends SceneTree

const WAIT_FRAMES := 90
## 프레임 시간 측정 구간 (캡처 직전 PERF_START 부터 WAIT_FRAMES 까지). 같은 조건끼리만 비교한다
const PERF_START := 30
var _perf_t0 := 0
## DungeonFlow.State 값 (클래스 이름을 직접 쓰면 자동로드 전 컴파일에서 실패한다)
const READY_STATE := 0
const SLEEP_STATE := 3
const ITEM_SAMPLE := ["potion_hp", "wooden_sword", "herb", "copper_ring", "traveler_bread", "iron_helmet", "iron_ore", "scroll", "curved_sword", "camp_stew"]
## 조명 안 (관리인 근처) 과 밖 (먼 바닥) 의 바닥 위치 (화면 1280x720 px)
const INSIDE_OFFSETS := [Vector2(-70, 40), Vector2(60, 60), Vector2(-20, -70), Vector2(100, -30), Vector2(-110, -20)]
const OUTSIDE_POINTS := [Vector2(250, 470), Vector2(1000, 470), Vector2(150, 230), Vector2(1100, 240), Vector2(640, 520)]
const SHELF_ITEMS := ["traveler_bread", "copper_ring", "iron_ore", "scroll", "potion_hp", "camp_stew"]
var _frames := 0
var _out := "user://night.png"
var _progress := -1.0
var _shelves := 3
var _layout := ""
var _rest_end := false
var _magic_level := -1  # --magic-level=N : 마력 조명 (영구 스킬) 을 실제 구매로 N 레벨 찍는다
var _outline := false  # --outline : 조명 밖 바닥 아이템 두 개에 찾기 · 긴급 요청 외곽선을 켠다 (밝기 제외 확인)
var _wake := false  # --wake : Enter 로 휴식을 조기 종료 (wake_up) 한 뒤 마을로 넘어가는지 확인
var _player_px := Vector2(640, 300)
var _room: Node = null
var _flow = null
var _total := 60.0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
		elif a.begins_with("--progress="):
			_progress = minf(a.substr(11).to_float(), 0.992)
		elif a.begins_with("--shelves="):
			_shelves = clampi(a.substr(10).to_int(), 1, 6)
		elif a.begins_with("--layout="):
			_layout = a.substr(9)
		elif a == "--rest-end":
			_rest_end = true
		elif a == "--wake":
			_wake = true
		elif a == "--outline":
			_outline = true
		elif a.begins_with("--magic-level="):
			_magic_level = a.substr(14).to_int()
		elif a.begins_with("--player="):
			var xy := a.substr(9).split(",")
			_player_px = Vector2(float(xy[0]), float(xy[1]))
	root.add_child(load("res://scenes/game/game.tscn").instantiate())


func _process(_delta: float) -> bool:
	_frames += 1
	if _room == null:
		_room = _find_room(root)
		return false
	var dm := root.get_node("/root/DungeonManager")
	if _frames == 5:
		if _magic_level >= 0:
			# 실제 구매 경로로 레벨을 만든다 (sp_gain 1레벨 뒤 마력 조명 N 레벨). 저장은 검수용 임시 파일
			var meta: Node = root.get_node("/root/MetaService")
			meta.path = "user://meta_capture_night.cfg"
			meta.reset_all()
			meta.points = 500
			meta.upgrade("sp_gain")
			for i in _magic_level:
				meta.upgrade(NightDim.LIGHT_SKILL_ID)
		_setup_room()
	if _progress >= 0.0 and _frames >= 15:
		if _flow == null:
			_flow = dm.flow
			_flow.begin_sleep()
			_total = _flow.sleep_total()
		if _wake and _frames == 60 and _flow.state == SLEEP_STATE:
			_flow.wake_up()  # 실제 Enter 경로와 같은 호출
		var p := _progress
		if _wake and _frames >= 60:
			p = -1.0
		if _rest_end and _frames >= 60:
			p = -1.0
			if _flow.state == SLEEP_STATE:
				_flow.state = READY_STATE  # 강제 휴식 종료 (복원 확인용)
		if p >= 0.0:
			_flow.sleep_left = _total * (1.0 - p)  # 매 프레임 같은 진행률로 맞춘다 (틱으로 흐르는 만큼 되돌림)
	if _frames == PERF_START:
		_perf_t0 = Time.get_ticks_usec()
	if _frames == WAIT_FRAMES:
		var perf_ms := (Time.get_ticks_usec() - _perf_t0) / 1000.0 / float(WAIT_FRAMES - PERF_START)
		print("PERF avg_frame_ms=%.2f frames=%d" % [perf_ms, WAIT_FRAMES - PERF_START])
		var img := root.get_texture().get_image()
		var err := img.save_png(_out)
		print("CAPTURE %s size=%s progress=%.3f dark=%.2f radius=%.0f shelves=%d err=%s" % [_out, img.get_size(), _progress, NightDim.max_dark(), NightDim.player_radius_px(), _room.shelves.size(), err])
		if _flow != null:
			print("DEBUG state=%s left=%.3f world=%s player=%s light=%s" % [_flow.state, _flow.sleep_left, _room.world.modulate, _room.player.position, _room._player_light.position])
		quit(0)
	return false


## 비교 조건: 선반 개수 · 관리인 위치 · 아이템 배치. 같은 값이면 같은 화면이 나온다
func _setup_room() -> void:
	_room.player.global_position = WorldView.to_world(_player_px, WorldView.zoom())
	while _room.shelves.size() < _shelves:
		_room.add_shelf()
	if _layout == "cmp":
		for i in INSIDE_OFFSETS.size():
			_add_floor(ITEM_SAMPLE[i], _player_px + INSIDE_OFFSETS[i])
		for i in OUTSIDE_POINTS.size():
			_add_floor(ITEM_SAMPLE[(i + 5) % ITEM_SAMPLE.size()], OUTSIDE_POINTS[i])
		for s in _room.shelves:
			for k in 2:
				_add_to_shelf(s, SHELF_ITEMS[(_room.shelves.find(s) * 2 + k) % SHELF_ITEMS.size()], k)
	else:
		for i in ITEM_SAMPLE.size():
			_add_floor(ITEM_SAMPLE[i], Vector2(300 + i * 90, 470))
	if _outline:
		var views := []
		for v in _room.views.values():
			if v.position.distance_to(_room.player.position) > 200.0:
				views.append(v)
		if views.size() >= 2:
			views[0].set_find_outline(true)
			views[1].set_quest_outline(true)


func _add_floor(id: String, screen_px: Vector2) -> void:
	_room.add_item(load("res://data/items/%s.tres" % id), WorldView.to_world(screen_px, WorldView.zoom()), false, true)


## 선반 칸에 직접 넣는다 (바닥 → 선반 규칙과 같은 경로)
func _add_to_shelf(shelf, id: String, slot: int) -> void:
	var item = root.get_node("/root/ItemManager").create_item(load("res://data/items/%s.tres" % id), 0)
	item.state = 0  # ItemInstance.State.INCOMING
	root.get_node("/root/ItemManager").floor_into(item, shelf.state, slot)


func _find_room(n: Node) -> Node:
	if n.has_method("add_shelf") and n.has_method("enter_last_request"):
		return n
	for c in n.get_children():
		var f := _find_room(c)
		if f != null:
			return f
	return null
