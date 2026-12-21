extends Control
## 설정창 키보드 목록의 세로 스크롤바. 틀과 손잡이를 위 끝 · 가운데 · 아래 끝 조각으로 따로 그려서
## 손잡이 길이가 어떻게 바뀌어도 끝 모양이 눌리지 않는다. 가운데 조각만 세로로 이어 붙인다.
## 마우스 휠 스크롤은 ScrollContainer 가 그대로 처리하고, 이 바는 위치 표시와 손잡이 드래그만 담당한다.

const DIR := "res://assets/art/ui/settings/"
const MIN_GRAB := 24.0  # 손잡이 끝 두 조각 합 (12 + 12). 이보다 짧으면 끝이 겹친다

var _scroll: ScrollContainer
var _track_top: Texture2D
var _track_mid: Texture2D
var _track_bottom: Texture2D
var _grab_top: Texture2D
var _grab_mid: Texture2D
var _grab_bottom: Texture2D
var _dragging := false
var _drag_start_y := 0.0
var _drag_start_scroll := 0


func _init() -> void:
	custom_minimum_size = Vector2(24, 0)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_STOP
	_track_top = _load("scroll_track_top.png")
	_track_mid = _load("scroll_track_mid.png")
	_track_bottom = _load("scroll_track_bottom.png")
	_grab_top = _load("scroll_grab_top.png")
	_grab_mid = _load("scroll_grab_mid.png")
	_grab_bottom = _load("scroll_grab_bottom.png")


static func _load(file: String) -> Texture2D:
	var path := DIR + file
	if not ResourceLoader.exists(path, "Texture2D"):
		return null
	return load(path) as Texture2D


## 그림 여섯 장이 모두 있어야 그린다 (하나라도 없으면 바를 숨긴다)
func _has_art() -> bool:
	return _track_top != null and _track_mid != null and _track_bottom != null \
		and _grab_top != null and _grab_mid != null and _grab_bottom != null


func attach(scroll: ScrollContainer) -> void:
	_scroll = scroll
	var vb := scroll.get_v_scroll_bar()
	vb.value_changed.connect(func(_v: float) -> void: queue_redraw())
	vb.changed.connect(queue_redraw)
	resized.connect(queue_redraw)
	queue_redraw()


## 손잡이 계산: 길이 = 틀 안쪽 길이 x (보이는 높이 / 전체 높이), 끝 두 조각 합보다 짧아지지 않음
func _geometry() -> Dictionary:
	var empty := {"visible": false}
	if _scroll == null or not _has_art():
		return empty
	var vb := _scroll.get_v_scroll_bar()
	var total := vb.max_value
	var page := vb.page
	if total <= page or total <= 0.0:
		return empty
	var top_h := float(_track_top.get_height())
	var bot_h := float(_track_bottom.get_height())
	var inner := size.y - top_h - bot_h
	var grab_len := maxf(inner * page / total, MIN_GRAB)
	var ratio := float(vb.value) / (total - page)
	var grab_y := top_h + ratio * (inner - grab_len)
	return {"visible": true, "top_h": top_h, "bot_h": bot_h, "inner": inner,
		"grab_len": grab_len, "grab_y": grab_y, "total": total, "page": page}


func _draw() -> void:
	if not _has_art():
		return
	# 틀: 위 끝 · 가운데 (이어 붙임) · 아래 끝
	var top_h := float(_track_top.get_height())
	var bot_h := float(_track_bottom.get_height())
	draw_texture(_track_top, Vector2(0, 0))
	draw_texture_rect(_track_mid, Rect2(0, top_h, size.x, size.y - top_h - bot_h), false)
	draw_texture(_track_bottom, Vector2(0, size.y - bot_h))
	var g := _geometry()
	if not g["visible"]:
		return
	# 손잡이: 위 끝 · 가운데 (이어 붙임) · 아래 끝
	var gy: float = g["grab_y"]
	var gl: float = g["grab_len"]
	var gt := float(_grab_top.get_height())
	var gb := float(_grab_bottom.get_height())
	draw_texture(_grab_top, Vector2(0, gy))
	draw_texture_rect(_grab_mid, Rect2(0, gy + gt, size.x, gl - gt - gb), false)
	draw_texture(_grab_bottom, Vector2(0, gy + gl - gb))


func _gui_input(event: InputEvent) -> void:
	if _scroll == null:
		return
	var g := _geometry()
	if not g["visible"]:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var gy: float = g["grab_y"]
			var gl: float = g["grab_len"]
			if event.position.y >= gy and event.position.y <= gy + gl:
				_dragging = true
				_drag_start_y = event.position.y
				_drag_start_scroll = _scroll.get_v_scroll_bar().value
				accept_event()
		else:
			_dragging = false
	elif event is InputEventMouseMotion and _dragging:
		# 손잡이가 움직이는 거리 (inner - grab_len) 를 스크롤 거리 (total - page) 로 바꾼다
		var move_range: float = g["inner"] - g["grab_len"]
		var scroll_range: float = g["total"] - g["page"]
		if move_range > 0.0:
			var dy: float = event.position.y - _drag_start_y
			_scroll.get_v_scroll_bar().value = _drag_start_scroll + dy * scroll_range / move_range
		accept_event()
