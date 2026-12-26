# 상단 HUD (SP) 와 던전 끝 증강 제안. 제안은 판이 끝날 때만 열리고, 고르거나 넘기면 다시 볼 수 없다. 열려 있으면 게임이 멈춘다
class_name GrowthUi
extends CanvasLayer

var room: StorageRoom
var hud := Label.new()
var panel := PanelContainer.new()
var _box := VBoxContainer.new()
const OfferCardB := preload("res://scripts/ui/augment_offer_card.gd")
const OFFER_TITLE := preload("res://assets/art/ui/augment/common/title.png")
const OFFER_SP := preload("res://assets/art/ui/augment/common/sp.png")
const OFFER_REROLL := preload("res://assets/art/ui/augment/common/reroll.png")
const OFFER_REFRESH := preload("res://assets/art/ui/augment/common/refresh.png")
const OFFER_SKIP := preload("res://assets/art/ui/augment/common/skip.png")
const OFFER_KEYS := preload("res://assets/art/ui/augment/common/keys.png")
var _offer_canvas := Control.new()
var _offer_status: Label
var _offer_warning: Label
var _skip_plate: Panel
var _normal_hints: Control
var _skip_hints: Control
var _showing_v22 := false
var _message := ""
var _open := false
## 제안이 열려 있는지 (다른 화면이 같은 Enter 를 중복 처리하지 않도록)
static var any_open := false
## 증강 제안 화면이 열리고 닫힐 때 (창고 쪽 HUD 툴팁을 끄고 켜는 데 쓴다, PLAY-FIX-01-P01-R01)
signal opened
signal closed
## 제안을 Esc 로 넘긴 프레임 (같은 Esc 로 일시정지 메뉴가 함께 열리지 않도록 pause_menu 가 본다)
static var closed_by_esc_frame := -1
## 제안이 열려 있는 동안 Space 를 받은 프레임 (BUG-OFFER-INPUT-01: 같은 Space 로 창 아래 바닥 아이템을 줍지 않도록 storage_room 이 본다)
static var space_frame := -1
## P03 (PLAY-FIX-04): 제안 창이 열려 있는 동안만 액티브 스킬 HUD (StorageRoom ActiveSkillLayer = 3) 보다 앞에 그린다. 일시정지 (7) 보다는 아래
const HUD_LAYER := 2
const OFFER_LAYER := 4
## 키보드 선택: ←→ 로 카드를 옮기고 Enter 로 그 카드를 산다 (강조는 카드 자체)
var _sel := 0
var _cards: Array = []
## 던전 끝 제안이 열려 있는지, 그리고 고르거나 넘긴 뒤 부를 함수 (판 마무리)
var _run_end := false
var _done := Callable()
## 넘기기 확인 대기 중인지 (Esc 한 번 → 확인, Esc 또는 Enter 한 번 더 → 넘김)
var _skip_armed := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = HUD_LAYER
	hud.visible = false  # SP 표시는 화면 위에 두지 않는다 (던전 끝 증강 창에서 SP 를 본다)
	add_child(hud)
	# 화면 가운데 (맵 중간)에 놓는다
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.add_theme_stylebox_override("panel", _panel_style())
	panel.add_child(_box)
	panel.add_child(_offer_canvas)
	_offer_canvas.hide()
	panel.hide()
	add_child(panel)
	refresh_hud()


func _process(_delta: float) -> void:
	refresh_hud()


func refresh_hud() -> void:
	hud.text = "SP %d" % EconomyManager.run_sp


## 던전 끝 증강 제안을 연다. 고르거나 넘기면 done 을 부른다 (구매 가능한 증강이 없으면 바로 done)
func open_run_end(done: Callable) -> void:
	EconomyManager.refresh_offers()
	if EconomyManager.offers.is_empty():
		if EconomyManager.v22_mode and EconomyManager.v22.is_active():
			EconomyManager.v22_close()
			SaveService.save_point("dungeon_clear")
		if done.is_valid():
			done.call()
		return
	_done = done
	_run_end = true
	_sel = first_affordable()
	_skip_armed = false
	_message = ""
	open()
	if EconomyManager.v22_mode:
		SaveService.save_point("dungeon_clear")


