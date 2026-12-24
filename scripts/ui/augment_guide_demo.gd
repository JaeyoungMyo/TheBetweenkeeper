# 증강 상세 가이드용 독립 시연 (AUGMENT-GUIDE-01-STEP02-P02). 실제 창고 · 저장 데이터와 무관한 연출이다.
# C06 직송 계약: 보자기가 가득 찬 상태 → 줍기 범위의 바닥 물건 → 같은 종류가 있는 칸의 빈자리 → 줍기 입력 → 바로 보관 → 보자기 수량 그대로 → 초기화 후 반복.
# 그림은 실제 게임 리소스만 쓴다 (관리인 걷기 그림, 선반 본체, 바닥 나무 결, 회복약 아이콘).
class_name AugmentGuideDemo
extends Control

const SIZE := Vector2(448, 252)
const CYCLE := 5.0
const KEEPER_TEX := preload("res://assets/art/characters/keeper/player/walk/player_side_idle.png")
const SHELF_TEX := preload("res://assets/art/environment/shelf/sprites/shelf_body_master.png")
const FLOOR_TEX := preload("res://assets/art/environment/floor/room/floor_b02_wood.png")
const POTION_PATH := "res://data/items/potion_hp.tres"
const GOLD := Color(1, 0.92, 0.65)
const LAVENDER := Color(0.88, 0.84, 1.0)
const WARN := Color(1, 0.55, 0.4)

## 시연 좌표 (448×252 안의 위치). 줍기 범위 원은 시연용 그림이며 실제 줍기 범위 px 과 같지 않다
const KEEPER_POS := Vector2(90, 80)
const KEEPER_SIZE := Vector2(120, 110)
const RANGE_CENTER := Vector2(150, 135)
const RANGE_R := 70.0
const FLOOR_ITEM_POS := Vector2(184, 150)
const SHELF_POS := Vector2(318, 106)
const SHELF_SIZE := Vector2(96, 85)
const SLOT_EMPTY := Vector2(368, 120)  # 빈자리 (같은 종류가 든 칸)
const SLOT_SAME := Vector2(340, 120)  # 이미 든 같은 종류
const ITEM_SIZE := 30.0
const GROUND_Y := 200.0

var _t := 0.0
var _running := false
var _potion: Texture2D
var _bg: TextureRect
var _keeper: TextureRect
var _shelf: TextureRect
var _floor_item: TextureRect
var _flyer: TextureRect
var _slot_same: TextureRect
var _slot_new: TextureRect
var _bag: PanelContainer
var _bag_icons: Array[TextureRect] = []
var _key: Label
var _caption: Label
var _shelf_flash := 0.0
var _overlay: Control


func _ready() -> void:
	clip_contents = true
	custom_minimum_size = SIZE
	size = SIZE
	_potion = (load(POTION_PATH) as ItemData).icon()
	_bg = _tex(FLOOR_TEX, Rect2(Vector2.ZERO, SIZE))
	_bg.modulate = Color(0.55, 0.5, 0.6)
	_keeper = _tex(KEEPER_TEX, Rect2(KEEPER_POS, KEEPER_SIZE))
	_shelf = _tex(SHELF_TEX, Rect2(SHELF_POS, SHELF_SIZE))
	_floor_item = _tex(_potion, Rect2(FLOOR_ITEM_POS, Vector2(ITEM_SIZE, ITEM_SIZE)))
	_slot_same = _tex(_potion, Rect2(SLOT_SAME, Vector2(24, 24)))
	_flyer = _tex(_potion, Rect2(FLOOR_ITEM_POS, Vector2(ITEM_SIZE, ITEM_SIZE)))
	_slot_new = _tex(_potion, Rect2(SLOT_EMPTY, Vector2(24, 24)))
	# 보자기 (가득 찬 상태): 실제 회복약 아이콘 세 개로 표시한다
	_bag = PanelContainer.new()
	_bag.position = Vector2(12, 10)
	_bag.add_theme_stylebox_override("panel", _box(Color(0.14, 0.1, 0.2, 0.92), GOLD, 2, 8))
	add_child(_bag)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	_bag.add_child(row)
	var lbl := Label.new()
	lbl.text = "보자기 가득"
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", WARN)
	row.add_child(lbl)
	for i in 3:
		var ic := TextureRect.new()
		ic.texture = _potion
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.custom_minimum_size = Vector2(20, 20)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(ic)
		_bag_icons.append(ic)
	_key = Label.new()
	_key.text = "줍기 (Space · 클릭)"
	_key.add_theme_font_size_override("font_size", 14)
	_key.add_theme_color_override("font_color", GOLD)
	_key.position = Vector2(KEEPER_POS.x - 26, 22)
	_key.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_key)
	_caption = Label.new()
	_caption.position = Vector2(0, SIZE.y - 28)
	_caption.size = Vector2(SIZE.x, 24)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.add_theme_font_size_override("font_size", 16)
	_caption.add_theme_color_override("font_color", LAVENDER)
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption.add_theme_stylebox_override("normal", _box(Color(0.07, 0.05, 0.1, 0.85), Color(0, 0, 0, 0), 0, 6))
	add_child(_caption)
	# 강조 표시 (줍기 범위 · 빈자리 · 번쩍임): 그림 위에 그려야 하므로 맨 위 자식에서 그린다
	_overlay = Control.new()
	_overlay.position = Vector2.ZERO
	_overlay.size = SIZE
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay)
	_overlay.draw.connect(_draw_overlay)
	_apply(0.0)


