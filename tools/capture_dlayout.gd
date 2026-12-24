# 화면 캡처 도구 (MAP-LAYOUT-01 V02). 실제 게임 씬 (scenes/game/game.tscn) 을 띄우고 N 프레임 뒤 PNG 로 저장한다.
# 사용: tools/isolated_run.sh godot --path . --resolution 1280x720 -s res://tools/capture_dlayout.gd -- [--dlayout] --out=<png> [--extra-shelves=N]
extends SceneTree

const WAIT_FRAMES := 60
var _frames := 0
var _out := "user://capture.png"
var _extra := 0
var _room: Node = null
var _bg_only := false  # --bg-only : 오브젝트 · UI 를 숨긴 바닥 · 벽 배경만 캡처 (최종 아트 입력용)
var _floor_tex := ""  # --floor-tex=<png> : 바닥 테마 텍스처 교체 검증용 (STEP04-R01)
var _open := ""  # --open=bag|shelf : 캡처 전에 보자기 · 선반 창을 연다 (P02·P03 검증)
var _at := ""  # --player-at=x,y : 플레이어를 화면 좌표 (1280x720 기준) 에 세운다 (P05 겹침 검증)
var _cast := ""  # --cast=<id> : 캡처 직전 시전 포즈를 건다 (P05 검증)
var _skills := false  # --skills : 액티브 스킬 5종을 배운 상태로 만든다 (P03 검증용, 메모리 상태만)
var _quest := ""  # --quest=normal|urgent : 캡처 전에 요청을 발생시킨다 (FLOOR-WALL-01 B06)
var _items := ""  # --items=floor|shelf|both : 바닥 아이템 · 선반 칸 아이템을 놓는다 (ITEM-ASSET-01 실기 증빙, PC-QA-BATCH-03)

const FLOOR_SAMPLE := ["potion_hp", "iron_sword", "leather_armor", "copper_ring", "herb", "traveler_bread", "dried_jerky", "scroll", "ruby", "slime_gel", "wolf_fang", "dragon_scales"]
const SHELF_SAMPLE := ["potion_hp_m", "iron_helmet", "iron_ore", "ruby_ring", "scorpion_tail", "camp_stew"]


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
		elif a.begins_with("--floor-tex="):
			_floor_tex = a.substr(12)
		elif a == "--bg-only":
			_bg_only = true
		elif a.begins_with("--player-at="):
			_at = a.substr(12)
		elif a.begins_with("--cast="):
			_cast = a.substr(7)
		elif a == "--skills":
			_skills = true
		elif a.begins_with("--open="):
			_open = a.substr(7)
		elif a.begins_with("--quest="):
			_quest = a.substr(8)
		elif a.begins_with("--extra-shelves="):
			_extra = int(a.substr(16))
		elif a.begins_with("--items="):
			_items = a.substr(8)
	var scene_path := "res://scenes/game/game.tscn"

	for a in OS.get_cmdline_user_args():
		if a.begins_with("--scene="):
			scene_path = a.substr(8)
	var game: Node = load(scene_path).instantiate()
	root.add_child(game)


func _process(_delta: float) -> bool:
	_frames += 1
	if _skills and _frames == 1:
		for id in ["dash", "find_same", "auto_pick", "auto_sort", "time_stop"]:
			root.get_node("/root/MetaService").levels[id] = 1
	if _room == null:
		_room = _find_room(root)
		if _room != null:
			for i in _extra:
				_room.add_shelf()
			if _items == "floor" or _items == "both":
				for i in FLOOR_SAMPLE.size():
					_room.add_item(load("res://data/items/%s.tres" % FLOOR_SAMPLE[i]), WorldView.to_world(Vector2(260 + i * 95, 300 + (i % 2) * 120), WorldView.zoom()), false, true)
			if _items == "shelf" or _items == "both":
				var im = root.get_node("/root/ItemManager")
				for s in _room.shelves:
					for k in 2:
						var sid: String = SHELF_SAMPLE[(_room.shelves.find(s) * 2 + k) % SHELF_SAMPLE.size()]
						var item = im.create_item(load("res://data/items/%s.tres" % sid), 0)
						item.state = 0  # ItemInstance.State.INCOMING
						im.floor_into(item, s.state, k)
			if _floor_tex != "":
				var img := Image.load_from_file(_floor_tex)
				for c in _room.get_children():
					if c is ColorRect and c.material is ShaderMaterial:
						c.material.set_shader_parameter("floor_tex", ImageTexture.create_from_image(img))
			if _quest == "normal":
				root.get_node("/root/DungeonManager").spawn_quest_now({"quantity": 1, "line_max": 1, "time_limit": 99.0, "sp": 1, "fixed_lines": [{"item_kind": "potion_hp", "required": 1}]})
			elif _quest == "urgent":
				root.get_node("/root/DungeonManager").spawn_quest_now({"quantity": 1, "line_max": 1, "time_limit": 99.0, "sp": 2, "fixed_lines": [{"item_kind": "potion_hp", "required": 1}]})
	if _bg_only and _room != null and _frames >= WAIT_FRAMES - 5:
		_hide_objects(_room)
	if _room != null and _at != "" and _frames == WAIT_FRAMES - 30:
		var xy := _at.split(",")
		_room.player.global_position = WorldView.to_world(Vector2(float(xy[0]), float(xy[1])), WorldView.zoom())
	if _room != null and _cast != "" and _frames == WAIT_FRAMES - 3:
		_room.player.show_cast_pose(_cast)
	if _room != null and _open != "" and _frames == WAIT_FRAMES - 20:
		if _open == "bag":
			_room.open_inventory()
		elif _open == "shelf":
			_room.toggle_shelf()
	if _frames == WAIT_FRAMES:
		var img := root.get_texture().get_image()
		var err := img.save_png(_out)
		print("CAPTURE %s size=%s err=%s" % [_out, img.get_size(), err])
		quit(0)
	return false


## 배경만 남긴다: 이름 없는 바닥 · 벽 · 모서리 (@ 로 시작하는 TextureRect · StaticBody2D · Sprite2D) 만 남기고 나머지 자식과 UI 레이어를 숨긴다
func _hide_objects(room: Node) -> void:
	for sh in room.shelves:
		sh.visible = false
	# 바닥 · 벽 · 모서리 (room 의 직계 자식 중 @ 이름의 TextureRect · StaticBody2D · Sprite2D) 만 남기고 모든 것을 숨긴다
	for c in room.find_children("*", "", true, false):
		if c is CanvasLayer:
			c.visible = false
		elif c is CanvasItem:
			var keep: bool = c.get_parent() == room and c.name.begins_with("@") and (c is TextureRect or c is StaticBody2D or c is Sprite2D or c is ColorRect)
			c.visible = keep
	# 벽 충돌 자식의 그림은 벽 본체에 붙어 있으므로 다시 켠다
	for c in room.get_children():
		if c.name.begins_with("@") and c is StaticBody2D:
			c.visible = true
			for k in c.get_children():
				if k is CanvasItem:
					k.visible = true


func _find_room(n: Node) -> Node:
	if n.has_method("add_shelf") and n.has_method("enter_last_request"):
		return n
	for c in n.get_children():
		var f := _find_room(c)
		if f != null:
			return f
	return null
