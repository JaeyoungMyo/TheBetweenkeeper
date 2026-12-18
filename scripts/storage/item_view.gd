# 맵 위 아이템 표시. 호버 시 이름 표시 (FR-05, D-16)
class_name ItemView
extends Node2D

var item: ItemInstance
var _box: ColorRect

const SIZE := Vector2(20, 20)
const BOX_COLOR := Color(0.95, 0.8, 0.35)  # 아이콘이 없을 때 임시 상자 색
const FIND_OUTLINE_COLOR := Color(0.3, 1.0, 0.35)  # 같은 아이템 찾기 (마법 1번) 외곽선 색 (초록)
const FIND_OUTLINE_WIDTH := 2.0

## 같은 아이템 찾기 (마법 1번) 로 강조 중이면 외곽선을 그린다. 아이템 그림 색은 건드리지 않는다
var find_outline := false


func set_find_outline(on: bool) -> void:
	if find_outline == on:
		return
	find_outline = on
	queue_redraw()


func _draw() -> void:
	if not find_outline:
		return
	var pad := Vector2(2, 2)
	draw_rect(Rect2(-SIZE / 2 - pad, SIZE + pad * 2), FIND_OUTLINE_COLOR, false, FIND_OUTLINE_WIDTH)


func setup(instance: ItemInstance) -> void:
	item = instance
	var tex := item.data.icon()
	if tex != null:
		var sprite := Sprite2D.new()
		sprite.texture = tex
		sprite.scale = Vector2(1.25, 1.25)  # 16px 아이콘을 1.25배 (20px) (맵 안에서 잘 보이도록)
		add_child(sprite)
	else:
		_box = ColorRect.new()
		_box.size = SIZE
		_box.position = -SIZE / 2
		_box.color = BOX_COLOR
		_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_box)
	sync()


func sync() -> void:
	position = item.world_position
	visible = item.state in [ItemInstance.State.INCOMING, ItemInstance.State.CARRIED]  # 전달된 아이템은 포탈로 사라진다 (화면에 쌓이지 않는다)


## 입고 연출: from_world (맵 위) 에서 떨어져 내려와 한 번 튀고 멈춘다. 그림만 움직이고 위치 판정은 그대로
func play_drop(from_world: Vector2) -> void:
	if get_child_count() == 0:
		return
	var visual := get_child(0) as Node2D
	var base := visual.position
	visual.position = base + (from_world - position)
	var tween := create_tween()
	tween.tween_property(visual, "position", base, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(visual, "position", base + Vector2(0, -7), 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(visual, "position", base, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func hit(point: Vector2) -> bool:
	return Rect2(position - SIZE / 2, SIZE).grow(2).has_point(point)