func _tex(t: Texture2D, r: Rect2) -> TextureRect:
	var n := TextureRect.new()
	n.texture = t
	n.position = r.position
	n.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	n.stretch_mode = TextureRect.STRETCH_SCALE
	n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	n.custom_minimum_size = r.size
	add_child(n)
	n.position = r.position
	n.size = r.size  # 트리에 넣은 뒤에 크기를 준다 (앞에 주면 그림 원래 크기로 덮어쓴다)
	return n


func _box(bg: Color, border: Color, bw: int, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(6)
	return s


## 시연 시작 (처음부터 반복). 보이지 않는 동안에는 진행하지 않는다
func start() -> void:
	_t = 0.0
	_running = true
	set_process(true)


func stop() -> void:
	_running = false
	set_process(false)
	_t = 0.0
	_apply(0.0)


func is_running() -> bool:
	return _running


## 검수용: 시각 t 로 고정한다 (실행 중이면 멈춘다)
func freeze_at(t: float) -> void:
	_running = false
	set_process(false)
	_t = t
	_apply(fmod(t, CYCLE))


func current_time() -> float:
	return fmod(_t, CYCLE)


func _process(delta: float) -> void:
	if not _running or not is_visible_in_tree():
		return
	_t += delta
	_apply(fmod(_t, CYCLE))


## 단계별 연출 (t: 0 ~ CYCLE)
func _apply(t: float) -> void:
	# 단계 1 (0~1.0): 보자기가 가득 찬 상태
	_bag.visible = true
	_bag.modulate.a = 1.0
	_key.visible = t >= 2.4 and t < 2.8
	_caption.text = _caption_for(t)
	# 줍기 범위 (1.0~2.8 표시, 2.8 이후 사라짐)
	_overlay.queue_redraw()
	# 바닥 물건: 2.8 까지 바닥에 있다가 날아간다
	_floor_item.visible = t < 2.8
	_floor_item.modulate.a = 1.0
	# 날아가는 물건 (2.8~3.8): 포물선
	_flyer.visible = t >= 2.8 and t < 3.8
	if _flyer.visible:
		var p := clampf((t - 2.8) / 1.0, 0.0, 1.0)
		var start := FLOOR_ITEM_POS
		var stop_pos := SLOT_EMPTY
		var pos := start.lerp(stop_pos, p) + Vector2(0, -sin(p * PI) * 60.0)
		_flyer.position = pos
	# 빈자리에 자리잡은 물건 (3.8 이후)
	_slot_new.visible = t >= 3.8
	_slot_same.visible = true
	# 선반 강조 (1.8~2.8 빈자리 가리킴, 3.8~4.4 보관 완료 번쩍)
	_shelf_flash = 0.0
	if t >= 3.8 and t < 4.4:
		_shelf_flash = 1.0 - (t - 3.8) / 0.6
	# 보자기 수량은 그대로 (항상 가득 참)
	for ic in _bag_icons:
		ic.modulate.a = 1.0
	# 마지막 구간 (4.4~5.0): 페이드 아웃
	modulate.a = 1.0 if t < 4.4 else clampf(1.0 - (t - 4.4) / 0.6, 0.0, 1.0)
	_overlay.queue_redraw()


func _caption_for(t: float) -> String:
	if t < 1.0:
		return "보자기가 가득 찼어요"
	if t < 1.8:
		return "① 줍기 범위 안에 바닥 물건"
	if t < 2.8:
		return "② 같은 종류가 든 선반에 빈자리"
	if t < 3.8:
		return "③ 줍기 → 선반으로 바로 보관"
	if t < 4.4:
		return "보자기 수량은 그대로예요"
	return ""


func _draw_overlay() -> void:
	var t := current_time()
	# 줍기 범위 원 (1.0~2.8)
	if t >= 1.0 and t < 2.8:
		var a := clampf((t - 1.0) / 0.3, 0.0, 1.0) if t < 1.3 else 1.0
		_overlay.draw_arc(RANGE_CENTER, RANGE_R, 0.0, TAU, 48, Color(GOLD, 0.8 * a), 2.0, true)
		_overlay.draw_circle(RANGE_CENTER, RANGE_R, Color(GOLD, 0.08 * a))
	# 바닥 물건 강조 (1.0~2.8)
	if t >= 1.0 and t < 2.8:
		_overlay.draw_rect(Rect2(FLOOR_ITEM_POS - Vector2(3, 3), Vector2(ITEM_SIZE + 6, ITEM_SIZE + 6)), Color(GOLD, 0.9), false, 2.0)
	# 선반 강조 (1.8~2.8: 빈자리 표시, 3.8~4.4: 번쩍)
	if t >= 1.8 and t < 2.8:
		_overlay.draw_rect(Rect2(SLOT_EMPTY - Vector2(3, 3), Vector2(30, 30)), Color(GOLD, 0.9), false, 2.0)
		_overlay.draw_rect(Rect2(SHELF_POS, SHELF_SIZE), Color(GOLD, 0.8), false, 2.0)
	if _shelf_flash > 0.0:
		_overlay.draw_rect(Rect2(SHELF_POS, SHELF_SIZE), Color(GOLD, 0.9 * _shelf_flash), false, 3.0)
	# 빈자리 가이드 (보관 전)
	if t < 3.8:
		_overlay.draw_rect(Rect2(SLOT_EMPTY, Vector2(24, 24)), Color(GOLD, 0.5), false, 1.0)
