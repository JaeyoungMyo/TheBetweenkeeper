# 선반 패널: 칸별 아이템 목록 (FR-03). 키보드로만 고른다 (마우스 없음)
class_name ShelfPanel
extends PanelContainer


var _box := VBoxContainer.new()
## 키보드 선택: ↑↓ 로 칸을 고르고, ←→ 로 그 칸 안의 아이템을 고른다
var _order: Array[int] = []
## 칸별 아이템 id 목록과 선택된 칸
var _slot_ids: Array = []
var _sel_slot := 0
var _slot_bgs: Array = []
var _buttons := {}
var _selected_id := -1
## Space 로 표시한 아이템 id (X 를 누르면 표시한 것을 한 번에 꺼낸다)
var _marked: Array[int] = []
## 선반을 ESC 로 닫은 프레임 (같은 입력으로 메뉴가 열리지 않도록 메뉴가 확인한다)
static var closed_by_esc_frame := -1
## 아이템 id → 칸 번호
var _slot_of := {}


func _ready() -> void:
	custom_minimum_size = Vector2(196, 480)
	add_child(_box)
	hide()


func show_for(state: FacilityState, items: Dictionary, title := "") -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	# 키보드만 쓴다: 닫기는 E, 칸 추가는 + 키 (안내 글만 보여 준다)
	if title != "":
		var hint := Label.new()
		hint.name = "shelf-title"
		hint.text = "%s  ·  E · ESC: 선반 닫기" % title
		hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_box.add_child(hint)
		var keys := Label.new()
		keys.name = "shelf-keys"
		keys.text = "숫자 키 넣기 · ↑↓ 칸 · ←→ 아이템 · Space 표시 · X 꺼내기"
		keys.add_theme_font_size_override("font_size", 12)
		keys.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		keys.modulate = Color(1, 1, 1, 0.7)
		keys.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_box.add_child(keys)
	_order.clear()
	_marked.clear()
	_buttons.clear()
	_slot_of.clear()
	_slot_ids.clear()
	_slot_bgs.clear()
	for i in state.slot_count:
		_box.add_child(_make_slot(state, items, i))
	_sel_slot = clampi(_sel_slot, 0, state.slot_count - 1)
	if _slot_of.has(_selected_id):
		_sel_slot = _slot_of[_selected_id]
	else:
		_selected_id = _first_in(_sel_slot)
	_highlight()
	show()


## ←/→ (delta -1/+1): 선택된 칸 안의 아이템을 고른다 (칸 안에서 순환)
func move_selection(delta: int) -> void:
	var ids: Array = _slot_ids[_sel_slot] if _sel_slot < _slot_ids.size() else []
	if ids.is_empty():
		return
	var idx := ids.find(_selected_id)
	_selected_id = ids[posmod(idx + delta, ids.size())] if idx >= 0 else ids[0]
	_highlight()


## ↑/↓ (delta -1/+1): 칸 1 ↔ 칸 N 사이를 옮긴다 (순환). 옮긴 칸의 첫 아이템을 고른다
func move_slot(delta: int) -> void:
	if _slot_ids.is_empty():
		return
	_sel_slot = posmod(_sel_slot + delta, _slot_ids.size())
	_selected_id = _first_in(_sel_slot)
	_highlight()


## 선반을 새로 열었을 때: 칸 1 의 첫 아이템을 고른다 (없으면 -1)
func reset_selection() -> void:
	_sel_slot = 0
	_selected_id = _first_in(0)
	_highlight()


func selected_slot() -> int:
	return _sel_slot


func _first_in(slot: int) -> int:
	if slot < 0 or slot >= _slot_ids.size() or _slot_ids[slot].is_empty():
		return -1
	return _slot_ids[slot][0]


## X: 선택된 아이템 id (없으면 -1)
func selected_id() -> int:
	return _selected_id


## Space: 선택한 아이템을 표시하거나 표시를 뗀다
func toggle_mark() -> void:
	if _selected_id < 0:
		return
	if _marked.has(_selected_id):
		_marked.erase(_selected_id)
	else:
		_marked.append(_selected_id)
	_highlight()


