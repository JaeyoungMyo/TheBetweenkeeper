# 상단 HUD (SP) 와 증강 상점 (B 키). 증강은 SP 로 사고, R 키로 후보를 리롤한다. 상점이 열리면 게임이 멈춘다
class_name GrowthUi
extends CanvasLayer

var room: StorageRoom
var hud := Label.new()
var panel := PanelContainer.new()
var _box := VBoxContainer.new()
var _status := Label.new()
var _open := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 2
	hud.position = Vector2(32, 12)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud)
	panel.position = Vector2(400, 150)
	panel.custom_minimum_size = Vector2(480, 0)
	panel.add_theme_stylebox_override("panel", UiStyle.panel_box(0.96))
	panel.add_child(_box)
	panel.hide()
	add_child(panel)
	refresh_hud()


func _process(_delta: float) -> void:
	refresh_hud()


func refresh_hud() -> void:
	hud.text = "Lv.%d     SP %d     환생 포인트 %d (이번 판 +%d)     [B] 증강 상점" % [EconomyManager.level, EconomyManager.run_sp, MetaService.rebirth_points, EconomyManager.run_rebirth]


## 전투 중이든, 수면 중이든, 마을 방문 중이든 B 로 연다 (메뉴가 열려 있거나 게임오버일 때만 막는다)
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("shop"):
		if _open or _can_open():
			toggle()
			get_viewport().set_input_as_handled()
	elif _open and event.is_action_pressed("reroll"):
		_reroll()
		get_viewport().set_input_as_handled()


func _can_open() -> bool:
	return DungeonManager.flow.state != DungeonFlow.State.GAME_OVER and not _pause_menu_open()


func _pause_menu_open() -> bool:
	var pm = room.get_node_or_null("PauseMenu") if room != null else null
	return pm != null and pm.get("_overlay") != null and pm.get("_overlay").visible


func toggle() -> void:
	if _open:
		close()
	else:
		open()


func open() -> void:
	if EconomyManager.offers.is_empty():
		EconomyManager.refresh_offers()
	_open = true
	_status.text = ""
	_rebuild()
	panel.show()
	get_tree().paused = true


func close() -> void:
	_open = false
	panel.hide()
	if not _pause_menu_open():
		get_tree().paused = false


## 후보 3개 · 리롤 · 닫기 버튼을 다시 그린다 (키보드로 ↑↓ 고르고 Enter)
func _rebuild() -> void:
	_clear(_box)
	var title := Label.new()
	title.text = "증강 상점   (SP %d)" % EconomyManager.run_sp
	_box.add_child(title)
	for i in EconomyManager.offers.size():
		var a: Dictionary = EconomyManager.offers[i]
		var b := Button.new()
		b.name = "offer-%d-button" % i
		b.text = "[%s] %s: %s   ·   %d SP" % [_rarity_name(a["rarity"]), a["name"], a["desc"], EconomyManager.augment_price()]
		b.pressed.connect(_buy.bind(i))
		_box.add_child(b)
	var reroll_btn := Button.new()
	reroll_btn.name = "reroll-button"
	reroll_btn.text = "리롤 (R)   ·   무료 %d회 남음" % EconomyManager.free_rerolls if EconomyManager.free_rerolls > 0 else "리롤 (R)   ·   %d SP" % EconomyManager.reroll_price()
	reroll_btn.pressed.connect(_reroll)
	_box.add_child(reroll_btn)
	_status.text = ""
	_box.add_child(_status)
	var hint := Label.new()
	hint.text = "↑↓ 고르기 · Enter 구매 · R 리롤 · B 닫기"
	_box.add_child(hint)
	_focus_first(_box)


func _buy(index: int) -> void:
	if EconomyManager.buy_offer(index, ItemManager, room):
		_status.text = "구매했어요"
	else:
		_status.text = "SP 가 모자라요"
	_rebuild()


func _reroll() -> void:
	if EconomyManager.reroll():
		_status.text = "후보를 다시 뽑았어요"
	else:
		_status.text = "SP 가 모자라요"
	_rebuild()


func _rarity_name(r: String) -> String:
	return {"normal": "노말", "rare": "레어", "epic": "에픽"}.get(r, r)


## 키보드 포커스: 처음 쓸 수 있는 버튼에 놓는다
func _focus_first(box: Node) -> void:
	for c in box.get_children():
		if c is Button and not c.disabled:
			c.call_deferred("grab_focus")
			return


func _clear(box: Node) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
