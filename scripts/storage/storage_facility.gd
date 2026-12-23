# 선반 (StaticBody2D). 칸 6개 (가로 2열 × 세로 3단), 칸당 12 (FD-U1-7). 가까이 가서 E 로 선반 패널을 연다 (FR-03)
# 그림: 신규 본체 (assets/art/environment/shelf/sprites/shelf_body_master.png, 912×817 을 96×85 로 축소) 하나. 아직 못 쓰는 칸은 잡동사니 오버레이 6종으로 덮는다 (E 창 선반과 같다)
# 찬 칸에는 들어 있는 아이템 아이콘을 단 위에 작게 그린다
class_name StorageFacility
extends StaticBody2D

@export var data: FacilityData
var state: FacilityState
var facility_id := ""
## 선반 번호 (0부터). 선반 색은 모두 같다 (번호는 이름표로 구분)
var shelf_index := 0
var body: Node2D

## 신규 선반 본체 원화 (912×817, 설백 원본). 맵 표시 크기 96×85 로 줄여 그린다 (밉맵 샘플링)
const BODY_TEX: Texture2D = preload("res://assets/art/environment/shelf/sprites/shelf_body_master.png")
## 칸별 잡동사니 오버레이 원화 (R02 HD, 374 px 캔버스). 칸 번호 k → 같은 칸은 두 화면에서 항상 같은 그림
const CLUTTER_TEX: Array[Texture2D] = [
	preload("res://assets/art/environment/shelf/sprites/r02/overlay_a.png"),
	preload("res://assets/art/environment/shelf/sprites/r02/overlay_b.png"),
	preload("res://assets/art/environment/shelf/sprites/r02/overlay_c.png"),
	preload("res://assets/art/environment/shelf/sprites/r02/overlay_d.png"),
	preload("res://assets/art/environment/shelf/sprites/r02/overlay_e.png"),
	preload("res://assets/art/environment/shelf/sprites/r02/overlay_f.png"),
]
## 오버레이 배치 (원화 912×817 좌표, R02 layout.json). 칸 k 의 오버레이 좌상단
const CLUTTER_LAYOUT := [Vector2(60, 78), Vector2(60, 312), Vector2(60, 558), Vector2(478, 78), Vector2(478, 312), Vector2(478, 548)]
const BODY_MASTER_SIZE := Vector2(912, 817)
const BODY_SIZE := Vector2(96, 85)
## 칸 사각형 (본체 그림 안 좌표, 왼쪽 위 기준). 왼쪽 열 0~2, 오른쪽 열 3~5 (위에서 아래 순서)
## R02 원화 기준 (912×817 내부 좌표를 96×85 로 옮김): 왼쪽 내부 x 60~434, 오른쪽 478~852, 단 윗면 y 247 / 478 / 703 (축소 후 좌우 여백 6 씩 대칭)
const SLOT_RECTS := [
	Rect2(6, 8, 40, 18),
	Rect2(6, 33, 40, 17),
	Rect2(6, 57, 40, 16),
	Rect2(50, 8, 40, 18),
	Rect2(50, 33, 40, 17),
	Rect2(50, 57, 40, 16),
]
const MAX_SLOTS := 6
## 선반 바닥선은 position.y + FOOT 에 맞춘다
const FOOT := 42.0
## 그림 배율 (1x). 맵 표시 크기 = 본체 크기
const SCALE := 1.0

var _shape: RectangleShape2D
var _icons: Array = []
## 같은 아이템 찾기 (마법 1번) 로 외곽선을 그릴 아이템 id 집합
var _find_ids: Dictionary = {}
## 아이템 id → 본체 좌표 그림 사각형 (외곽선 계산용, _draw_contents 가 채운다)
var _item_rects: Dictionary = {}
const FIND_OUTLINE_COLOR := Color(0.3, 1.0, 0.35)
const FIND_OUTLINE_WIDTH := 2.0


