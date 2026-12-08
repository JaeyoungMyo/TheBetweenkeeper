# E 창 (보자기 창). 왼쪽에 보자기 (주운 아이템 아이콘), 오른쪽은 모드에 따라 맵 · 선반 · 전달구역 (INV-03 ~ 05)
# 7단계: 보자기는 화면 왼쪽 열 자리 (맵 왼쪽 바깥), 선반 · 포탈은 맵 오른쪽 위에 겹쳐 띄운다 (그 모드에서는 이동이 잠긴다)
# 3단계: 드래그 앤 드롭 공통. 칸 (ItemSlot) 과 넓은 자리 (DropArea) 는 판정을 이 창의 can_drop · drop 에 맡기고,
#        창은 방 (StorageRoom) 이 넣어 준 accept_check · drop_handler 로 실제 규칙을 부른다
class_name InventoryWindow
extends Control

const PANEL_RECT := Rect2(6, 80, 204, 480)  # 화면 왼쪽, 맵 벽 (x 213 ~) 바깥 (설계 해상도 1280 x 720, INV-01 · 03)
const ZONE_RECT := Rect2(872, 80, 400, 480)  # 전달 모드의 오른쪽 포탈 (INV-22)
const SHELF_RECT := Rect2(872, 80, 400, 480)  # 선반 모드의 오른쪽 (INV-06)
const SHELF_CELL := Vector2(48, 48)
const SHELF_SLOTS_SHOWN := 6  # 선반은 항상 6칸을 그린다. 못 쓰는 칸은 거미줄
const MAP_RECT := Rect2(232, 0, 1048, 720)  # 보자기 모드에서 끌어 놓으면 발 아래에 버리는 오른쪽 맵 자리 (INV-23)
const SLOT_SIZE := Vector2(52, 52)
const COLUMNS := 3

## ESC 로 창을 닫은 프레임: 같은 입력이 메뉴를 열지 않게 메뉴가 본다
static var closed_by_esc_frame := -1
var mode: InventoryMode.Mode = InventoryMode.Mode.BAG
var _title: Label
var _mode_label: Label
var _grid: GridContainer
var _zone_panel: PanelContainer
var _zone_label: Label
var _zone_drop: DropArea
var _zone_grid: GridContainer
var _zone_open := false
const ZONE_CELL := Vector2(48, 48)
var _map_drop: DropArea
var _shelf_panel: PanelContainer
var _shelf_title: Label
var _shelf_rows: VBoxContainer
var _bag_drop: DropArea
## 고른 아이템 (Ctrl + 클릭, INV-24) 과 그 출처 ("bag" 등)
var _selected: Array = []
var _selected_from := ""
## 방이 넣어 준다. accept_check(target, data) -> bool, drop_handler(target, data) -> {"moved": int, "reason": String}
var accept_check: Callable
var drop_handler: Callable
## 놓지 못한 이유 문구를 띄운다 (방의 show_message)
var message_handler: Callable
## 마지막으로 놓은 결과 (테스트 확인용)
var last_drop: Dictionary = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_map_drop = DropArea.new()
	_map_drop.setup(self, "map")
	_map_drop.position = MAP_RECT.position
	_map_drop.size = MAP_RECT.size
	_map_drop.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_map_drop)
	var panel := PanelContainer.new()
	panel.name = "BagPanel"
	panel.position = PANEL_RECT.position
	panel.size = PANEL_RECT.size
	panel.add_theme_stylebox_override("panel", _style(Color(0.16, 0.12, 0.10, 0.94)))
	add_child(panel)
	# 보자기 빈 곳: 다른 곳 (선반 · 포탈) 에서 끌어 온 아이템을 놓는 자리. 빈 곳 클릭은 고르기 해제
	_bag_drop = DropArea.new()
	_bag_drop.setup(self, "bag")
	_bag_drop.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.add_child(_bag_drop)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(box)
	_title = Label.new()
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.add_theme_font_size_override("font_size", 20)
	box.add_child(_title)
	_grid = GridContainer.new()
	_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	box.add_child(_grid)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(spacer)
	_mode_label = Label.new()
	_mode_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mode_label.modulate = Color(1, 1, 1, 0.7)
	box.add_child(_mode_label)
	_zone_panel = PanelContainer.new()
	_zone_panel.name = "ZonePanel"
	_zone_panel.position = ZONE_RECT.position
	_zone_panel.size = ZONE_RECT.size
	_zone_panel.add_theme_stylebox_override("panel", _style(Color(0.18, 0.10, 0.24, 0.94)))
	_zone_panel.visible = false
	add_child(_zone_panel)
	# 포탈 전체가 놓는 자리 (INV-22). 위에 제목, 아래에 넣어 둔 아이템 칸 (되찾기는 칸을 보자기로 끈다)
	_zone_drop = DropArea.new()
	_zone_drop.setup(self, "zone")
	_zone_panel.add_child(_zone_drop)
	var zbox := VBoxContainer.new()
	zbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	zbox.add_theme_constant_override("separation", 10)
	zbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	_zone_drop.add_child(zbox)
	_zone_label = Label.new()
	_zone_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_zone_label.add_theme_font_size_override("font_size", 20)
	zbox.add_child(_zone_label)
	var portal := Label.new()
	portal.name = "PortalHint"
	portal.text = "여기에 끌어 놓으면 전달된다"
	portal.modulate = Color(1, 1, 1, 0.6)
	portal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	zbox.add_child(portal)
	var scroll := ScrollContainer.new()
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	zbox.add_child(scroll)
	_zone_grid = GridContainer.new()
	_zone_grid.columns = 6
	_zone_grid.mouse_filter = Control.MOUSE_FILTER_PASS
	_zone_grid.add_theme_constant_override("h_separation", 6)
	_zone_grid.add_theme_constant_override("v_separation", 6)
	scroll.add_child(_zone_grid)
	_build_shelf_panel()
	visible = false


