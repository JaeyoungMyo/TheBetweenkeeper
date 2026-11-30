# 스킬 트리 화면 (메인 메뉴). 영구 포인트로 스킬을 찍는다. 선행 스킬을 찍어야 다음 스킬이 열린다.
# 열: 이동·생존 / 탐색·대시 / 준비. 행: 위에서 아래로 깊어진다. 판 중에는 열리지 않는다 (메인 메뉴에서만)
class_name SkillPanel
extends Control

const COLUMN_TITLES := ["이동 · 생존", "탐색 · 대시", "준비"]

var _points: Label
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
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	center.add_child(column)
	column.add_child(_centered("스킬 트리", 34))
	_points = _centered("", 20)
	column.add_child(_points)
	# 제목 줄과 스킬 칸을 한 격자에 넣어 열이 항상 맞게 한다. 행 우선 3열 x (제목 1 + 3행)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 10)
	column.add_child(grid)
	for t in COLUMN_TITLES:
		grid.add_child(_centered(t, 18))
	var cells := {}
	for s in MetaService.SKILLS:
		cells[Vector2i(int(s.get("col", 0)), int(s.get("row", 0)))] = s
	for row in 3:
		for col in 3:
			var key := Vector2i(col, row)
			if cells.has(key):
				var s: Dictionary = cells[key]
				var b := Button.new()
				b.custom_minimum_size = Vector2(250, 84)
				UiStyle.button(b)
				b.alignment = HORIZONTAL_ALIGNMENT_LEFT
				b.pressed.connect(_upgrade.bind(s["id"]))
				grid.add_child(b)
				_buttons[s["id"]] = b
			else:
				var empty := Control.new()
				empty.custom_minimum_size = Vector2(250, 84)
				grid.add_child(empty)
	var close := Button.new()
	close.text = "뒤로"
	close.custom_minimum_size = Vector2(160, 44)
	close.add_theme_stylebox_override("normal", UiStyle.panel_box(1.0))
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(_close)
	column.add_child(close)
	_back = close
	column.add_child(_centered("포인트는 판을 끝내거나 환생할 때 쌓인다. 찍은 스킬은 계속 남는다. 선행 스킬을 찍어야 다음 스킬이 열린다.", 14))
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
	_points.text = "보유 스킬 포인트 %d    환생 %d 회" % [MetaService.points, MetaService.rebirths]
	for s in MetaService.SKILLS:
		var b: Button = _buttons[s["id"]]
		var lv := MetaService.level(s["id"])
		var max_lv: int = (s["costs"] as Array).size()
		var cost := MetaService.next_cost(s["id"])
		var state := "최대" if cost < 0 else "다음 %d 포인트" % cost
		var kind := "패시브" if s["kind"] == "passive" else "액티브"
		var lock := ""
		if not MetaService.requirement_met(s["id"]):
			lock = "\n잠김: %s Lv %d 필요" % [_skill_name(str(s["requires"])), int(s["req_level"])]
		b.text = "%s [%s]  Lv %d/%d  %s\n%s%s" % [s["name"], kind, lv, max_lv, state, s["desc"], lock]
		b.disabled = not MetaService.can_upgrade(s["id"])


func _skill_name(id: String) -> String:
	for s in MetaService.SKILLS:
		if s["id"] == id:
			return str(s["name"])
	return id


func _upgrade(id: String) -> void:
	MetaService.upgrade(id)
	refresh()