## 처음 골라 둘 카드: 살 수 있는 첫 카드 (없으면 맨 왼쪽). Enter 만 눌러도 "SP 부족" 에 막히지 않게
func first_affordable() -> int:
	for i in EconomyManager.offers.size():
		if EconomyManager.run_sp >= EconomyManager.price_of(EconomyManager.offers[i]):
			return i
	return 0


## 제안이 열려 있을 때만 키를 받는다 (←→ · A D 고르기, Enter · Space 구매, R 리롤, Esc 넘기기)
func _input(event: InputEvent) -> void:
	if DebugMenu.blocking():
		return  # 전역 디버그 메뉴가 열려 있으면 이 화면은 입력을 받지 않는다
	if not _open or not _run_end:
		return
	if is_key(event, KEY_SPACE):
		space_frame = Engine.get_process_frames()  # BUG-OFFER-INPUT-01: 같은 프레임의 storage 줍기 폴링이 이 Space 를 쓰지 않게 한다
	if _showing_v22 and (event.is_action_pressed("ui_focus_next") or event.is_action_pressed("ui_focus_prev")):
		_focus_offer_action(event.is_action_pressed("ui_focus_prev"))
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("reroll"):
		_reroll()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_right"):
		_move_sel(1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_left"):
		_move_sel(-1)
		get_viewport().set_input_as_handled()
	elif is_confirm_key(event) or is_key(event, KEY_SPACE):
		var focused := get_viewport().gui_get_focus_owner()
		if _skip_armed:
			_finish()
		elif _showing_v22 and focused != null and _offer_canvas.is_ancestor_of(focused):
			return  # Tab으로 포커스한 버튼이 기본 확인 입력을 처리한다.
		else:
			_buy(_sel)
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_request_skip()
		get_viewport().set_input_as_handled()


func _focus_offer_action(reverse: bool) -> void:
	var reroll := _offer_canvas.find_child("reroll-button", true, false) as TextureButton
	var skip := _offer_canvas.find_child("skip-button", true, false) as TextureButton
	if reroll.disabled or reroll.has_focus() or (reverse and not skip.has_focus()):
		skip.grab_focus()
	else:
		reroll.grab_focus()


## 구매 확인 Enter (Space 는 _input 에서 따로 받는다, 증강 창이 열려 있을 때만. 스킬 창은 Enter 만)
static func is_key(event: InputEvent, code: Key) -> bool:
	return event is InputEventKey and event.pressed and not event.echo and event.keycode == code


static func is_confirm_key(event: InputEvent) -> bool:
	return event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER)


func _move_sel(delta: int) -> void:
	var focused := get_viewport().gui_get_focus_owner()
	if _showing_v22 and focused != null and _offer_canvas.is_ancestor_of(focused):
		focused.release_focus()
	if _cards.is_empty():
		return
	var canceled_skip := _skip_armed
	_skip_armed = false
	if canceled_skip and _showing_v22:
		_message = ""
		_update_offer_message()
	_sel = posmod(_sel + delta, _cards.size())
	_apply_selection()


## 선택된 카드만 두꺼운 흰 테두리로 강조한다
func _apply_selection() -> void:
	for i in _cards.size():
		if _showing_v22:
			_cards[i].select(i == _sel)
			continue
		var card: PanelContainer = _cards[i]
		var rarity: String = str(card.get_meta("rarity"))
		card.add_theme_stylebox_override("panel", _card_style(rarity, i == _sel, bool(card.get_meta("affordable"))))


func _pause_menu_open() -> bool:
	var pm = room.get_node_or_null("PauseMenu") if room != null else null
	return pm != null and pm.get("_overlay") != null and pm.get("_overlay").visible


func open() -> void:
	if EconomyManager.offers.is_empty():
		EconomyManager.refresh_offers()
	_open = true
	any_open = true
	_message = ""
	_rebuild()
	if _showing_v22:
		_set_dungeon_progress_visible(false)
	layer = OFFER_LAYER
	panel.show()
	get_tree().paused = true
	opened.emit()