func _style(color: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(8)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 12
	s.content_margin_bottom = 12
	return s


func set_mode(m: InventoryMode.Mode, zone_open := false) -> void:
	mode = m
	_zone_panel.visible = m == InventoryMode.Mode.ZONE
	_map_drop.visible = m == InventoryMode.Mode.BAG  # 맵에 버리기는 보자기 모드에서만
	_shelf_panel.visible = m == InventoryMode.Mode.SHELF
	_set_zone_title(zone_open)
	match m:
		InventoryMode.Mode.BAG:
			_mode_label.text = "보자기 · E · ESC: 닫기"
		InventoryMode.Mode.SHELF:
			_mode_label.text = "선반 · E · ESC: 닫기"
		InventoryMode.Mode.ZONE:
			_mode_label.text = "전달구역 · E · ESC: 닫기"


## 보자기 칸: 손에 드는 개수만큼 칸을 그리고, 주운 순서대로 아이콘을 놓는다 (INV-04, 05)
func refresh(items: Array, capacity: int) -> void:
	if _grid == null:
		return
	_title.text = "보자기 (%d / %d)" % [items.size(), capacity]
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	var ids: Array = items.map(func(it: ItemInstance) -> int: return it.instance_id)
	if _selected_from == "bag":
		_selected = _selected.filter(func(id: int) -> bool: return id in ids)
	for i in maxi(capacity, items.size()):
		var slot := ItemSlot.new()
		_grid.add_child(slot)
		slot.setup(self, "bag", items[i] if i < items.size() else null, i, SLOT_SIZE)


## ---- 전달구역 포탈 (5단계, INV-22) ----

func _set_zone_title(open: bool) -> void:
	_zone_open = open
	_zone_label.text = "전달구역 포탈 (%s)" % ("열림" if open else "닫힘")
	_zone_drop.modulate = Color(1, 1, 1) if open else Color(1, 0.55, 0.55)


## 포탈에 넣어 둔 아이템을 칸으로 보여 준다 (넣은 순서)
func show_zone(items: Array, open: bool) -> void:
	_set_zone_title(open)
	for c in _zone_grid.get_children():
		_zone_grid.remove_child(c)
		c.queue_free()
	var ids: Array = []
	for i in items.size():
		var cell := ItemSlot.new()
		_zone_grid.add_child(cell)
		cell.setup(self, "zone", items[i], i, ZONE_CELL)
		ids.append(items[i].instance_id)
	if _selected_from == "zone":
		_selected = _selected.filter(func(id: int) -> bool: return id in ids)
	_update_slot_looks()


func zone_is_open() -> bool:
	return _zone_open


func zone_item_ids() -> Array:
	var out := []
	for c in _zone_grid.get_children():
		if c is ItemSlot and c.item_id >= 0:
			out.append(c.item_id)
	return out


func zone_cell(i: int) -> ItemSlot:
	return _zone_grid.get_child(i) if i < _zone_grid.get_child_count() else null


## ---- 선반 (4단계, INV-06 · 20 · 21) ----

func _build_shelf_panel() -> void:
	_shelf_panel = PanelContainer.new()
	_shelf_panel.name = "ShelfPanel"
	_shelf_panel.position = SHELF_RECT.position
	_shelf_panel.size = SHELF_RECT.size
	_shelf_panel.add_theme_stylebox_override("panel", _style(Color(0.20, 0.15, 0.10, 0.95)))
	_shelf_panel.visible = false
	add_child(_shelf_panel)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 10)
	_shelf_panel.add_child(box)
	_shelf_title = Label.new()
	_shelf_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shelf_title.add_theme_font_size_override("font_size", 20)
	box.add_child(_shelf_title)
	_shelf_rows = VBoxContainer.new()
	_shelf_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shelf_rows.add_theme_constant_override("separation", 8)
	box.add_child(_shelf_rows)


