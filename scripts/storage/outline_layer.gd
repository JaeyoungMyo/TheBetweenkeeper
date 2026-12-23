# 찾기 · 긴급 요청 외곽선의 밝기 유지 (CAMP-ATMOSPHERE-01 STEP03 · STEP05-FIX).
# 외곽선은 기존대로 아이템 (ItemView) · 선반 (StorageFacility) 이 그린다. 이 노드는 조명 마스크 안에 같은 테두리를 흰색으로 그려
# 야간 덮개가 테두리를 어둡게 하지 않게만 한다.
class_name OutlineLayer
extends Node2D

## 외곽선과 같은 굵기 (더 굵으면 테두리 둘레에 바닥 원래 색이 비친다)
const WIDTH := ItemView.FIND_OUTLINE_WIDTH

## 아이템 · 선반을 가진 방 (StorageRoom)
var room: Node = null


func _process(_delta: float) -> void:
	queue_redraw()


## 지금 밝기를 유지할 테두리 (월드 좌표)
func rects() -> Array:
	var out: Array = []
	if room == null:
		return out
	for v in room.views.values():
		if is_instance_valid(v) and (v.quest_outline or v.find_outline):
			out.append(Rect2(v.position - ItemView.SIZE / 2.0, ItemView.SIZE).grow(2.0))
	for s in room.shelves:
		out.append_array(s.find_outline_rects())
	return out


func _draw() -> void:
	for r: Rect2 in rects():
		draw_rect(r, Color.WHITE, false, WIDTH)