func close() -> void:
	_open = false
	any_open = false
	panel.hide()
	layer = HUD_LAYER
	if _showing_v22:
		_set_dungeon_progress_visible(true)
	if not _pause_menu_open():
		get_tree().paused = false
	closed.emit()


func _set_dungeon_progress_visible(shown: bool) -> void:
	if room != null:
		var dungeon := room.get_node_or_null("DungeonUi") as DungeonUi
		if dungeon != null:
			dungeon.set_progress_visible(shown)


## 후보 3개 · 리롤 · 닫기 버튼을 다시 그린다 (키보드로 ↑↓ 고르고 Enter)
func _rebuild() -> void:
	var use_v22 := EconomyManager.v22_mode and _run_end
	if _showing_v22 != use_v22:
		_showing_v22 = use_v22
		_box.visible = not use_v22
		_offer_canvas.visible = use_v22
		panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new() if use_v22 else _panel_style())
		panel.position = Vector2.ZERO if use_v22 else get_viewport().get_visible_rect().size / 2.0
		panel.size = Vector2(1280, 720) if use_v22 else Vector2.ZERO
		if use_v22:
			panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		else:
			panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	if use_v22:
		_rebuild_v22()
		return
	_clear(_offer_canvas)
	_clear(_box)
	var title := Label.new()
	var any_affordable := false
	for o in EconomyManager.offers:
		if EconomyManager.run_sp >= EconomyManager.price_of(o):
			any_affordable = true
	title.text = "던전 끝 · 증강 제안 (한 번만 고를 수 있어요)      SP %d" % EconomyManager.run_sp + ("" if any_affordable else "      (SP 부족: 살 수 있는 증강 없음)")
	title.add_theme_font_size_override("font_size", 22)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(title)
	# 카드 3장을 가로로 놓는다 (등급에 따라 색이 다르다)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_box.add_child(row)
	_cards = []
	for i in EconomyManager.offers.size():
		var card := _card(i, EconomyManager.offers[i])
		_cards.append(card)
		row.add_child(card)
	_sel = clampi(_sel, 0, maxi(0, _cards.size() - 1))
	_apply_selection()
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override("separation", 20)
	_box.add_child(foot)
	var reroll_btn := Button.new()
	reroll_btn.name = "reroll-button"
	reroll_btn.text = "리롤 (R)  ·  무료 %d회 남음" % EconomyManager.free_rerolls if EconomyManager.free_rerolls > 0 else "리롤 (R)  ·  %d SP" % EconomyManager.reroll_price()
	if EconomyManager.v22_mode and EconomyManager.v22.rerolls_used >= AugmentV22Round.MAX_REROLLS_PER_ROUND:
		reroll_btn.text = "리롤 소진 (2/2)"
		reroll_btn.disabled = true
	reroll_btn.focus_mode = Control.FOCUS_NONE
	reroll_btn.pressed.connect(_reroll)
	foot.add_child(reroll_btn)
	var skip_btn := Button.new()
	skip_btn.name = "skip-button"
	skip_btn.text = "넘기기 (Esc)"
	skip_btn.focus_mode = Control.FOCUS_NONE
	skip_btn.pressed.connect(_request_skip)
	foot.add_child(skip_btn)
	var status := Label.new()
	status.text = _message
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(status)
	var hint := Label.new()
	hint.text = "카드 클릭 · 또는 ←→ 고르고 Enter · R 리롤 · Esc 넘기기"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(hint)


