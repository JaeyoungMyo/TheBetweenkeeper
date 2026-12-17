# F1 디버그 메뉴. 디버그 빌드에서만 동작 (배포 빌드에서는 생성하지 않음)
class_name DebugMenu
extends CanvasLayer

static var handled_escape_frame := -1

var room: StorageRoom
## 메인 메뉴에서 열면 true (room 이 없다)
var menu_mode := false
var panel := PanelContainer.new()
var _box := VBoxContainer.new()


func _ready() -> void:
	layer = 3
	panel.position = Vector2(230, 70)
	panel.add_child(_box)
	panel.hide()
	add_child(panel)
	_v22_init()
	_banner.text = "DEBUG PLAY"
	_banner.modulate = Color(1, 0.8, 0.3, 0.8)
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_banner.offset_left = -130
	_banner.offset_top = -22
	_banner.hide()
	add_child(_banner)
	if menu_mode:
		# 메인 메뉴에서 연 것: 방 (창고) 이 없으므로 판을 시작하거나 초기화하는 것만 쓴다
		_add("디버그 던전 시작 (새 판)", start_debug_dungeon)
		_add("스킬 포인트 +100 (영구)", func() -> void: get_tree().root.get_node("MetaService").bank(100, randi() + 1))
		_add("도감 모두 채우기 (아이템 · 주문서 · 스킬 · 증강 · 엔딩 · 기억 조각)", fill_codex_all)
		# 엔딩 임시 해금: 메모리 전용 (재시작 · 완전 초기화 때 해제). 저장 · 실제 획득 · 판정에 영향 없음
		_add("엔딩 모두 해금 (임시 · 재시작 시 초기화)", func() -> void: EndingCodex.debug_all_unlocked = true)
		_add("완전 초기화 (메인 메뉴로)", full_reset)
	else:
		_build_room_actions()


## 창고 (방) 안에서 쓰는 테스트 버튼
func _build_room_actions() -> void:
		_add("증강 테스트 (V2.2) 창 열기", _v22_toggle)
		_add("SP +20", func() -> void: EconomyManager.add_run_sp(20))
		_add("스킬 포인트 +100 (영구)", func() -> void: get_tree().root.get_node("MetaService").bank(100, randi() + 1))
		_add("가방 +1", func() -> void: ItemManager.upgrade_bag())
		_add("아이템 1개 생성", func() -> void: spawn(1))
		_add("아이템 10개 생성", func() -> void: spawn(10))
		_add("퀘스트 발생", func() -> void: DungeonManager.debug_spawn_quest())
		_add("바닥 아이템 모두 제거", clear_floor)
		_add("증강 선택창 열기 (던전 끝 제안)", open_growth_offer)
		# 디버그 던전 (새 판): SP 300, 바닥 아이템 8개로 시작한다
		_add("디버그 던전 시작 (새 판)", start_debug_dungeon)
		_add("테스트 종료 (일반 데이터로 메인 메뉴)", _end_debug_play)
		# 테스트 버튼 (현재 판에서)
		_add("쓰러짐 발생 (낙하 테스트)", func() -> void: DungeonManager.hero_collapsed.emit(DungeonManager.failures.count + 1))
		_add("바닥 기준 직전까지 채우기", fill_floor_to_limit)
		_add("마을 방문 열기", func() -> void: room.find_child("DungeonUi", true, false)._on_village_visit())
		# 완전 초기화: 스킬 · 환생 · 도감 · 저장 · 튜토리얼 표시를 모두 처음으로 (메인 메뉴로 돌아간다)
		_add("완전 초기화 (메인 메뉴로)", full_reset)


func _process(_delta: float) -> void:
	_banner.visible = DebugPlay.active


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_menu"):
		var was_open := panel.visible or _v22_panel.visible
		_v22_panel.hide()
		panel.visible = not was_open
	elif event.is_action_pressed("ui_cancel") and (panel.visible or _v22_panel.visible):
		handled_escape_frame = Engine.get_process_frames()
		if _v22_panel.visible:
			_close_v22()
		else:
			panel.hide()
	else:
		return
	get_viewport().set_input_as_handled()


