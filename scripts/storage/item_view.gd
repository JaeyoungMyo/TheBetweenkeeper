# 맵 위 아이템 표시. 호버 시 이름 표시 (FR-05, D-16)
class_name ItemView
extends Node2D

var item: ItemInstance
var _box: ColorRect

const SIZE := Vector2(20, 20)
const BOX_COLOR := Color(0.95, 0.8, 0.35)  # 아이콘이 없을 때 임시 상자 색
const FIND_OUTLINE_COLOR := Color(0.3, 1.0, 0.35)  # 같은 아이템 찾기 (마법 1번) 외곽선 색 (초록)
const FIND_OUTLINE_WIDTH := 2.0
const QUEST_OUTLINE_COLOR := Color(1.0, 0.85, 0.2)  # 긴급 요청 대상 외곽선 색 (노랑, SKILL-VISUAL-01)
const QUEST_PULSE_SEC := 1.2  # 외곽선 밝기 한 주기 (초기값)
const QUEST_PULSE_MIN := 0.35  # 가장 어두울 때도 외곽선이 사라지지 않는 밝기 (부드러운 점멸)

## 같은 아이템 찾기 (마법 1번) 로 강조 중이면 외곽선을 그린다. 아이템 그림 색은 건드리지 않는다
var find_outline := false
## 긴급 요청 대상이면 노란 외곽선을 부드럽게 점멸한다. 그림 색은 건드리지 않는다
var quest_outline := false
var _quest_t := 0.0


func _ready() -> void:
	# BUG-C01: 씬 트리 진입 시 Node 가 처리 루프를 다시 켜므로, 진입 뒤에 현재 강조 상태와 맞춘다
	set_process(quest_outline)
	add_to_group("night_outline")  # 야간 밝기가 바뀌면 외곽선을 다시 그린다 (NightDim.lift 보정)


func set_find_outline(on: bool) -> void:
	if find_outline == on:
		return
	find_outline = on
	queue_redraw()


## 긴급 요청 강조. 켜져 있는 동안만 매 프레임 갱신하고, 끄면 처리 루프도 멈춘다 (Tween · Shader 를 만들지 않는다)
func set_quest_outline(on: bool) -> void:
	if quest_outline == on:
		return
	quest_outline = on
	_quest_t = 0.0
	set_process(on)
	queue_redraw()


func _process(delta: float) -> void:
	_quest_t += delta
	queue_redraw()


func _draw() -> void:
	var pad := Vector2(2, 2)
	var rect := Rect2(-SIZE / 2 - pad, SIZE + pad * 2)
	# P04: 긴급 요청 강조가 마법 1번 초록 외곽선보다 우선한다. 요청이 끝나면 초록이 그대로 남아 있다
	if quest_outline:
		var wave := 0.5 + 0.5 * sin(_quest_t * TAU / QUEST_PULSE_SEC)
		var alpha := lerpf(QUEST_PULSE_MIN, 1.0, wave)
		draw_rect(rect, NightDim.lift(Color(QUEST_OUTLINE_COLOR, alpha)), false, FIND_OUTLINE_WIDTH)
	elif find_outline:
		draw_rect(rect, NightDim.lift(FIND_OUTLINE_COLOR), false, FIND_OUTLINE_WIDTH)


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