## 선반 6칸을 그린다. 칸 k 는 줄 하나 (아이템 6개 자리). 쓸 수 없는 칸 (k >= slot_count) 은 거미줄로 덮는다
func show_shelf(state: FacilityState, items: Dictionary, title: String) -> void:
	_shelf_title.text = title
	for c in _shelf_rows.get_children():
		_shelf_rows.remove_child(c)
		c.queue_free()
	var on_shelf: Array = []
	for k in SHELF_SLOTS_SHOWN:
		var row := Control.new()
		row.name = "ShelfRow%d" % k
		row.custom_minimum_size = Vector2(368, SHELF_CELL.y)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_shelf_rows.add_child(row)
		var label := Label.new()
		label.text = "칸 %d" % (k + 1)
		label.position = Vector2(0, 12)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(label)
		if k >= state.slot_count:
			var web := Cobweb.new()
			web.name = "Cobweb%d" % k
			web.position = Vector2(44, 0)
			web.size = Vector2(324, SHELF_CELL.y)
			row.add_child(web)
			continue
		# 줄 전체가 놓는 자리 (칸 사이 틈에 놓아도 그 칸으로)
		var drop := DropArea.new()
		drop.setup(self, "shelf:%d" % k)
		drop.position = Vector2(44, 0)
		drop.size = Vector2(324, SHELF_CELL.y)
		row.add_child(drop)
		var ids: Array = state.slot_items[k]
		for i in state.slot_limit:
			var item: ItemInstance = items.get(ids[i]) if i < ids.size() else null
			if item != null:
				on_shelf.append(item.instance_id)
			var cell := ItemSlot.new()
			drop.add_child(cell)
			cell.setup(self, "shelf:%d" % k, item, i, SHELF_CELL)
			cell.position = Vector2(i * (SHELF_CELL.x + 4), 0)
	if _selected_from == "shelf":
		_selected = _selected.filter(func(id: int) -> bool: return id in on_shelf)
	_update_slot_looks()


## 선반 칸 k 에 보이는 아이템 id (테스트 확인용)
func shelf_row_ids(k: int) -> Array:
	var out := []
	for slot: ItemSlot in _all_slots():
		if slot.target == "shelf:%d" % k and slot.item_id >= 0 and slot.is_inside_tree() and not slot.is_queued_for_deletion():
			out.append(slot.item_id)
	return out


func shelf_cell(k: int, i: int) -> ItemSlot:
	var row := _shelf_rows.get_node_or_null("ShelfRow%d" % k)
	if row == null or row.get_child_count() < 2 or not (row.get_child(1) is DropArea):
		return null
	var drop: DropArea = row.get_child(1)
	return drop.get_child(i) if i < drop.get_child_count() else null


func has_cobweb(k: int) -> bool:
	var row := _shelf_rows.get_node_or_null("ShelfRow%d" % k)
	return row != null and row.get_node_or_null("Cobweb%d" % k) != null


## ---- 고르기 (Ctrl + 클릭, INV-24) ----

func is_selected(id: int) -> bool:
	return id in _selected


func selected_ids() -> Array:
	return _selected.duplicate()


## 다른 곳 (보자기 · 선반) 의 아이템을 고르면 먼저 고른 것은 해제한다
func toggle_select(id: int) -> void:
	var from := _source_of(id)
	if from != _selected_from:
		_selected.clear()
		_selected_from = from
	if id in _selected:
		_selected.erase(id)
	else:
		_selected.append(id)
	_update_slot_looks()


