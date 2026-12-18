# 멀티 엔딩 3단계: 히든 엔딩 선택 화면 (정산 전). 카드를 눌러 고르고 "결말 선택" 으로 확정한다. 카드 클릭만으로는 정산하지 않는다
class_name EndingChoice
extends Control

signal confirmed(ending_id: String)

const ARM_SEC := 0.25
const GOLD := Color(1, 0.88, 0.5)
const LAVENDER := Color(0.82, 0.74, 1.0)
const DIM := Color(0.62, 0.58, 0.72)
const CARD_W := 210.0
const CARD_H := 170.0

var _ids: Array = []
var _selected := ""
var _cards := {}
var _confirm_btn: Button
var _error: Label
var _armed := false
var _locked := false
var _arm_timer: SceneTreeTimer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


## 후보 ID 목록으로 화면을 연다 (2~5개). 처음에는 아무것도 선택되어 있지 않고 확정 버튼은 꺼져 있다
func open(ids: Array) -> void:
	_ids = EndingCodex.choice_order(ids)
	_selected = ""
	_locked = false
	_armed = false
	_build()
	_arm_timer = get_tree().create_timer(ARM_SEC, true)
	_arm_timer.timeout.connect(func() -> void:
		_armed = true
		_refresh())
	_refresh()


func selected_id() -> String:
	return _selected


func show_error(text: String) -> void:
	_locked = false
	_error.text = text
	_refresh()


func _build() -> void:
	for c in get_children():
		c.queue_free()
	_cards.clear()
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.02, 0.1, 0.9)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel_style())
	panel.custom_minimum_size = Vector2(1100, 0)
	add_child(panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	panel.add_child(col)

	var title := _label("모험이 끝난 후", 34, GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	var sub := _label("이제 어떤 삶을 살아갈까?", 18, LAVENDER)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(sub)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	col.add_child(row)
	for id: String in _ids:
		var card := _card(id)
		row.add_child(card)
		_cards[id] = card

	_error = _label("", 15, Color(1, 0.55, 0.5))
	_error.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_error)

	var foot := _label("이번 모험에서는 하나의 결말만 선택할 수 있습니다.", 16, DIM)
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(foot)

	_confirm_btn = Button.new()
	_confirm_btn.text = tr("결말 선택")
	_confirm_btn.custom_minimum_size = Vector2(240, 48)
	_confirm_btn.add_theme_font_size_override("font_size", 20)
	_confirm_btn.pressed.connect(_on_confirm)
	col.add_child(_confirm_btn)
	_confirm_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_fit_panel.call_deferred(panel)


func _fit_panel(panel: Control) -> void:
	# 1280×720 안에 들어오도록 가운데에 놓는다 (잘리지 않게 최소 크기를 측정해 맞춘다)
	var s := panel.get_combined_minimum_size()
	panel.position = Vector2((1280 - s.x) * 0.5, (720 - s.y) * 0.5)
	panel.size = s


func _card(id: String) -> Button:
	var txt: Dictionary = EndingCodex.choice_text(id)
	var b := Button.new()
	b.custom_minimum_size = Vector2(CARD_W, CARD_H)
	b.focus_mode = Control.FOCUS_ALL
	b.text = "%s\n\n%s" % [tr(str(txt["title"])), tr(str(txt["desc"]))]
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", 17)
	b.pressed.connect(_on_card.bind(id))
	return b


func _on_card(id: String) -> void:
	if _locked or not _armed:
		return
	_selected = id
	_refresh()


func _on_confirm() -> void:
	# 선택 없이 · 잠금 중 · 입력 대기 중에는 확정되지 않는다 (중복 확정 방지)
	if _locked or not _armed or _selected == "":
		return
	_locked = true
	_error.text = ""
	_refresh()
	confirmed.emit(_selected)


func _refresh() -> void:
	for id in _cards:
		var b: Button = _cards[id]
		b.disabled = _locked or not _armed
		b.add_theme_stylebox_override("normal", _card_style(id == _selected, false))
		b.add_theme_stylebox_override("hover", _card_style(id == _selected, true))
		b.add_theme_stylebox_override("focus", _card_style(id == _selected, true))
		b.add_theme_stylebox_override("disabled", _card_style(id == _selected, false))
	if _confirm_btn != null:
		_confirm_btn.disabled = _locked or not _armed or _selected == ""


func _input(event: InputEvent) -> void:
	if DebugMenu.blocking():
		return  # 전역 디버그 메뉴가 열려 있으면 이 화면은 입력을 받지 않는다
	# 선택 화면이 열려 있는 동안 ESC · 메뉴 키가 정산 없이 다른 화면을 열지 못하게 막는다
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


func _panel_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.14, 0.08, 0.24, 0.97)
	s.border_color = Color(0.82, 0.66, 0.3)
	s.set_border_width_all(3)
	s.set_corner_radius_all(16)
	s.set_content_margin_all(28)
	return s


func _card_style(chosen: bool, hot: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.22, 0.14, 0.36) if not hot else Color(0.3, 0.2, 0.46)
	s.border_color = GOLD if chosen else Color(0.5, 0.4, 0.7)
	s.set_border_width_all(4 if chosen else 2)
	s.set_corner_radius_all(12)
	s.set_content_margin_all(12)
	return s
