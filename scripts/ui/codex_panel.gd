# 도감: 한 번이라도 얻은 아이템 · 스킬 · 증강만 보여 준다. 얻지 않은 것은 이름도 나오지 않고 개수로만 남은 수를 알린다.
# 메인 메뉴 (도감 버튼) 와 메뉴 (P · ESC) 에서 연다. ←→ 탭, ↑↓ 스크롤, ESC · P 닫기
class_name CodexPanel
extends Control

const TABS := ["아이템", "스킬", "증강"]
const SCROLL_STEP := 48.0

var _tab := 0
var _title: Label
var _tabs_label: Label
var _summary: Label
var _scroll: ScrollContainer
var _list: VBoxContainer
var _bg: ColorRect
var _column: VBoxContainer
var _augments: Array = []
var _items: Array = []
## 닫힌 프레임 (같은 프레임에 메뉴가 P 입력을 다시 받아 열리지 않도록)
var closed_frame := -1
signal closed


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bg = ColorRect.new()
	_bg.color = Color(0.07, 0.06, 0.1, 1.0)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_BEGIN
	column.add_theme_constant_override("separation", 12)
	add_child(column)
	_column = column
	_title = _label("도감", 32)
	column.add_child(_title)
	_tabs_label = _label("", 22)
	column.add_child(_tabs_label)
	_summary = _label("", 20)
	column.add_child(_summary)
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(760, 420)
	_scroll.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_scroll.focus_mode = Control.FOCUS_NONE
	column.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.custom_minimum_size = Vector2(740, 0)
	_list.add_theme_constant_override("separation", 14)
	_scroll.add_child(_list)
	column.add_child(_label("←→ 탭 · ↑↓ 스크롤 · ESC 또는 P 닫기", 16))
	visible = false


func show_panel() -> void:
	# 열 때마다 화면 전체로 다시 맞춘다 (메뉴 안에 놓일 때 크기가 0 으로 남는 경우를 막는다)
	_fit_to_viewport()
	_items = _all_items()
	_augments = _load_augments()
	_tab = 0
	show()
	refresh()


## 화면 전체를 덮는다. 메뉴 안에서는 앵커 크기가 0 으로 남을 수 있어 실제 크기를 직접 준다
func _fit_to_viewport() -> void:
	var vp := get_viewport_rect().size
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = vp
	_bg.position = Vector2.ZERO
	_bg.size = vp
	_column.position = Vector2(0, 40)
	_column.size = Vector2(vp.x, vp.y - 70)


func _label(text: String, font_size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_size)
	return l


## 탭과 요약, 목록을 현재 기록에 맞춰 다시 그린다
func refresh() -> void:
	var tab_text := ""
	for i in TABS.size():
		tab_text += ("[ %s ]" if i == _tab else "  %s  ") % TABS[i] + "   "
	_tabs_label.text = tab_text.strip_edges()
	for c in _list.get_children():
		c.queue_free()
		_list.remove_child(c)
	var total := 0
	var got := 0
	# 각 항목: [이름, 설명 한 줄] (설명은 회색 작은 글씨로 이름 아래에 둔다)
	var entries: Array = []
	match _tab:
		0:
			total = _items.size()
			for d: ItemData in _items:
				if String(d.item_id) in MetaService.codex_items:
					got += 1
					entries.append([d.display_name, "%s · 무게 %d" % [d.category, d.weight]])
		1:
			total = MetaService.SKILLS.size()
			for s: Dictionary in MetaService.SKILLS:
				if str(s["id"]) in MetaService.codex_skills:
					got += 1
					entries.append([s["name"], str(s.get("desc", ""))])
		2:
			total = _augments.size()
			for a: Dictionary in _augments:
				if str(a["id"]) in MetaService.codex_augments:
					got += 1
					entries.append([a["name"], str(a.get("desc", ""))])
	_summary.text = "획득 %d / %d · 남은 %d" % [got, total, total - got]
	if entries.is_empty():
		_list.add_child(_label("아직 얻은 것이 없습니다", 20))
	for e in entries:
		_list.add_child(_entry(e[0], e[1]))
	_scroll.scroll_vertical = 0


## 목록의 한 줄: 이름 (크게) 과 설명 (작게, 회색)
func _entry(title: String, detail: String) -> Control:
	# 설명이 이름으로 시작하면 이름을 뺀다 ("이동 속도 +10%" → "+10%"), 중복 표시를 막는다
	if detail.begins_with(title) and detail.length() > title.length():
		detail = detail.substr(title.length()).strip_edges()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name_label := Label.new()
	name_label.text = title
	name_label.add_theme_font_size_override("font_size", 20)
	name_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.7))
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(name_label)
	var detail_label := Label.new()
	detail_label.text = detail
	detail_label.add_theme_font_size_override("font_size", 16)
	detail_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.75))
	detail_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(detail_label)
	return box


func _all_items() -> Array:
	var out: Array = []
	for f in DirAccess.get_files_at("res://data/items"):
		if f.ends_with(".tres"):
			var d = load("res://data/items/" + f)
			if d is ItemData:
				out.append(d)
	return out


func _load_augments() -> Array:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/augments/augments.json"))
	return parsed if parsed is Array else []


func _close() -> void:
	closed_frame = Engine.get_process_frames()
	hide()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		_close()
	elif event.is_action_pressed("ui_left"):
		_tab = (_tab + TABS.size() - 1) % TABS.size()
		refresh()
	elif event.is_action_pressed("ui_right"):
		_tab = (_tab + 1) % TABS.size()
		refresh()
	elif event.is_action_pressed("ui_down"):
		_scroll.scroll_vertical += int(SCROLL_STEP)
	elif event.is_action_pressed("ui_up"):
		_scroll.scroll_vertical -= int(SCROLL_STEP)
	else:
		return
	get_viewport().set_input_as_handled()
