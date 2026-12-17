# 선반 (StaticBody2D). 칸 6개 (가로 2열 × 세로 3단), 칸당 12 (FD-U1-7). 가까이 가서 E 로 선반 패널을 연다 (FR-03)
# 그림: 신규 본체 (art/shelf/shelf_body_96x85.png, 96×85) 하나. 아직 못 쓰는 칸은 잡동사니 오버레이 6종으로 덮는다 (E 창 선반과 같다)
# 찬 칸에는 들어 있는 아이템 아이콘을 단 위에 작게 그린다
class_name StorageFacility
extends StaticBody2D

@export var data: FacilityData
var state: FacilityState
var facility_id := ""
## 선반 번호 (0부터). 선반 색은 모두 같다 (번호는 이름표로 구분)
var shelf_index := 0
var body: Node2D

## 신규 선반 본체 원화 (912×817, 설백 원본). 맵 표시 크기 96×85 로 줄여 그린다 (축소는 밉맵으로 부드럽게)
const BODY_TEX: Texture2D = preload("res://art/shelf/source/shelf_body_master.png")
## 칸별 잡동사니 오버레이 원화 (칸 번호 k → 같은 칸은 두 화면에서 항상 같은 그림). 폭 36 으로 줄여 그린다
const CLUTTER_TEX: Array[Texture2D] = [
	preload("res://art/shelf/source/overlay_A_master.png"),
	preload("res://art/shelf/source/overlay_B_master.png"),
	preload("res://art/shelf/source/overlay_C_master.png"),
	preload("res://art/shelf/source/overlay_D_master.png"),
	preload("res://art/shelf/source/overlay_E_master.png"),
	preload("res://art/shelf/source/overlay_F_master.png"),
]
const BODY_SIZE := Vector2(96, 85)
## 칸 사각형 (본체 그림 안 좌표, 왼쪽 위 기준). 왼쪽 열 0~2, 오른쪽 열 3~5 (위에서 아래 순서)
## 측정: 왼쪽 내부 x 12~45, 오른쪽 내부 x 50~83 (가운데 기둥 46~49 기준 대칭). 단 윗면 y: 27 / 51 / 73
const SLOT_RECTS := [
	Rect2(12, 8, 33, 19),
	Rect2(12, 33, 33, 18),
	Rect2(12, 57, 33, 16),
	Rect2(50, 8, 33, 19),
	Rect2(50, 33, 33, 18),
	Rect2(50, 57, 33, 16),
]
const MAX_SLOTS := 6
## 오버레이 가로 (36) 가 칸 (33) 보다 넓어 가운데 맞춤 (양쪽 1.5 px 겹침)
const CLUTTER_W := 36.0
const ICON_SIZE := 14.0
## 선반 바닥선은 position.y + FOOT 에 맞춘다
const FOOT := 42.0
## 그림 배율 (1x). 맵 표시 크기 = 본체 크기
const SCALE := 1.0

var _shape: RectangleShape2D
var _icons: Array = []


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


## 칸 번호 → 칸 사각형 (노드 로컬 좌표)
static func slot_rect(slot: int) -> Rect2:
	var r: Rect2 = SLOT_RECTS[slot]
	return Rect2(body_origin() + r.position, r.size)


## 잡동사니 오버레이 배율 (원화 폭 → CLUTTER_W, 비율 유지)
static func clutter_scale(slot: int) -> float:
	return CLUTTER_W / (CLUTTER_TEX[slot] as Texture2D).get_width()


## 잡동사니 오버레이 표시 크기 (노드 단위)
static func clutter_size(slot: int) -> Vector2:
	var t := CLUTTER_TEX[slot] as Texture2D
	return Vector2(CLUTTER_W, t.get_height() * clutter_scale(slot))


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


## 아직 못 쓰는 칸 (slot_count 이상) 은 잡동사니 오버레이로 덮는다. 칸 확장을 하면 그 칸만 치워진다
func _draw_clutter() -> void:
	for slot in range(state.slot_count, MAX_SLOTS):
		var r := tier_rect(slot)
		var pic := Sprite2D.new()
		pic.name = "Clutter%d" % slot
		pic.texture = CLUTTER_TEX[slot]
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		pic.centered = false
		pic.scale = Vector2.ONE * clutter_scale(slot)
		var h := clutter_size(slot).y
		pic.position = Vector2(r.position.x + (r.size.x - CLUTTER_W) / 2, r.end.y - h)
		body.add_child(pic)


## 잠긴 칸 (잡동사니 오버레이가 덮인 칸) 인지 (테스트 · 확인용)
func has_clutter(slot: int) -> bool:
	return body != null and body.get_node_or_null("Clutter%d" % slot) != null


## 찬 칸: 들어 있는 아이템 아이콘을 단 위에 나란히 (넘치면 겹쳐서) 놓는다
func _draw_contents() -> void:
	for slot in state.slot_count:
		var ids: Array = state.slot_items[slot]
		if ids.is_empty():
			continue
		var r := tier_rect(slot)
		var step := minf(ICON_SIZE, (r.size.x - ICON_SIZE) / maxf(1, ids.size() - 1))
		for k in ids.size():
			var item: ItemInstance = ItemManager.items.get(ids[k])
			if item == null:
				continue
			var tex: Texture2D = item.data.icon()
			if tex == null:
				continue
			var icon := Sprite2D.new()
			icon.texture = tex
			icon.centered = false
			icon.scale = Vector2.ONE * ICON_SIZE / tex.get_size().x
			icon.position = Vector2(r.position.x + k * step, r.end.y - ICON_SIZE)
			icon.modulate = Color(1, 1, 1) / body.modulate  # 아이콘은 선반 색에 물들지 않게
			body.add_child(icon)