func clear_selection() -> void:
	_selected.clear()
	_selected_from = ""
	_update_slot_looks()


func _source_of(id: int) -> String:
	for slot in _all_slots():
		if slot.item_id == id:
			return slot.target.get_slice(":", 0)
	return ""


func _all_slots() -> Array:
	return find_children("*", "ItemSlot", true, false).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())


func _update_slot_looks(blocked_targets: Array = []) -> void:
	for slot: ItemSlot in _all_slots():
		slot.update_look(slot.target in blocked_targets)


## ---- 끌어 놓기 (INV-20 ~ 25) ----

func can_drop(target: String, data: Variant) -> bool:
	if not (data is Dictionary) or data.get("kind", "") != "items" or (data["ids"] as Array).is_empty():
		return false
	if str(data["from"]).get_slice(":", 0) == target.get_slice(":", 0) and target == "bag":
		return false  # 보자기 안 순서 바꾸기는 없다 (INV-04)
	return accept_check.is_valid() and accept_check.call(target, data)


## 놓기: 방의 규칙으로 들어갈 수 있는 만큼만 옮기고, 못 옮긴 것이 있으면 이유를 띄운다 (INV-25)
func drop(target: String, data: Variant) -> void:
	if not can_drop(target, data):
		return
	last_drop = drop_handler.call(target, data) if drop_handler.is_valid() else {"moved": 0, "reason": ""}
	var reason: String = last_drop.get("reason", "")
	if reason != "" and message_handler.is_valid():
		message_handler.call(reason)
	clear_selection()


## 끄는 그림: 옮기는 아이템을 모두 아이콘으로 보여 준다 (서로 다른 아이템이 섞여도 알아보게, 한 줄 6개씩)
const PREVIEW_ICON := 40.0
const PREVIEW_PER_ROW := 6


func make_drag_preview(ids: Array) -> Control:
	var box := Control.new()
	box.name = "DragPreview"
	var step := PREVIEW_ICON + 4.0
	for i in ids.size():
		var tex: Texture2D = ItemManager.items[ids[i]].data.icon() if ItemManager.items.has(ids[i]) else null
		var back := ColorRect.new()
		back.color = Color(0.16, 0.12, 0.10, 0.75)
		back.size = Vector2(PREVIEW_ICON, PREVIEW_ICON)
		back.position = Vector2((i % PREVIEW_PER_ROW) * step, (i / PREVIEW_PER_ROW) * step) - Vector2(PREVIEW_ICON / 2, PREVIEW_ICON / 2)
		box.add_child(back)
		var icon := TextureRect.new()
		icon.texture = tex
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.size = Vector2(PREVIEW_ICON, PREVIEW_ICON) - Vector2(8, 8)
		icon.position = Vector2(4, 4)
		back.add_child(icon)
	box.modulate = Color(1, 1, 1, 0.9)
	return box


## 끄는 동안 놓을 수 없는 칸은 빨갛게 (INV-25). 출발한 곳의 칸은 칠하지 않는다
func begin_drag_highlight(data: Variant) -> void:
	if not (data is Dictionary):
		return
	var from := str(data.get("from", "")).get_slice(":", 0)
	var blocked: Array = []
	for slot: ItemSlot in _all_slots():
		if slot.target.get_slice(":", 0) != from and not can_drop(slot.target, data) and not (slot.target in blocked):
			blocked.append(slot.target)
	_update_slot_looks(blocked)
	if from != "zone" and _zone_panel.visible and not can_drop("zone", data):
		_zone_drop.modulate = Color(1, 0.45, 0.45)


func end_drag_highlight() -> void:
	_update_slot_looks()
	_set_zone_title(_zone_open)


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_BEGIN and visible:
		begin_drag_highlight(get_viewport().gui_get_drag_data())
	elif what == NOTIFICATION_DRAG_END:
		end_drag_highlight()


func bag_slot(index: int) -> ItemSlot:
	return _grid.get_child(index) if index < _grid.get_child_count() else null


## 보자기 칸에 보이는 아이템 id (주운 순서). 테스트와 이후 드래그 단계에서 쓴다
func shown_item_ids() -> Array:
	var out := []
	for c in _grid.get_children():
		if c.has_meta("item_id"):
			out.append(c.get_meta("item_id"))
	return out


func slot_count() -> int:
	return _grid.get_child_count()


func _exit_tree() -> void:
	KeyboardOnly.inventory_open = false  # 방이 사라지면 마우스 허용도 끈다
