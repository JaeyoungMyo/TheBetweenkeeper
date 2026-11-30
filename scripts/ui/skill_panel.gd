# 스킬 화면 (메인 메뉴). 영구 포인트로 스킬을 찍는다. 판 중에는 열리지 않는다 (메인 메뉴에서만)
class_name SkillPanel
extends Control

var _points: Label
var _list: VBoxContainer
var _buttons: Dictionary = {}
var _back: Button
## 닫혔을 때 (메인 메뉴가 라벨을 갱신하고 포커스를 되돌린다)
signal closed


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.07, 0.11, 1.0)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	# 화면 가운데에 한 열로 쌓는다 (제목·목록·버튼이 같은 중심선)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(620, 0)
	column.add_theme_constant_override("separation", 12)
	center.add_child(column)
	var title := _centered("스킬", 36)
	column.add_child(title)
	_points = _centered("", 20)
	column.add_child(_points)
	_list = VBoxContainer.new()
	_list.custom_minimum_size = Vector2(620, 0)
	_list.add_theme_constant_override("separation", 8)
	column.add_child(_list)
	for s in MetaService.SKILLS:
		var b := Button.new()
		b.custom_minimum_size = Vector2(620, 52)
		UiStyle.button(b)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(_upgrade.bind(s["id"]))
		_list.add_child(b)
		_buttons[s["id"]] = b
	var close := Button.new()
	close.text = "뒤로"
	close.custom_minimum_size = Vector2(160, 44)
	close.add_theme_stylebox_override("normal", UiStyle.panel_box(1.0))
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(_close)
	column.add_child(close)
	_back = close
	column.add_child(_centered("포인트는 판을 끝내거나 환생할 때 쌓인다. 찍은 스킬은 계속 남는다.", 16))
	hide()


func _centered(text: String, font_size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func show_panel() -> void:
	refresh()
	show()
	# 쓸 수 있는 첫 스킬에 포커스, 없으면 뒤로 (비활성 버튼에는 포커스가 가지 않는다)
	for s in MetaService.SKILLS:
		if not _buttons[s["id"]].disabled:
			_buttons[s["id"]].call_deferred("grab_focus")
			return
	_back.call_deferred("grab_focus")


func _close() -> void:
	hide()
	closed.emit()


func refresh() -> void:
	_points.text = "보유 포인트 %d    환생 포인트 %d    환생 %d 회" % [MetaService.points, MetaService.rebirth_points, MetaService.rebirths]
	for s in MetaService.SKILLS:
		var b: Button = _buttons[s["id"]]
		var lv := MetaService.level(s["id"])
		var max_lv: int = (s["costs"] as Array).size()
		var cost := MetaService.next_cost(s["id"])
		var state := "최대" if cost < 0 else "다음 %d 포인트" % cost
		b.text = "%s  [%s]  Lv %d/%d  %s\n      %s" % [s["name"], "패시브" if s["kind"] == "passive" else "액티브", lv, max_lv, state, s["desc"]]
		b.disabled = not MetaService.can_upgrade(s["id"])


func _upgrade(id: String) -> void:
	MetaService.upgrade(id)
	refresh()