func _add(text: String, action: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.pressed.connect(func() -> void:
		action.call()
		if room != null:
			room.refresh())
	_box.add_child(b)


func spawn(count: int) -> void:
	for i in count:
		var id: String = room.ITEM_IDS.pick_random()
		room.add_item(load("res://data/items/%s.tres" % id), room.player.feet_position())


func clear_floor() -> void:
	for item: ItemInstance in ItemManager.items.values():
		if item.state == ItemInstance.State.INCOMING:
			ItemManager.mark_sold(item)


## 증강 선택창 (던전 끝 제안) 을 연다. 고르거나 넘기면 그냥 닫힌다 (판 정산은 하지 않는다)
func open_growth_offer() -> void:
	if room == null or room.growth == null:
		return
	EconomyManager.refresh_offers()
	if EconomyManager.offers.is_empty():
		room.show_message("제안할 증강이 없습니다")
		return
	panel.hide()
	room.growth.open_run_end(Callable())


## 도감을 모두 채운다 (디버그 전용, 메인 메뉴). 이미 있는 항목은 그대로 두고 빠진 것만 넣은 뒤 한 번 저장한다
func fill_codex_all() -> void:
	var meta: Node = get_tree().root.get_node("MetaService")
	for f in DirAccess.get_files_at("res://data/items"):
		var file := f.trim_suffix(".remap")
		if not file.ends_with(".tres"):
			continue
		var d: Variant = load("res://data/items/" + file)
		if d is ItemData and String(d.item_id) != "" and not (String(d.item_id) in meta.codex_items):
			meta.codex_items.append(String(d.item_id))
	for s: Dictionary in meta.SKILLS:
		if not (str(s["id"]) in meta.codex_skills):
			meta.codex_skills.append(str(s["id"]))
	for e: Dictionary in ScrollEffects.EFFECTS:
		if not (str(e["id"]) in meta.codex_scrolls):
			meta.codex_scrolls.append(str(e["id"]))
	for a: Dictionary in AugmentV22Round.cards():
		if not (str(a["id"]) in meta.codex_augments):
			meta.codex_augments.append(str(a["id"]))
	for id in EndingCodex.ENDING_ORDER:
		if not (id in meta.codex_endings):
			meta.codex_endings.append(id)
	for id in EndingCodex.FRAGMENT_ORDER:
		if not (id in meta.ending_fragments):
			meta.ending_fragments.append(id)
	meta.save_meta()


## 완전 초기화: 영구 진행 (포인트 · 스킬 · 환생 · 도감 · 적립), 저장, 튜토리얼 완료 · 프롤로그 시청 표시를 모두 지우고 메인 메뉴로 간다
func full_reset() -> void:
	# 테스트 모드 (디버그 던전) 안에서 눌러도 영구 데이터가 실제로 초기화되도록 먼저 테스트 모드를 끝낸다.
	# 끝내지 않으면 파일은 그대로 남고, 테스트 모드 종료 때 옛 도감이 되돌아온다 (TUT-PLAY-01-02-R04)
	DebugPlay.end()
	MetaService.reset_all()
	EndingCodex.clear_debug_unlock()  # 엔딩 임시 해금도 함께 해제 (메모리 전용 상태)
	SaveService.delete_save()
	SaveService.clear_tutorial_done()
	SaveService.clear_prologue_seen()
	DungeonManager.reset_run()
	ItemManager.reset_run()
	EconomyManager.reset_run()
	GameSession.continue_requested = false
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


## 디버그 던전: 새 판을 시작한다 (세이브를 지우고 진행 값을 처음으로)
func start_debug_dungeon() -> void:
	DebugPlay.enter()  # 실제 세이브 · 영구 데이터는 건드리지 않는다 (메모리 테스트 모드)
	DungeonManager.reset_run()
	ItemManager.reset_run()
	EconomyManager.reset_run()
	GameSession.continue_requested = false
	GameSession.debug_dungeon = true
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/game/game.tscn")


## 바닥 아이템을 기준 (40 + 증강 + 스킬) 바로 아래까지 채운다 (한 개 더 생기면 게임오버)
func fill_floor_to_limit() -> void:
	var need := DungeonManager.floor_limit() - 1 - DungeonManager.floor_count()
	for i in maxi(0, need):
		var id: String = room.ITEM_IDS.pick_random()
		var item = room.add_item(load("res://data/items/%s.tres" % id), room.player.feet_position())
		item.state = ItemInstance.State.INCOMING


## ---- V2.2 증강 테스트 창 (디버그 빌드 전용, 기능 위주) ----
const V22_FAMILY_ORDER := ["move", "carry", "sort", "deliver", "magic", "crisis"]
const V22_FAMILY_NAMES := {"move": "이동", "carry": "운반", "sort": "정리", "deliver": "배송", "magic": "마법", "crisis": "위기"}
const V22_RARITY_NAMES := {"normal": "일반", "rare": "레어", "epic": "에픽"}
const V22_RARITY_COLORS := {"normal": Color(0.9, 0.9, 0.9), "rare": Color(0.4, 0.7, 1.0), "epic": Color(0.8, 0.5, 1.0)}

var _v22_panel := PanelContainer.new()
var _v22_box := VBoxContainer.new()
var _v22_held := Label.new()
var _v22_status := Label.new()
var _banner := Label.new()


func _v22_init() -> void:
	_v22_panel.position = Vector2(20, 40)
	var wrap := VBoxContainer.new()
	var close_btn := Button.new()
	close_btn.text = "닫기 (ESC)"
	close_btn.pressed.connect(_close_v22)
	wrap.add_child(close_btn)
	wrap.add_child(_v22_held)
	var clear_btn := Button.new()
	clear_btn.text = "보유 증강 전부 해제 (이번 판 테스트 초기화)"
	clear_btn.pressed.connect(func() -> void:
		EconomyManager.debug_v22_clear()
		_v22_status.text = "보유 증강을 모두 해제했습니다"
		_v22_rebuild())
	wrap.add_child(clear_btn)
	wrap.add_child(_v22_status)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(620, 480)
	_v22_box.custom_minimum_size.x = 600
	scroll.add_child(_v22_box)
	wrap.add_child(scroll)
	_v22_panel.add_child(wrap)
	_v22_panel.hide()
	add_child(_v22_panel)


func _end_debug_play() -> void:
	DebugPlay.end()
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _v22_toggle() -> void:
	panel.hide()
	_v22_panel.show()
	_v22_rebuild()


func _close_v22() -> void:
	_v22_panel.hide()
	panel.show()


func _v22_reason(id: String) -> String:
	match id:
		"A01":
			return "필요 조건: 대시 외 수동 쿨타임 스킬 1개 이상"
		"A04":
			return "필요 조건: 수동 스킬 2종 이상 (대시 제외)"
	return "필요 조건 미충족"


func _v22_grant(id: String) -> void:
	var r: Dictionary = EconomyManager.debug_v22_grant(id)
	_v22_status.text = ("획득: %s" % id) if r["ok"] else ("실패 (%s): %s" % [id, r["reason"]])
	_v22_rebuild()


func _v22_rebuild() -> void:
	for c in _v22_box.get_children():
		c.queue_free()
	var held: Array = EconomyManager.augments.keys()
	_v22_held.text = "보유 (%d): %s" % [held.size(), ", ".join(held)]
	var blocked: Array = EconomyManager.v22_blocked()
	for family in V22_FAMILY_ORDER:
		var head := Label.new()
		head.text = "■ %s" % V22_FAMILY_NAMES[family]
		_v22_box.add_child(head)
		for card: Dictionary in AugmentV22Round.cards():
			if str(card["family"]) != family:
				continue
			var id := str(card["id"])
			var rarity := str(card["rarity"])
			var row := HBoxContainer.new()
			var info := Label.new()
			info.text = "[%s] %s (%s)\n%s" % [V22_RARITY_NAMES.get(rarity, rarity), card["name"], id, card["desc"]]
			info.add_theme_color_override("font_color", V22_RARITY_COLORS.get(rarity, Color.WHITE))
			info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			info.custom_minimum_size.x = 460
			var btn := Button.new()
			if EconomyManager.augments.has(id):
				btn.text = "보유"
				btn.disabled = true
			elif blocked.has(id):
				btn.text = "불가"
				btn.disabled = true
			else:
				btn.text = "획득"
			btn.pressed.connect(_v22_grant.bind(id))
			row.add_child(info)
			row.add_child(btn)
			_v22_box.add_child(row)
			if not EconomyManager.augments.has(id) and blocked.has(id):
				var why := Label.new()
				why.text = "  ↳ " + _v22_reason(id)
				_v22_box.add_child(why)