func _ready() -> void:
	if data == null:
		data = FacilityData.new()
		data.facility_id = "shelf_basic"
		data.display_name = "선반"
	state = FacilityState.new(facility_id if facility_id != "" else data.facility_id, data.slot_count, data.slot_item_limit)
	var shape := CollisionShape2D.new()
	_shape = RectangleShape2D.new()
	shape.shape = _shape
	add_child(shape)
	body = Node2D.new()
	body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(body)
	refresh_look()


## 그림 크기 (본체 고정)
var _m07_mark: Sprite2D
var _ext_mark: Node2D


## P06: 확장 거리에서 실제 보관 가능한 선반의 금색 외곽선 (선반당 한 번 만들고 켜고 끈다. 입력을 받지 않는다)
func set_ext_mark(on: bool) -> void:
	if on and _ext_mark == null:
		_ext_mark = Node2D.new()
		_ext_mark.z_index = 18
		var r := Rect2(to_local(bounds().position), bounds().size)  # 도착 강조와 같은 선반 외곽
		_ext_mark.draw.connect(func() -> void: _ext_mark.draw_rect(r.grow(2.0), Color(1.0, 0.87, 0.53, 0.9), false, 2.0))
		add_child(_ext_mark)
		_ext_mark.queue_redraw()
	if _ext_mark != null:
		_ext_mark.visible = on


## M07 공간 도약: 원격 이용 가능한 선반 위에 기존 증강 아이콘을 띄운다 (입력을 받지 않는다)
func set_m07_mark(on: bool) -> void:
	if on and _m07_mark == null:
		_m07_mark = Sprite2D.new()
		_m07_mark.texture = load("res://assets/art/icons/augment/m07.png")
		var w := float(_m07_mark.texture.get_width())
		_m07_mark.scale = Vector2.ONE * (28.0 / maxf(w, 1.0))
		_m07_mark.position = Vector2(world_size().x * 0.5, -22.0)
		_m07_mark.z_index = 50
		add_child(_m07_mark)
	if _m07_mark != null:
		_m07_mark.visible = on


func size() -> Vector2:
	return BODY_SIZE


## 화면에 보이는 크기 (배율 적용)
func world_size() -> Vector2:
	return size() * SCALE


func bounds() -> Rect2:
	var sz := world_size()
	return Rect2(global_position + Vector2(-sz.x / 2, FOOT - sz.y), sz)


func hit(point: Vector2) -> bool:
	return bounds().has_point(point)


## 본체 그림 왼쪽 위 (노드 로컬 좌표)
static func body_origin() -> Vector2:
	return Vector2(-BODY_SIZE.x / 2, FOOT - BODY_SIZE.y)


## 두 칸이 같은 선반에서 상하좌우로 맞닿는지. 칸 번호: 왼쪽 열 0~2, 오른쪽 열 3~5 (위 → 아래, SLOT_RECTS 순서)
## 같은 열은 위아래 (차이 1), 같은 행은 좌우 (차이 3) 가 인접이다
static func slots_adjacent(a: int, b: int) -> bool:
	if a == b or a < 0 or b < 0 or a >= MAX_SLOTS or b >= MAX_SLOTS:
		return false
	if a / 3 == b / 3:
		return absi(a % 3 - b % 3) == 1
	return a % 3 == b % 3


## 칸 번호 → 칸 사각형 (노드 로컬 좌표)
static func slot_rect(slot: int) -> Rect2:
	var r: Rect2 = SLOT_RECTS[slot]
	return Rect2(body_origin() + r.position, r.size)


## 잡동사니 오버레이 표시 위치·크기 (본체 그림 기준, 노드 단위). 위치는 칸 번호, 그림은 pick (칸마다 랜덤) 으로 정한다
static func clutter_rect(slot: int, pick: int) -> Rect2:
	var k := BODY_SIZE / BODY_MASTER_SIZE
	var t := CLUTTER_TEX[pick] as Texture2D
	return Rect2(CLUTTER_LAYOUT[slot] * k, t.get_size() * k)