func _rebuild_v22() -> void:
	_clear(_offer_canvas)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.7)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_offer_canvas.add_child(shade)
	var layout := Control.new()
	layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.set_anchors_preset(Control.PRESET_CENTER)
	layout.offset_left = -640
	layout.offset_top = -360
	layout.offset_right = 640
	layout.offset_bottom = 360
	_offer_canvas.add_child(layout)
	_offer_image(layout, OFFER_TITLE, Rect2(400, 5, 480, 90))
	_offer_label(layout, "아공간의 축복", Rect2(400, 39, 480, 42), 29)
	_offer_image(layout, OFFER_SP, Rect2(1050, 16, 200, 68))
	_offer_label(layout, "보유 SP  %d" % EconomyManager.run_sp, Rect2(1104, 31, 140, 38), 21)
	_cards = []
	for i in EconomyManager.offers.size():
		var data: Dictionary = EconomyManager.offers[i]
		var card := OfferCardB.new()
		card.position = Vector2(640 + (i - (EconomyManager.offers.size() - 1) / 2.0) * 320 - 144, 120)
		layout.add_child(card)
		card.setup(data, _rarity_name(str(data["rarity"])))
		card.mouse_entered.connect(func() -> void:
			if _open and _sel != i and not _skip_armed:
				_sel = i
				_apply_selection())
		card.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and _open and _run_end:
				card.accept_event()
				_sel = i
				_buy(i))
		_cards.append(card)
		card.play_intro(i)
	_sel = clampi(_sel, 0, maxi(0, _cards.size() - 1))
	_apply_selection()
	var used := EconomyManager.v22.rerolls_used
	var cost := "무료 %d회" % EconomyManager.free_rerolls if EconomyManager.free_rerolls > 0 else "%d SP" % EconomyManager.reroll_price()
	var exhausted := used >= AugmentV22Round.MAX_REROLLS_PER_ROUND
	var reroll := _offer_button(layout, "reroll-button", OFFER_REROLL, Rect2(368, 565, 304, 72),
		"리롤 소진 (2/2)" if exhausted else "리롤 (R) · %s · %d/2" % [cost, used], _reroll)
	_offer_image(reroll.get_child(0), OFFER_REFRESH, Rect2(43, 24, 24, 24))
	reroll.disabled = exhausted
	_update_offer_button(reroll)
	_offer_button(layout, "skip-button", OFFER_SKIP, Rect2(682, 571, 216, 60), "넘기기 (Esc)", _request_skip)
	_skip_plate = Panel.new()
	_skip_plate.position = Vector2(250, 633)
	_skip_plate.size = Vector2(780, 40)
	_skip_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_skip_plate.add_theme_stylebox_override("panel", PopupStyle.flat(PopupStyle.PARCHMENT_FLAT, PopupStyle.WINE, 3))
	layout.add_child(_skip_plate)
	var icon := PopupStyle.warning_icon(PopupStyle.WINE, 28.0)
	icon.position = Vector2(14, 5)
	_skip_plate.add_child(icon)
	_offer_warning = _offer_label(layout, "", Rect2(140, 629, 1000, 20), 15)
	_offer_warning.add_theme_color_override("font_color", PopupStyle.WINE)
	_offer_status = _offer_label(layout, "", Rect2(140, 629, 1000, 38), 14)
	_offer_image(layout, OFFER_KEYS, Rect2(320, 673, 640, 44))
	_normal_hints = _offer_hint_row(layout, [
		["클릭", "카드 선택", 404], ["← →", "이동", 518], ["Enter", "확정", 611],
		["R", "리롤", 721], ["Esc", "넘기기", 803],
	])
	_skip_hints = _offer_hint_row(layout, [
		["Esc / Enter / Space", "넘기기 확정", 406, 135, 84],
		["← → / A / D", "확인 취소", 648, 96, 75],
	])
	_update_offer_message()


func _offer_hint_row(layout: Control, entries: Array) -> Control:
	var row := Control.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_child(row)
	for entry in entries:
		var x: float = entry[2]
		var width: float = entry[3] if entry.size() > 3 else (56.0 if entry[0] == "Enter" else 40.0)
		var text_width: float = entry[4] if entry.size() > 4 else (64.0 if entry[0] == "클릭" else 46.0)
		var cap := _offer_label(row, entry[0], Rect2(x, 683, width, 24), 14)
		var cap_style := StyleBoxFlat.new()
		cap_style.bg_color = Color("#312340")
		cap_style.border_color = Color("#c89c58")
		cap_style.set_border_width_all(1)
		cap_style.set_corner_radius_all(4)
		cap.add_theme_stylebox_override("normal", cap_style)
		_offer_label(row, entry[1], Rect2(x + width + 3, 683, text_width, 24), 14)
	return row


func _offer_label(parent: Control, value: String, bounds: Rect2, font_size: int) -> Label:
	var label := Label.new()
	label.text = value
	label.position = bounds.position
	label.size = bounds.size
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color("#fff4dc"))
	parent.add_child(label)
	return label


