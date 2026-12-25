# 보자기 창의 아이템 칸 (드래그 출발점이자 놓는 곳). INV-05, 23 ~ 25
# 칸을 끌면 끄는 데이터를 만들고, 칸에 놓으면 자기 target 이름으로 창에 넘긴다
class_name ItemSlot
extends Panel

const SIZE := Vector2(64, 64)
const COLOR_NORMAL := Color(0.28, 0.22, 0.17)
const COLOR_SELECTED := Color(0.62, 0.48, 0.18)
const COLOR_BLOCKED := Color(0.55, 0.16, 0.14)

## 이 칸이 속한 곳 ("bag", 나중에 "shelf:<칸>" · "zone")
var target := "bag"
## 칸에 있는 아이템 id (-1 이면 빈 칸)
var item_id := -1
var window: InventoryWindow
## 바탕 없이 아이콘만 (선반 단 · 포탈 위). 고르거나 막혔을 때만 바탕색이 보인다
var bare := false
var _style := StyleBoxFlat.new()
## 마우스가 올라가 있는 아이템 칸 (테두리 강조 대상. 클릭도 이 칸에 간다)
var _hovered := false
const COLOR_HOVER := Color(1.0, 0.86, 0.4)
## 누른 채 떼기를 기다리는 중인지, 누를 때의 아이템 id (클릭 토글 판정용)
var _press_pending := false
var _press_id := -1


## px: 칸 (클릭 영역) 크기. icon_px 를 주면 아이콘을 그 크기로 칸 가운데에 둔다
func setup(win: InventoryWindow, target_name: String, item: ItemInstance, index: int, px := SIZE, icon_px := Vector2.ZERO) -> void:
	window = win
	target = target_name
	name = "%sSlot%d" % [target_name.capitalize().replace(":", "").replace(" ", ""), index]
	custom_minimum_size = px
	_style.set_corner_radius_all(6)
	add_theme_stylebox_override("panel", _style)
	# 빈 칸도 놓는 곳이라 마우스를 받는다. 툴팁은 아이템 칸만 (INV-05)
	mouse_filter = Control.MOUSE_FILTER_STOP
	if not mouse_entered.is_connected(_on_hover_changed):
		mouse_entered.connect(_on_hover_changed.bind(true))
		mouse_exited.connect(_on_hover_changed.bind(false))
	if item != null:
		item_id = item.instance_id
		tooltip_text = item.data.display_name
		set_meta("item_id", item_id)
		var icon := TextureRect.new()
		icon.texture = item.data.icon()
		icon.texture_filter = ItemData.FILTER
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var pad := 0.0 if bare else px.x / 8.0  # 선반 칸 (bare) 은 캔버스 자체 여백만 둔다
		icon.position = Vector2(pad, pad)
		icon.size = px - Vector2(pad * 2, pad * 2)
		if icon_px != Vector2.ZERO:
			icon.position = ((px - icon_px) / 2.0).floor()
			icon.size = icon_px
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(icon)
	update_look()


func update_look(blocked := false) -> void:
	if blocked:
		_style.bg_color = COLOR_BLOCKED
	elif item_id >= 0 and window != null and window.is_selected(item_id):
		_style.bg_color = COLOR_SELECTED
	else:
		_style.bg_color = Color(0, 0, 0, 0) if bare else COLOR_NORMAL
	# 마우스 오버: 아이템 칸에만 테두리 (실제 클릭 대상과 같은 칸)
	var on := _hovered and item_id >= 0
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		_style.set_border_width(side, 2 if on else 0)
	_style.border_color = COLOR_HOVER


func _on_hover_changed(on: bool) -> void:
	_hovered = on
	update_look()


## 아이템 칸 클릭 (INV-24). Ctrl 없이 누르고 떼면 고르기 토글.
## 끌기가 시작되면 떼도 토글하지 않는다. 빈 칸을 눌러도 고른 것은 풀리지 않는다 (미스클릭 방지).
func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if event.pressed:
		_press_id = item_id
		_press_pending = item_id >= 0
	elif _press_pending:
		_press_pending = false
		if item_id >= 0 and item_id == _press_id:
			window.toggle_select(item_id)


## 끄는 데이터: 고른 칸을 끌면 고른 것 전부, 아니면 이 칸 하나
func make_drag_data() -> Dictionary:
	if item_id < 0:
		return {}
	var ids: Array = window.selected_ids() if window.is_selected(item_id) else [item_id]
	return {"kind": "items", "from": target, "ids": ids}


func _get_drag_data(_at: Vector2) -> Variant:
	_press_pending = false  # 끌기가 시작됐으니 이번 누름은 클릭이 아니다
	var data := make_drag_data()
	if data.is_empty():
		return null
	# 고르지 않은 칸을 끌면 그 칸 하나만 옮긴다 (고른 것은 풀어 둔다)
	if not window.is_selected(item_id):
		window.clear_selection()
	set_drag_preview(window.make_drag_preview(data["ids"]))
	return data


func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return window.can_drop(target, data)


func _drop_data(_at: Vector2, data: Variant) -> void:
	window.drop(target, data)