## 칸 번호 → 칸 사각형 (노드 로컬 좌표). 기존 이름 호환
func tier_rect(slot: int) -> Rect2:
	return slot_rect(slot)


## 본체 그림 · 잡동사니 오버레이 · 칸별 아이콘을 다시 그린다
func refresh_look() -> void:
	if body == null or state == null:
		return
	for c in body.get_children():
		body.remove_child(c)  # 바로 떼어 내야 새 이름 (Clutter%d) 이 겹치지 않는다
		c.queue_free()
	var sz := world_size()
	_shape.size = sz
	body.scale = Vector2.ONE * SCALE
	body.position = Vector2(0, FOOT * (1.0 - SCALE))
	(get_child(0) as CollisionShape2D).position = Vector2(0, FOOT - sz.y / 2)
	body.modulate = Color(1, 1, 1)
	var sprite := Sprite2D.new()
	sprite.texture = BODY_TEX
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.centered = false
	sprite.scale = BODY_SIZE / BODY_TEX.get_size()
	sprite.position = body_origin()
	body.add_child(sprite)
	_draw_clutter()
	_draw_contents()
	_add_find_layer()


## 아직 못 쓰는 칸 (slot_count 이상) 은 잡동사니 오버레이로 덮는다. 칸 확장을 하면 그 칸만 치워진다
func _draw_clutter() -> void:
	for slot in range(state.slot_count, MAX_SLOTS):
		var r := tier_rect(slot)
		var pic := Sprite2D.new()
		pic.name = "Clutter%d" % slot
		var pick: int = state.clutter_of(slot)
		pic.texture = CLUTTER_TEX[pick]
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		pic.centered = false
		var cr := clutter_rect(slot, pick)
		var tex_size := (CLUTTER_TEX[pick] as Texture2D).get_size()
		pic.scale = cr.size / tex_size
		pic.position = body_origin() + cr.position
		body.add_child(pic)


## 잠긴 칸 (잡동사니 오버레이가 덮인 칸) 인지 (테스트 · 확인용)
func has_clutter(slot: int) -> bool:
	return body != null and body.get_node_or_null("Clutter%d" % slot) != null


## 맵 바닥 배치 (칸 k 안, 본체 그림 단위). 아이템 크기는 개수와 상관없이 고정 (칸 높이에 맞추고 비율 유지, 최대 폭 FLOOR_ITEM_W).
## 가운데 정렬로 좌우 끝 사이에 고르게 놓는다. 개수가 많아 겹치면 차곡차곡 겹친다. 불투명 부분 하단을 칸 바닥 (단 윗면) 에 맞춘다
const FLOOR_ITEM_W := 14.0
static func floor_layout(slot: int, textures: Array) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var n := textures.size()
	if n == 0:
		return out
	var cell: Rect2 = SLOT_RECTS[slot]
	var box := Vector2(FLOOR_ITEM_W, cell.size.y)
	var span := maxf(0.0, cell.size.x - box.x)
	for i in n:
		var tex: Texture2D = textures[i]
		var opaque := icon_opaque_rect(tex)
		var sc := minf(box.x / opaque.size.x, box.y / opaque.size.y)
		var cx := cell.position.x + box.x / 2 + (span * i / (n - 1) if n > 1 else span / 2)
		var x := cx - (opaque.position.x + opaque.size.x / 2) * sc
		var y := cell.end.y - opaque.end.y * sc
		out.append(Rect2(Vector2(x, y), tex.get_size() * sc))
	return out


