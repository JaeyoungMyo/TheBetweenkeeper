# 보자기 창에서 아이템을 놓는 넓은 자리 (보자기 빈 곳, 오른쪽 맵 등). 판정은 창에 맡긴다 (INV-23, 25)
class_name DropArea
extends Control

var target := "map"
var window: InventoryWindow


func setup(win: InventoryWindow, target_name: String) -> void:
	window = win
	target = target_name
	name = "Drop_" + target_name


## 빈 곳 클릭은 고른 것을 해제한다 (INV-24)
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and not event.ctrl_pressed:
		window.clear_selection()


func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return window.can_drop(target, data)


func _drop_data(_at: Vector2, data: Variant) -> void:
	window.drop(target, data)