func _offer_image(parent: Control, texture: Texture2D, bounds: Rect2) -> TextureRect:
	var image := TextureRect.new()
	image.texture = texture
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.position = bounds.position
	image.size = bounds.size
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(image)
	return image


func _offer_button(parent: Control, node_name: String, texture: Texture2D, bounds: Rect2,
		value: String, action: Callable) -> TextureButton:
	var button := TextureButton.new()
	button.name = node_name
	button.position = bounds.position
	button.size = bounds.size
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.tooltip_text = value
	parent.add_child(button)
	var visual := _offer_image(button, texture, Rect2(Vector2.ZERO, bounds.size))
	visual.pivot_offset = bounds.size / 2.0
	var left := 60.0 if node_name == "reroll-button" else 0.0
	_offer_label(visual, value, Rect2(left, 0, bounds.size.x - left - (24.0 if left else 0.0), bounds.size.y), 17)
	for changed: Signal in [button.mouse_entered, button.mouse_exited, button.focus_entered,
			button.focus_exited, button.button_down, button.button_up]:
		changed.connect(_update_offer_button.bind(button))
	button.pressed.connect(action)
	return button


func _update_offer_button(button: TextureButton) -> void:
	var visual := button.get_child(0) as TextureRect
	if button.disabled:
		visual.modulate = Color(0.57, 0.53, 0.62)
	elif button.button_pressed:
		visual.modulate = Color(0.8, 0.73, 0.8)
	elif button.has_focus():
		visual.modulate = Color(1.36, 1.22, 0.86)
	elif button.is_hovered():
		visual.modulate = Color(1.18, 1.12, 1.22)
	else:
		visual.modulate = Color.WHITE
	visual.scale = Vector2.ONE * (0.97 if button.button_pressed and not button.disabled else 1.0)


## 증강 카드 한 장: 등급 색 배경, 등급 · 이름 · 설명 · 보유 · 구매 버튼
func _card(i: int, a: Dictionary) -> Control:
	var card := PanelContainer.new()
	card.name = "offer-%d-card" % i
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	# 마우스를 올리면 그 증강으로 선택이 옮겨 간다 (키보드 선택과 같은 표시)
	card.mouse_entered.connect(func() -> void:
		if _open and _run_end and _sel != i:
			_sel = i
			_apply_selection())
	card.gui_input.connect(func(ev: InputEvent) -> void:
		# 카드 클릭 = 바로 구매 (SP 가 모자라면 구매 실패 메시지)
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and _open and _run_end:
			_sel = i
			_buy(i)
			card.get_viewport().set_input_as_handled())
	card.custom_minimum_size = Vector2(230, 200)
	card.set_meta("rarity", str(a["rarity"]))
	var affordable := EconomyManager.run_sp >= EconomyManager.price_of(a)
	card.set_meta("affordable", affordable)
	card.add_theme_stylebox_override("panel", _card_style(str(a["rarity"]), false, affordable))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)
	var rarity := Label.new()
	rarity.text = "[ %s ]" % _rarity_name(str(a["rarity"]))
	rarity.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(rarity)
	var name_label := Label.new()
	name_label.text = str(a["name"])
	name_label.add_theme_font_size_override("font_size", 20)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(name_label)
	var desc := Label.new()
	desc.text = "%s\n보유 %d / %d" % [str(a["desc"]), EconomyManager.augments.get(a["id"], 0), int(a["max"])]
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(200, 60)
	v.add_child(desc)
	var price := Label.new()
	price.name = "offer-%d-price" % i
	if affordable:
		price.text = "구매 %d SP  (Enter)" % EconomyManager.price_of(a)
	else:
		price.text = "SP 부족 · %d SP 필요" % EconomyManager.price_of(a)
		price.add_theme_color_override("font_color", Color(0.85, 0.5, 0.5))
	price.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(price)
	return card


