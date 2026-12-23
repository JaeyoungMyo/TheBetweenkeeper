# 찾기 · 긴급 요청 외곽선 (CAMP-ATMOSPHERE-01 STEP03). 야간 덮개 위에 그려 밝기 변화에서 뺀다 (선택 테두리 보호)
class_name OutlineLayer
extends Node2D

const FIND_COLOR := Color(0.3, 1.0, 0.35)
const QUEST_COLOR := Color(1.0, 0.85, 0.2)
const WIDTH := 2.0
const QUEST_PULSE_SEC := 1.2
const QUEST_PULSE_MIN := 0.35

## 아이템 · 선반을 가진 방 (StorageRoom)
var room: Node = null
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	if room == null:
		return
	var pad := Vector2(2, 2)
	for v in room.views.values():
		if not (v is ItemView):
			continue
		var view := v as ItemView
		if not (view.quest_outline or view.find_outline):
			continue
		var rect := Rect2(view.position - ItemView.SIZE / 2.0 - pad, ItemView.SIZE + pad * 2.0)
		if view.quest_outline:
			var wave := 0.5 + 0.5 * sin(_t * TAU / QUEST_PULSE_SEC)
			draw_rect(rect, Color(QUEST_COLOR, lerpf(QUEST_PULSE_MIN, 1.0, wave)), false, WIDTH)
		else:
			draw_rect(rect, FIND_COLOR, false, WIDTH)
	for s in room.shelves:
		for r in s.find_outline_rects():
			draw_rect((r as Rect2).grow(2.0), FIND_COLOR, false, WIDTH)
