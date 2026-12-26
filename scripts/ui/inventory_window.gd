# E 창 (보자기 창). 맵 위에 뜬다: 화면 가운데 기준 왼쪽에 보자기 (주운 아이템 아이콘), 오른쪽에는 모드에 따라 선반 · 전달구역 포탈 (INV-03 ~ 05)
# 칸 (ItemSlot) 과 넓은 자리 (DropArea) 는 판정을 이 창의 can_drop · drop 에 맡기고,
# 창은 방 (StorageRoom) 이 넣어 준 accept_check · drop_handler 로 실제 규칙을 부른다
# 선반은 맵의 6칸 선반 그림을 크게 그리고 칸마다 아이템을 맵처럼 차곡차곡 겹쳐 놓는다. 못 쓰는 칸은 잡동사니 오버레이 (INV-06)
# 포탈은 맵의 전달구역 그림을 쓴다. 넣은 아이템은 빙글빙글 돌며 빨려 들어가고, 전달할 것이 아니면 맵으로 튀어 나간다 (INV-22)
class_name InventoryWindow
extends Control

## 보자기 판 · 선반 (포탈) 판: 화면 가운데 (x 640) 를 기준으로 왼쪽 · 오른쪽에 같은 크기로 대칭으로 뜬다.
## 세로는 맵 가운데. 오른쪽 판은 긴급 요청 오버레이 (x 1048 부터) 에 닿지 않는다 (설계 해상도 1280 x 720)
const PANEL_SIZE := Vector2(454, 384)  # 보자기 (UI-STORAGE-SIZE-01 A안)
const PANEL_TALL := 454.0  # 보자기가 4줄이 될 때 (일시 추가 용량) 의 높이. 선반창 높이와 같다
const PANEL_GAP := 16.0
const PANEL_BG := Color(0.18, 0.12, 0.10)  # 보자기 · 선반 · 긴급 요청 패널 공통 배경 (불투명: 뒤 화면에 따라 색이 달라지지 않는다)
const PANEL_RECT := Rect2(40, 58, 454, 384)  # R01 B-1안: 보자기는 창고 좌측 고정 (월드 배율과 무관한 화면 좌표)
const SHELF_RECT := Rect2(PANEL_RECT.position.x + PANEL_SIZE.x + PANEL_GAP, 58, 522, 454)  # 보자기 바로 오른쪽, 같은 위쪽 정렬 (D02). 긴급 요청 (x 1048) · 용사 패널 (y 536) 앞에서 끝난다
const ZONE_RECT := Rect2(PANEL_RECT.position.x + PANEL_SIZE.x + PANEL_GAP, 58, 384, 384)  # 선반과 같은 왼쪽 위
## 맵 영역 (StorageRoom.ROOM 과 같다). 선반 · 전달 모드에서는 이 영역을 흐리게 한다 (보자기 모드는 맵을 봐야 하므로 흐리지 않음)
## 블러 영역 (P02): 창고 맵 전체 = 화면 위 끝 · 좌우 가장자리 포함, 맵 아래 끝 536 까지. 용사 영역 (536 아래) 은 제외
const BLUR_AREA := Rect2(0, 0, 1280, 536)
const BLUR_SHADER := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float lod = 2.5;
uniform float spread = 3.0;
uniform vec4 tint : source_color = vec4(0.05, 0.04, 0.08, 0.35);
void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * spread * 4.0;
	vec4 c = vec4(0.0);
	for (int x = -2; x <= 2; x++) {
		for (int y = -2; y <= 2; y++) {
			c += textureLod(screen_tex, SCREEN_UV + vec2(float(x), float(y)) * px, lod);
		}
	}
	c /= 25.0;
	COLOR = vec4(mix(c.rgb, tint.rgb, tint.a), 1.0);
}
"""
## 보자기 모드에서 끌어 놓으면 발 아래에 버리는 자리: 맵 전체 (보자기 판 위는 보자기가 먼저 받는다, INV-23)
const MAP_RECT := Rect2(0, 0, 1280, 720)
const SLOT_SIZE := Vector2(78, 78)
const COLUMNS := 5
## 선반 그림: 맵의 6칸 선반 (3단 책장 두 개) 을 3.5배로 (StorageFacility 와 같은 시트 · 단 위치)
const SHELF_ICON := Vector2(56, 56)  # 선반 아이콘 (D02). 그림의 불투명 부분은 캔버스의 87.5% (49) 이하
const SHELF_ART := Vector2(500, 448)  # 선반 원본 (912 x 817) 전체를 비율 그대로 펼친 크기
const SHELF_ART_POS := Vector2(11, 3)  # 선반창 안 그림 위치
## 선반 클릭 칸 (D02 목표 77 x 70). 원본 전체를 비율 그대로 보이면 칸 가로 간격 227 · 세로 간격 124.5 라서 겹치지 않는 최대가 75 x 62
const SHELF_CELL := Vector2(75, 62)
const SHELF_CELL_SPLIT := 50.0  # 받침 윗면에서 위 · 아래 줄 경계까지. 아래 줄 칸은 받침 앞면 12 까지 덮는다
const SHELF_TITLE_Y := 420.0  # 제목은 선반 아래 받침 가운데 (상단 안내 문구와 겹치지 않는다)
## 원본 그림의 보관 영역 (원본 좌표). 가로는 왼쪽 · 오른쪽 열의 안쪽, 세로는 [천장, 아이템이 놓이는 받침 윗면]
const COMPARTMENT_X := [Vector2(64, 434), Vector2(478, 848)]
const COMPARTMENT_Y := [Vector2(78, 272), Vector2(308, 505), Vector2(543, 732)]
const SHELF_SLOTS_SHOWN := 6
## 포탈 그림 크기, 포탈 위 아이템 칸 크기
const PORTAL_SIZE := Vector2(300, 300)
const ZONE_CELL := Vector2(40, 40)
const ZONE_OPEN_TEX := "res://assets/art/environment/floor/delivery_zone/open.png"
const ZONE_CLOSED_TEX := "res://assets/art/environment/floor/delivery_zone/closed.png"
## 빨려 들어가기 · 튀어 나가기 연출 시간 (초)
const SUCK_SECONDS := 0.7
const SPIT_SECONDS := 0.6

var mode: InventoryMode.Mode = InventoryMode.Mode.BAG
## 보자기 아래 닫기 버튼을 눌렀을 때 (창을 닫는 일은 방이 맡는다)
signal close_requested
## 판 · 칸 · 닫기 버튼 위에서 우클릭했을 때 (판이 먼저 받아 방의 _unhandled_input 까지 가지 않는다, UI-09)
signal right_clicked
var _bag_panel: PanelContainer
var _close_frame: Control
var _title: Label
var _mode_label: Label
var _grid: GridContainer
var _zone_panel: PanelContainer
var _zone_label: Label
var _zone_drop: DropArea
var _zone_grid: GridContainer
var _portal: TextureRect
var _zone_open := false
var _map_drop: DropArea
var _shelf_panel: PanelContainer
var _shelf_title: Label
var _shelf_rows: Control
var _bag_drop: DropArea
## 선반 · 전달 모드에서 맵 영역을 흐리게 하는 막 (판 아래)
var _blur: ColorRect
## 고른 아이템 (클릭으로 토글, INV-24) 과 그 출처 ("bag" 등)
var _selected: Array = []
var _selected_from := ""
## 방이 넣어 준다. accept_check(target, data) -> bool,
## drop_handler(target, data) -> {"moved": int, "reason": String, "sucked": [id], "spat": [{"id", "to"}]}
var accept_check: Callable
var drop_handler: Callable
## 놓지 못한 이유 문구를 띄운다 (방의 show_message)
var message_handler: Callable
## blocked_handler(target, data): 놓을 수 없는 자리에 놓으려 했을 때 (UI-FEEDBACK-02-R01)
var blocked_handler: Callable
var _drag_data: Variant
## 맵으로 튀어 나간 아이템이 땅에 닿을 때 (방이 바닥 아이템을 다시 보이게 한다). 인자: id
var land_handler: Callable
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
	_blur = ColorRect.new()
	_blur.name = "MapBlur"
	_blur.position = BLUR_AREA.position
	_blur.size = BLUR_AREA.size
	_blur.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = BLUR_SHADER
	mat.shader = sh
	_blur.material = mat
	_blur.visible = false
	add_child(_blur)
	_build_bag_panel()
	_build_zone_panel()
	_build_shelf_panel()
	visible = false


func _style(color: Color, margin := 16) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(8)
	s.content_margin_left = margin
	s.content_margin_right = margin
	s.content_margin_top = 12
	s.content_margin_bottom = 12
	return s


## P07-R01 · P08-R01: 자동 보관 (C07 · O07) · 자동 전달 (D02) 결과 안내 (오른쪽 열 아래, 입력을 받지 않는다. 보자기 · 선반 · 전달 창 · 증강 HUD · 긴급 요청 패널을 가리지 않는다). 새 안내는 이전 것을 대체한다
const NOTICE_SECONDS := 2.5
## 안내문의 왼쪽 · 아래 끝 (UI-AUGMENT-HUD-01-R01 I-01). 왼쪽 열은 보자기 창과 증강 HUD (y 464) 사이가 22px 뿐이라 오른쪽 열로 옮겼다.
## x 는 긴급 요청 패널 (DungeonUi.QUEST_OVERLAY_X) 과 같고, 아래 끝은 액티브 스킬 칸 (y 464) 위다
const NOTICE_LEFT := 1048.0
const NOTICE_BOTTOM := 456.0
var _notice: PanelContainer
var _notice_label: Label
var _notice_tween: Tween


func show_notice(text: String) -> void:
	if _notice == null:
		_notice = PanelContainer.new()
		_notice.name = "TransferNotice"
		_notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_notice.add_theme_stylebox_override("panel", _style(Color(0.20, 0.15, 0.10, 0.92)))
		_notice_label = _label("", 20)
		_notice_label.add_theme_color_override("font_color", Color(1.0, 0.87, 0.53))
		_notice.add_child(_notice_label)
		add_child(_notice)
	_notice_label.text = text
	_notice.reset_size()
	_notice.position = Vector2(NOTICE_LEFT, NOTICE_BOTTOM - _notice.size.y)
	_notice.visible = true
	if _notice_tween != null:
		_notice_tween.kill()
	_notice_tween = _notice.create_tween()
	_notice_tween.tween_interval(NOTICE_SECONDS)
	_notice_tween.tween_callback(hide_notice)


func hide_notice() -> void:
	if _notice != null:
		_notice.visible = false


func notice_text() -> String:
	return _notice_label.text if _notice != null and _notice.visible else ""


func _label(text: String, font_size := 0) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if font_size > 0:
		l.add_theme_font_size_override("font_size", font_size)
	return l


## 마우스를 받는 판 · 칸 · 버튼의 우클릭만 방에 알린다. 좌클릭 · 끌기는 건드리지 않는다
func _watch_right_click(control: Control) -> void:
	control.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
			control.accept_event()
			right_clicked.emit())


func _build_bag_panel() -> void:
	_bag_panel = PanelContainer.new()
	_bag_panel.name = "BagPanel"
	_bag_panel.position = PANEL_RECT.position
	_bag_panel.custom_minimum_size = PANEL_RECT.size
	_bag_panel.add_theme_stylebox_override("panel", _style(PANEL_BG))
	add_child(_bag_panel)
	_watch_right_click(_bag_panel)
	# 보자기 빈 곳: 다른 곳 (선반 · 포탈) 에서 끌어 온 아이템을 놓는 자리. 빈 곳 클릭은 고르기 해제
	_bag_drop = DropArea.new()
	_bag_drop.setup(self, "bag")
	_bag_panel.add_child(_bag_drop)
	_watch_right_click(_bag_drop)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bag_panel.add_child(box)
	_title = _label("", 20)
	box.add_child(_title)
	_grid = GridContainer.new()
	_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	box.add_child(_grid)
	_mode_label = _label("")
	_mode_label.modulate = Color(1, 1, 1, 0.7)
	box.add_child(_mode_label)
	# 보자기 아래 닫기 버튼 (마우스). 키 표기는 하지 않는다 (E 는 튜토리얼에서 배운다). 포커스를 주지 않아 Enter 와 겹치지 않는다
	var close_btn := Button.new()
	close_btn.name = "CloseButton"
	close_btn.text = "닫기"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.custom_minimum_size = Vector2(120, 36)
	close_btn.pressed.connect(func() -> void: close_requested.emit())
	# 보자기 패널 아래쪽 가운데에 고정 (목록 높이와 상관없이 같은 자리)
	# 패널 (PanelContainer) 은 자식 위치를 정해 버리므로, 같은 자리의 고정 틀 (Control) 을 따로 두고 그 맨 아래 가운데에 붙인다
	var frame := Control.new()
	frame.name = "BagCloseFrame"
	_close_frame = frame
	frame.position = PANEL_RECT.position
	frame.size = PANEL_RECT.size
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)
	close_btn.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	close_btn.offset_left = -60
	close_btn.offset_right = 60
	close_btn.offset_top = -36
	close_btn.offset_bottom = 0
	frame.add_child(close_btn)
	_watch_right_click(close_btn)


func _build_zone_panel() -> void:
	_zone_panel = PanelContainer.new()
	_zone_panel.name = "ZonePanel"
	_zone_panel.position = ZONE_RECT.position
	_zone_panel.size = ZONE_RECT.size
	_zone_panel.add_theme_stylebox_override("panel", _style(Color(0.12, 0.08, 0.18, 0.92)))
	_zone_panel.visible = false
	add_child(_zone_panel)
	_watch_right_click(_zone_panel)
	# 포탈 전체가 놓는 자리 (INV-22). 위에 제목, 그 아래 맵의 전달구역 그림. 넣어 둔 아이템은 포탈 위에 작게 (되찾기는 끌어서 보자기로)
	_zone_drop = DropArea.new()
	_zone_drop.setup(self, "zone")
	_zone_panel.add_child(_zone_drop)
	_watch_right_click(_zone_drop)
	_zone_label = _label("", 20)
	_zone_drop.add_child(_zone_label)
	_portal = TextureRect.new()
	_portal.name = "Portal"
	_portal.texture = load(ZONE_OPEN_TEX)
	_portal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portal.position = Vector2((ZONE_RECT.size.x - 32 - PORTAL_SIZE.x) / 2.0, 44)
	_portal.size = PORTAL_SIZE
	_portal.pivot_offset = PORTAL_SIZE / 2.0
	_portal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_zone_drop.add_child(_portal)
	_zone_grid = GridContainer.new()
	_zone_grid.name = "ZoneItems"
	_zone_grid.columns = 5
	_zone_grid.mouse_filter = Control.MOUSE_FILTER_PASS
	_zone_grid.add_theme_constant_override("h_separation", 4)
	_zone_grid.add_theme_constant_override("v_separation", 4)
	_zone_grid.position = _portal.position + Vector2(PORTAL_SIZE.x / 2.0 - (ZONE_CELL.x * 5 + 16) / 2.0, PORTAL_SIZE.y * 0.62)
	_zone_drop.add_child(_zone_grid)


func set_mode(m: InventoryMode.Mode, zone_open := false) -> void:
	hide_notice()
	mode = m
	_zone_panel.visible = m == InventoryMode.Mode.ZONE
	_map_drop.visible = m == InventoryMode.Mode.BAG  # 맵에 버리기는 보자기 모드에서만
	_blur.visible = true  # 보자기 · 선반 · 전달 모두 창고 맵 전체를 흐리게 (P02)
	_shelf_panel.visible = m == InventoryMode.Mode.SHELF
	_set_zone_title(zone_open)
	match m:
		InventoryMode.Mode.BAG:
			_mode_label.text = ""  # 키 안내는 두지 않는다 (E · ESC 는 튜토리얼에서 배운다)
		InventoryMode.Mode.SHELF:
			_mode_label.text = ""
		InventoryMode.Mode.ZONE:
			_mode_label.text = ""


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
		_watch_right_click(slot)
		slot.bare = true  # 보자기 칸은 상시 테두리 없음 (고르거나 막혔을 때만 색이 보인다)
		slot.setup(self, "bag", items[i] if i < items.size() else null, i, SLOT_SIZE)
	# 3줄 (15칸) 까지는 기본 높이, 일시 추가 용량으로 4줄이 되면 선반창 높이까지 늘리고 닫기 버튼도 따라 내린다
	var rows := ceili(maxi(capacity, items.size()) / float(COLUMNS))
	var height := PANEL_TALL if rows > 3 else PANEL_RECT.size.y
	_bag_panel.custom_minimum_size.y = height
	_bag_panel.reset_size()
	_close_frame.size.y = height


## 보자기 판이 화면에서 차지하는 영역 (닫혀 있으면 빈 Rect2). 증강 HUD 겹침 판정용
func bag_rect() -> Rect2:
	if _bag_panel == null or not _bag_panel.is_visible_in_tree():
		return Rect2()
	return _bag_panel.get_global_rect()


## ---- 전달구역 포탈 (INV-22) ----

func _set_zone_title(open: bool) -> void:
	_zone_open = open
	_zone_label.text = "전달구역 (%s)" % ("열림" if open else "닫힘")
	_portal.texture = load(ZONE_OPEN_TEX if open else ZONE_CLOSED_TEX)
	_zone_drop.modulate = Color(1, 1, 1) if open else Color(1, 0.55, 0.55)


## 포탈에 넣어 둔 아이템 (요청을 다 채우기 전까지 기다리는 것) 을 포탈 위에 작게 보여 준다 (넣은 순서)
func show_zone(items: Array, open: bool) -> void:
	_set_zone_title(open)
	for c in _zone_grid.get_children():
		_zone_grid.remove_child(c)
		c.queue_free()
	var ids: Array = []
	for i in items.size():
		var cell := ItemSlot.new()
		cell.bare = true
		_zone_grid.add_child(cell)
		_watch_right_click(cell)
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
		if c is ItemSlot and c.item_id >= 0 and not c.is_queued_for_deletion():
			out.append(c.item_id)
	return out


func zone_cell(i: int) -> ItemSlot:
	return _zone_grid.get_child(i) if i < _zone_grid.get_child_count() else null


## 포탈 가운데 (화면 좌표)
func portal_center() -> Vector2:
	return _portal.get_global_rect().get_center()


## ---- 선반 (INV-06 · 20 · 21) ----

func _build_shelf_panel() -> void:
	_shelf_panel = PanelContainer.new()
	_shelf_panel.name = "ShelfPanel"
	_shelf_panel.position = SHELF_RECT.position
	_shelf_panel.size = SHELF_RECT.size
	# 안쪽 여백 없이 원본 전체가 들어가게 한다
	var shelf_style := _style(PANEL_BG, 0)
	shelf_style.content_margin_top = 0
	shelf_style.content_margin_bottom = 0
	_shelf_panel.add_theme_stylebox_override("panel", shelf_style)
	_shelf_panel.visible = false
	add_child(_shelf_panel)
	_watch_right_click(_shelf_panel)
	var box := Control.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shelf_panel.add_child(box)
	# 맵의 6칸 선반 그림 (3단 책장 두 개). 원본 전체를 자르지 않고 비율 그대로 보여 준다
	var art := Control.new()
	art.name = "ShelfArt"
	art.position = SHELF_ART_POS
	art.size = SHELF_ART
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(art)
	var piece := TextureRect.new()
	piece.name = "ShelfBody"
	piece.texture = StorageFacility.BODY_TEX
	piece.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	piece.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	piece.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	piece.size = SHELF_ART
	piece.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.add_child(piece)
	_shelf_rows = Control.new()
	_shelf_rows.name = "ShelfRows"
	_shelf_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.add_child(_shelf_rows)
	_shelf_title = _label("", 20)
	_shelf_title.position = SHELF_ART_POS + Vector2(0, SHELF_TITLE_Y)
	_shelf_title.size = Vector2(SHELF_ART.x, 28)
	_shelf_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shelf_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_shelf_title)


## 선반 원본 좌표 1 이 화면에서 차지하는 크기 (가로 · 세로 같음)
static func art_scale() -> float:
	return SHELF_ART.x / StorageFacility.BODY_MASTER_SIZE.x


## 칸 k 의 보관 영역 (ShelfArt 안 좌표): 원본 그림의 그 칸 안쪽, 받침 윗면까지
static func tier_rect(k: int) -> Rect2:
	var x: Vector2 = COMPARTMENT_X[k / 3]
	var y: Vector2 = COMPARTMENT_Y[k % 3]
	return Rect2(Vector2(x.x, y.x) * art_scale(), Vector2(x.y - x.x, y.y - y.x) * art_scale())


## 아이콘 캔버스 높이 중 그림이 끝나는 위치 (0~1). 받침 윗면에 그림 밑이 닿게 한다
static var _icon_foot := {}


static func icon_foot(texture: Texture2D) -> float:
	if not _icon_foot.has(texture):
		var used := texture.get_image().get_used_rect()
		_icon_foot[texture] = used.end.y / float(texture.get_height())
	return _icon_foot[texture]


## 놓는 자리: 칸 사각형과 같다 (칸 사이 틈은 두지 않는다)
static func tier_drop_rect(k: int) -> Rect2:
	return tier_rect(k)


## 선반 6칸을 그린다. 칸마다 아이템을 3 x 2 로 겹치지 않게 놓는다. 쓸 수 없는 칸 (k >= slot_count) 은 잡동사니 오버레이로 덮는다
func show_shelf(state: FacilityState, items: Dictionary, title: String) -> void:
	_shelf_title.text = title
	for c in _shelf_rows.get_children():
		_shelf_rows.remove_child(c)
		c.queue_free()
	var on_shelf: Array = []
	for k in SHELF_SLOTS_SHOWN:
		var area := tier_drop_rect(k)
		if k >= state.slot_count:
			var row := Control.new()
			row.name = "ShelfRow%d" % k
			row.position = area.position
			row.size = area.size
			row.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_shelf_rows.add_child(row)
			var pic := TextureRect.new()
			pic.name = "Clutter%d" % k
			var pick: int = state.clutter_of(k)
			pic.texture = StorageFacility.CLUTTER_TEX[pick]
			pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_SCALE
			# 원본 좌표 그대로 (R02 layout.json), 비율 유지
			pic.size = StorageFacility.CLUTTER_TEX[pick].get_size() * art_scale()
			pic.position = StorageFacility.CLUTTER_LAYOUT[k] * art_scale() - area.position
			pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(pic)
			continue
		var drop := DropArea.new()
		drop.setup(self, "shelf:%d" % k)
		drop.name = "ShelfRow%d" % k
		drop.position = area.position
		drop.size = area.size
		_shelf_rows.add_child(drop)
		_watch_right_click(drop)
		var tint := ColorRect.new()
		tint.name = "Tint"
		tint.color = Color(0.85, 0.15, 0.12, 0.45)
		tint.size = area.size
		tint.visible = false
		tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		drop.add_child(tint)
		# 칸마다 3 x 2. 먼저 3개는 받침 위에, 나머지 3개는 그 위에 쌓는다. 클릭 칸은 보관 영역 가운데에 맞춘다
		var left := area.size.x / 2.0 - SHELF_CELL.x * 1.5
		var i := 0
		for id: int in state.slot_items[k]:
			var item: ItemInstance = items.get(id)
			if item == null or i >= SlotRules.SLOT_ITEM_LIMIT:
				continue
			on_shelf.append(item.instance_id)
			var cell := ItemSlot.new()
			cell.bare = true
			drop.add_child(cell)
			_watch_right_click(cell)
			cell.setup(self, "shelf:%d" % k, item, i, SHELF_CELL, SHELF_ICON)
			var upper := i >= 3
			var bottom := area.size.y - SHELF_CELL_SPLIT + (0.0 if upper else SHELF_CELL.y)  # 칸 아래 끝
			cell.position = Vector2(left + (i % 3) * SHELF_CELL.x, bottom - SHELF_CELL.y)
			var icon: TextureRect = cell.get_child(0)
			# 그림 밑: 위 줄은 줄 경계, 아래 줄은 받침 윗면
			var rest := SHELF_CELL.y if upper else SHELF_CELL_SPLIT
			icon.position.y = rest - SHELF_ICON.y * icon_foot(item.data.icon())
			i += 1
	if _selected_from == "shelf":
		_selected = _selected.filter(func(id: int) -> bool: return id in on_shelf)
	_update_slot_looks()


## 선반 칸 k 에 보이는 아이템 id (테스트 확인용)
func shelf_row_ids(k: int) -> Array:
	var out := []
	for slot: ItemSlot in _all_slots():
		if slot.target == "shelf:%d" % k and slot.item_id >= 0 and slot.is_inside_tree():
			out.append(slot.item_id)
	return out


## 선반 칸 k 의 i 번째 아이템 칸 (없으면 null)
func shelf_cell(k: int, i: int) -> ItemSlot:
	var row := _shelf_row(k)
	if row == null or not (row is DropArea):
		return null
	var cells: Array = row.get_children().filter(func(n: Node) -> bool: return n is ItemSlot)
	return cells[i] if i < cells.size() else null


func has_clutter(k: int) -> bool:
	var row := _shelf_row(k)
	return row != null and row.get_node_or_null("Clutter%d" % k) != null


func _shelf_row(k: int) -> Control:
	for row in _shelf_rows.get_children():
		if row.name == "ShelfRow%d" % k and not row.is_queued_for_deletion():
			return row
	return null


## ---- 고르기 (클릭으로 토글, INV-24) ----

## 맵 영역이 흐려져 있는지 (선반 · 전달 모드)
func map_blurred() -> bool:
	return visible and _blur.visible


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


func _shelf_drops() -> Array:
	return _shelf_rows.get_children().filter(func(n: Node) -> bool: return n is DropArea and not n.is_queued_for_deletion())


func _update_slot_looks(blocked_targets: Array = []) -> void:
	for slot: ItemSlot in _all_slots():
		slot.update_look(slot.target in blocked_targets)
	for drop: DropArea in _shelf_drops():
		drop.get_node("Tint").visible = drop.target in blocked_targets


## ---- 끌어 놓기 (INV-20 ~ 25) ----

func can_drop(target: String, data: Variant) -> bool:
	if not (data is Dictionary) or data.get("kind", "") != "items" or (data["ids"] as Array).is_empty():
		return false
	if str(data["from"]).get_slice(":", 0) == target.get_slice(":", 0) and target == "bag":
		return false  # 보자기 안 순서 바꾸기는 없다 (INV-04)
	return accept_check.is_valid() and accept_check.call(target, data)


## 놓기: 방의 규칙으로 들어갈 수 있는 만큼만 옮기고, 못 옮긴 것이 있으면 이유를 띄운다 (INV-25)
## 포탈에 넣은 것은 빨려 들어가고, 전달할 것이 아니면 맵으로 튀어 나간다
func drop(target: String, data: Variant) -> void:
	if not can_drop(target, data):
		return
	var starts := {}
	for id in data["ids"]:
		var s := _slot_of(id)
		if s != null:
			starts[id] = s.get_global_rect().get_center()
	last_drop = drop_handler.call(target, data) if drop_handler.is_valid() else {"moved": 0, "reason": ""}
	var reason: String = last_drop.get("reason", "")
	if reason != "" and message_handler.is_valid():
		message_handler.call(reason)
	clear_selection()
	for id in last_drop.get("sucked", []):
		_play_suck(id, starts.get(id, portal_center()))
	for e: Dictionary in last_drop.get("spat", []):
		_play_spit(int(e["id"]), e["to"])


func _slot_of(id: int) -> ItemSlot:
	for s: ItemSlot in _all_slots():
		if s.item_id == id:
			return s
	return null


## 지금 화면에 보이는 아이템 칸 (area: "bag" · "shelf" · "zone"). 튜토리얼 대상 강조용. 없으면 null
func visible_cell_of(id: int, area: String) -> ItemSlot:
	for s: ItemSlot in _all_slots():
		if s.item_id == id and s.target.get_slice(":", 0) == area and s.is_visible_in_tree():
			return s
	return null


func _fx_icon(id: int, size_px: float) -> TextureRect:
	var icon := TextureRect.new()
	icon.name = "Fx%d" % id
	icon.texture = ItemManager.items[id].data.icon() if ItemManager.items.has(id) else null
	icon.texture_filter = ItemData.FILTER
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.size = Vector2(size_px, size_px)
	icon.pivot_offset = icon.size / 2.0
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.z_index = 20
	add_child(icon)
	return icon


## 빨려 들어가기: 놓은 자리에서 포탈 가운데로 빙글빙글 돌며 작아지고 사라진다
func _play_suck(id: int, from: Vector2) -> void:
	var icon := _fx_icon(id, 44.0)
	var to := portal_center()
	icon.position = from - icon.size / 2.0
	var tw := icon.create_tween().set_parallel()
	var spiral := func(t: float) -> void:
		# 포탈 가운데를 도는 나선: 반지름이 줄며 두 바퀴
		var r := from.distance_to(to) * (1.0 - t)
		var a := (from - to).angle() + t * TAU * 2.0
		icon.position = to + Vector2(cos(a), sin(a)) * r - icon.size / 2.0
	tw.tween_method(spiral, 0.0, 1.0, SUCK_SECONDS).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(icon, "rotation", TAU * 3.0, SUCK_SECONDS)
	tw.tween_property(icon, "scale", Vector2(0.1, 0.1), SUCK_SECONDS).set_ease(Tween.EASE_IN)
	tw.tween_property(icon, "modulate:a", 0.0, SUCK_SECONDS * 0.4).set_delay(SUCK_SECONDS * 0.6)
	tw.chain().tween_callback(icon.queue_free)
	# 포탈이 한 번 꿀꺽 (살짝 커졌다 돌아온다)
	var gulp := _portal.create_tween()
	gulp.tween_property(_portal, "scale", Vector2(1.08, 1.08), 0.12).set_delay(SUCK_SECONDS * 0.8)
	gulp.tween_property(_portal, "scale", Vector2.ONE, 0.15)


## 퉤 뱉기: 포탈에서 튀어나와 돌면서 포물선을 그리고 맵의 떨어질 자리로 날아간다. 닿으면 바닥 아이템이 보인다
func _play_spit(id: int, to: Vector2) -> void:
	var icon := _fx_icon(id, 36.0)
	var from := portal_center()
	var peak := (from + to) / 2.0 + Vector2(0, -160)
	icon.position = from - icon.size / 2.0
	icon.scale = Vector2(0.2, 0.2)
	var tw := icon.create_tween().set_parallel()
	var arc := func(t: float) -> void:
		icon.position = from.lerp(peak, t).lerp(peak.lerp(to, t), t) - icon.size / 2.0
	tw.tween_method(arc, 0.0, 1.0, SPIT_SECONDS)
	tw.tween_property(icon, "scale", Vector2(0.6, 0.6), SPIT_SECONDS * 0.3)
	tw.tween_property(icon, "rotation", -TAU * 2.0, SPIT_SECONDS)
	tw.chain().tween_callback(func() -> void:
		icon.queue_free()
		if land_handler.is_valid():
			land_handler.call(id))
	# 포탈이 움찔 (뱉는 느낌)
	var spit := _portal.create_tween()
	spit.tween_property(_portal, "scale", Vector2(0.9, 0.9), 0.08)
	spit.tween_property(_portal, "scale", Vector2(1.06, 1.06), 0.08)
	spit.tween_property(_portal, "scale", Vector2.ONE, 0.1)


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
		icon.texture_filter = ItemData.FILTER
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
	var targets: Array = _all_slots().map(func(s: ItemSlot) -> String: return s.target)
	targets.append_array(_shelf_drops().map(func(d: DropArea) -> String: return d.target))
	for t: String in targets:
		if t.get_slice(":", 0) != from and not can_drop(t, data) and not (t in blocked):
			blocked.append(t)
	_update_slot_looks(blocked)
	if from != "zone" and _zone_panel.visible and not can_drop("zone", data):
		_zone_drop.modulate = Color(1, 0.45, 0.45)


func end_drag_highlight() -> void:
	_update_slot_looks()
	_set_zone_title(_zone_open)


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_BEGIN and visible:
		_drag_data = get_viewport().gui_get_drag_data()
		begin_drag_highlight(_drag_data)
	elif what == NOTIFICATION_DRAG_END:
		# 마우스를 놓았는데 받는 곳이 없었다 (전환 때의 끌기 취소는 버튼이 눌린 채라 제외)
		if visible and _drag_data != null and not get_viewport().gui_is_drag_successful() and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			report_blocked(target_at(get_global_mouse_position()), _drag_data)
		_drag_data = null
		end_drag_highlight()


## 화면 위치에 있는 놓기 대상 (가장 위에 그려진 칸 · 자리). 창 밖 맵 자리는 뺀다
func target_at(at: Vector2) -> String:
	var found := ""
	for n: Node in find_children("*", "Control", true, false):
		if (n is ItemSlot or n is DropArea) and n != _map_drop and n.is_visible_in_tree() and not n.is_queued_for_deletion() and (n as Control).get_global_rect().has_point(at):
			found = n.target
	return found


func report_blocked(target: String, data: Variant) -> void:
	if target != "" and data is Dictionary and data.get("kind", "") == "items" and blocked_handler.is_valid() and not can_drop(target, data):
		blocked_handler.call(target, data)


func bag_slot(index: int) -> ItemSlot:
	return _grid.get_child(index) if index < _grid.get_child_count() else null


## 보자기 칸에 보이는 아이템 id (주운 순서)
func shown_item_ids() -> Array:
	var out := []
	for c in _grid.get_children():
		if c.has_meta("item_id") and not c.is_queued_for_deletion():
			out.append(c.get_meta("item_id"))
	return out


func slot_count() -> int:
	return _grid.get_child_count()
