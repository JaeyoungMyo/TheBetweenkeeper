# 맵 위 아이템 표시. 호버 시 이름 표시 (FR-05, D-16)
class_name ItemView
extends Node2D

var item: ItemInstance
var _box: ColorRect

const SIZE := Vector2(20, 20)
const COLORS := {"light": Color(0.6, 0.9, 0.5), "medium": Color(0.95, 0.8, 0.35), "heavy": Color(0.9, 0.45, 0.35)}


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
		_box.color = COLORS.get(item.data.weight_class(), Color.WHITE)
		_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_box)
	sync()


func sync() -> void:
	position = item.world_position
	visible = item.state in [ItemInstance.State.INCOMING, ItemInstance.State.CARRIED, ItemInstance.State.DELIVERED]


func hit(point: Vector2) -> bool:
	return Rect2(position - SIZE / 2, SIZE).grow(2).has_point(point)