func _card_style(rarity: String, selected: bool, affordable: bool = true) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	var bg := Color(0.30, 0.34, 0.40)
	var edge := Color(0.75, 0.80, 0.85)
	match rarity:
		"rare":
			bg = Color(0.12, 0.30, 0.55)
			edge = Color(0.45, 0.75, 1.0)
		"epic":
			bg = Color(0.34, 0.13, 0.50)
			edge = Color(0.90, 0.55, 1.0)
	# 지금 살 수 없는 카드는 회색으로 흐리게 (등급 색은 테두리에만 남긴다)
	if not affordable:
		bg = Color(0.20, 0.20, 0.22)
		edge = edge.lerp(Color(0.4, 0.4, 0.4), 0.7)
	box.bg_color = bg
	box.border_color = Color(1.0, 0.95, 0.4) if selected else edge
	box.set_border_width_all(6 if selected else 3)
	box.set_corner_radius_all(10)
	box.set_content_margin_all(12)
	return box


func _panel_style() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.08, 0.09, 0.12, 0.95)
	box.border_color = Color(0.5, 0.5, 0.6)
	box.set_border_width_all(2)
	box.set_corner_radius_all(12)
	box.set_content_margin_all(20)
	return box


## 구매에 성공하면 제안을 닫는다 (증강 선택 = 한 번의 선택). 실패하면 열어 둔 채 메시지만 보여 준다
func _buy(index: int) -> void:
	_skip_armed = false
	if EconomyManager.buy_offer(index, ItemManager, room):
		_message = ""
		_finish()
	else:
		_message = "SP 가 모자라요"
		_update_offer_message()


## 넘기기는 한 번 더 확인한다 (Esc 실수로 증강을 잃지 않도록). 첫 누름은 확인 문구만 보인다
func _request_skip() -> void:
	if not _skip_armed:
		_skip_armed = true
		_message = "이번 증강을 선택하지 않고 넘어가시겠습니까?\n이번 획득 기회는 사라지며, 표시된 증강은 이후 다시 등장할 수 있습니다."
		_update_offer_message()
		return
	_finish()


func _update_offer_message() -> void:
	if _showing_v22:
		_normal_hints.visible = not _skip_armed
		_skip_hints.visible = _skip_armed
		_offer_warning.visible = _skip_armed
		_offer_warning.text = _message.get_slice("\n", 0) if _skip_armed else ""
		_skip_plate.visible = _skip_armed
		_offer_warning.position.y = 636.0 if _skip_armed else 629.0
		_offer_status.position.y = 654.0 if _skip_armed else 629.0
		_offer_status.size.y = 18.0 if _skip_armed else 38.0
		if _skip_armed:
			_offer_status.add_theme_color_override("font_color", PopupStyle.INK)
		else:
			_offer_status.add_theme_color_override("font_color", Color("#fff4dc"))
		_offer_status.text = _message.get_slice("\n", 1) if _skip_armed else _message
	else:
		_rebuild()


## 제안을 닫고 후보를 버린다 (다시 뽑지 않는다). 판 마무리를 부른다
func _finish() -> void:
	closed_by_esc_frame = Engine.get_process_frames()
	_skip_armed = false
	close()
	_run_end = false
	EconomyManager.offers = []
	if EconomyManager.v22_mode:
		# V2.2: 고르거나 넘긴 결과를 저장한다 (복원해도 선택 화면을 다시 열지 않는다)
		EconomyManager.v22_close()
		SaveService.save_point("dungeon_clear")
	var d := _done
	_done = Callable()
	if d.is_valid():
		d.call()


func _reroll() -> void:
	_skip_armed = false
	if EconomyManager.reroll():
		_message = "후보를 다시 뽑았어요"
		if EconomyManager.v22_mode:
			# V2.2: 리롤 한 번을 저장한다 (로드해도 횟수 · 후보가 되돌아가지 않도록)
			SaveService.save_point("dungeon_clear")
		_rebuild()
	else:
		match EconomyManager.v22_reroll_error if EconomyManager.v22_mode else "insufficient_sp":
			"round_limit":
				_message = "리롤 소진 (2/2)"
			"insufficient_sp":
				_message = "SP 가 모자라요"
			_:
				_message = "바꿀 수 있는 후보가 없어요"
		_update_offer_message()


func _rarity_name(r: String) -> String:
	return {"normal": "일반", "rare": "희귀", "epic": "전설"}.get(r, r)


func _clear(box: Node) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