## X 로 꺼낼 대상: 표시한 아이템 (없으면 고른 아이템 하나). 칸 순서대로 돌려준다
func take_targets() -> Array[int]:
	var out: Array[int] = []
	if not _marked.is_empty():
		for slot_ids in _slot_ids:
			for id in slot_ids:
				if _marked.has(id):
					out.append(id)
	elif _selected_id >= 0:
		out.append(_selected_id)
	return out


func clear_marks() -> void:
	_marked.clear()
	_highlight()


func _highlight() -> void:
	for id in _buttons:
		var b: Button = _buttons[id]
		var marked := _marked.has(id)
		# 표시는 이름 앞에 붙이지 않고 오른쪽 위 작은 배지로 보여 준다 (이름이 잘리지 않게)
		var badge := b.get_node_or_null("mark-badge") as Label
		if badge != null:
			badge.visible = marked
		var sel: bool = id == _selected_id
		# 표시한 아이템은 ✔ 배지로만 구분한다 (글자 색은 바꾸지 않는다)
		b.modulate = Color(1.0, 0.92, 0.45) if sel else Color.WHITE
		# 선택된 아이템은 노란 네모 테두리로 강조한다
		if sel:
			var box := StyleBoxFlat.new()
			box.bg_color = Color(0.45, 0.36, 0.12, 0.9)
			box.border_color = Color(1.0, 0.85, 0.2)
			box.set_border_width_all(3)
			box.set_corner_radius_all(2)
			for s in ["normal", "hover", "pressed", "focus"]:
				b.add_theme_stylebox_override(s, box)
		else:
			for s in ["normal", "hover", "pressed", "focus"]:
				b.remove_theme_stylebox_override(s)
	for i in _slot_bgs.size():
		_slot_bgs[i].color = Color(0.36, 0.28, 0.14) if i == _sel_slot else Color(0.2, 0.16, 0.12)


func _make_slot(state: FacilityState, items: Dictionary, i: int) -> Control:
	var slot := Control.new()
	slot.name = "shelf-slot-%d" % i
	slot.custom_minimum_size = Vector2(180, 446.0 / state.slot_count - 10)
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := ColorRect.new()
	bg.color = Color(0.2, 0.16, 0.12)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(bg)
	_slot_bgs.append(bg)
	_slot_ids.append(state.slot_items[i].duplicate())
	# 칸 안의 아이템은 스크롤 격자에 작은 칸으로 보인다 (6개 이상도 모두 보이고 누를 수 있다)
	var label := Label.new()
	label.text = "[%d] 칸 %d: %d / %d" % [i + 1, i + 1, WeightRules.total(state.slot_weights[i]), state.slot_limit]
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.position = Vector2(4, 2)
	slot.add_child(label)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(0, 22)
	scroll.size = Vector2(180, slot.custom_minimum_size.y - 24)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	slot.add_child(scroll)
	var grid := GridContainer.new()
	# 칸 폭 180 안에 들어가도록 한 줄에 2개 (3개면 폭을 넘어 옆으로 밀려 안 보인다)
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	scroll.add_child(grid)
	for id in state.slot_items[i]:
		var item: ItemInstance = items[id]
		var entry := _compact_entry(item)
		grid.add_child(entry)
		_order.append(id)
		_buttons[id] = entry
		_slot_of[id] = i
	return slot


## 선반 칸용 작은 항목: 아이콘 + 짧은 이름 (칸에 많이 들어가도록)
func _compact_entry(item: ItemInstance) -> Button:
	var b := Button.new()
	b.name = "item-entry-%d" % item.instance_id
	b.text = item.data.display_name
	b.set_meta("base_text", item.data.display_name)
	b.icon = item.data.icon()
	b.expand_icon = true
	b.custom_minimum_size = Vector2(80, 30)
	b.clip_text = true
	var badge := Label.new()
	badge.name = "mark-badge"
	badge.text = "✔"
	badge.visible = false
	badge.add_theme_color_override("font_color", Color(0.3, 1.0, 0.4))
	badge.add_theme_color_override("font_outline_color", Color.BLACK)
	badge.add_theme_constant_override("outline_size", 4)
	badge.add_theme_font_size_override("font_size", 12)
	badge.anchor_left = 1.0
	badge.anchor_right = 1.0
	badge.offset_left = -13
	badge.offset_top = -3
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(badge)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.focus_mode = Control.FOCUS_NONE
	return b