## E 창 격자 배치 (칸 k 안, 본체 그림 단위). 칸을 가로 3 × 세로 2 로 나눠 한 칸에 한 아이템씩 가운데에 놓는다.
## 아이템 크기는 개수와 무관하게 고정 (격자 칸에 맞춰 비율 유지). 격자 칸끼리 겹치지 않는다. 순서: 왼쪽 위에서 가로로
static func grid_layout(slot: int, textures: Array) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var cell: Rect2 = SLOT_RECTS[slot]
	var cw := cell.size.x / 3.0
	var ch := cell.size.y / 2.0
	for i in mini(textures.size(), 6):
		var tex: Texture2D = textures[i]
		var opaque := icon_opaque_rect(tex)
		var box := Vector2(cw - 1.0, ch - 1.0)
		var sc := minf(box.x / opaque.size.x, box.y / opaque.size.y) * GRID_GROW
		var center := cell.position + Vector2((i % 3 + 0.5) * cw, (i / 3 + 0.5) * ch)
		var pos := center - (opaque.position + opaque.size / 2) * sc
		out.append(Rect2(pos, tex.get_size() * sc))
	return out


## 보자기 격자 아이템 확대 배율 (기준 크기 대비). 칸 간 겹침이 생기지 않는 최대치로 맞춘다
const GRID_GROW := 1.12

## 아이템 그림의 불투명 영역 (픽셀, 전체 그림 기준)
static func icon_opaque_rect(tex: Texture2D) -> Rect2:
	var used := tex.get_image().get_used_rect()
	return Rect2(used.position, used.size)


## 찬 칸: 들어 있는 아이템 그림을 맵 바닥에 놓는다 (floor_layout)
func _draw_contents() -> void:
	_item_rects.clear()
	for slot in state.slot_count:
		var ids: Array = state.slot_items[slot]
		var textures: Array = []
		var tex_ids: Array = []
		for id in ids:
			var item: ItemInstance = ItemManager.items.get(id)
			var tex: Texture2D = item.data.icon() if item != null else null
			if tex != null:
				textures.append(tex)
				tex_ids.append(id)
		var rects := floor_layout(slot, textures)
		for k in rects.size():
			var icon := Sprite2D.new()
			icon.texture = textures[k]
			icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			icon.centered = false
			icon.scale = rects[k].size / (textures[k] as Texture2D).get_size()
			icon.position = body_origin() + rects[k].position  # 칸 좌표는 본체 그림 기준 (clutter 와 같은 기준)
			icon.modulate = Color(1, 1, 1) / body.modulate  # 아이콘은 선반 색에 물들지 않게
			body.add_child(icon)
			_item_rects[tex_ids[k]] = Rect2(body_origin() + rects[k].position, rects[k].size)


## 같은 아이템 찾기: 지금 외곽선을 그릴 선반 안 아이템 id 목록을 정한다 (빈 목록이면 끈다)
func set_find_ids(ids: Array) -> void:
	_find_ids.clear()
	for id in ids:
		_find_ids[id] = true
	if _find_layer != null:
		_find_layer.queue_redraw()


var _find_layer: Node2D


## 외곽선 레이어 (본체 자식). 아이콘 위에 그려 아이템 둘레에 선을 보인다
func _add_find_layer() -> void:
	_find_layer = Node2D.new()
	_find_layer.z_index = 1
	_find_layer.draw.connect(_draw_find_outlines)
	body.add_child(_find_layer)


## 찾기 외곽선 범위 (월드 좌표). 야간 덮개가 이 테두리를 어둡게 하지 않도록 OutlineLayer 가 읽는다
func find_outline_rects() -> Array:
	var out: Array = []
	for id in _find_ids.keys():
		if _item_rects.has(id):
			var r: Rect2 = _item_rects[id]
			out.append(Rect2(body.to_global(r.position), r.size).grow(2.0))
	return out


func _draw_find_outlines() -> void:
	for id in _find_ids.keys():
		if _item_rects.has(id):
			var r: Rect2 = _item_rects[id]
			_find_layer.draw_rect(r.grow(2.0), FIND_OUTLINE_COLOR, false, FIND_OUTLINE_WIDTH)
