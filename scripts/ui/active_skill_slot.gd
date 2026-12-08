# 액티브 스킬 칸 하나: 어두운 판 위 아이콘, 오른쪽 아래 단축키, 쿨타임 중이면 어둡게 + 남은 초 + 원형 호
class_name ActiveSkillSlot
extends Control

signal clicked(id: String)

var skill_id := ""
var action := ""
var icon_kind := ""
var left := 0.0
var total := 1.0
var _icon: SkillIcon


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_NONE


func _ready() -> void:
	_icon = SkillIcon.new()
	_icon.position = Vector2(6, 4)
	_icon.size = size - Vector2(12, 14)
	add_child(_icon)
	_icon.set_kind(icon_kind, ActiveSkillBar.READY_COLOR)


func set_cooldown(l: float, t: float) -> void:
	var was_ready := left <= 0.0
	left = maxf(0.0, l)
	total = maxf(0.01, t)
	if _icon != null and was_ready != (left <= 0.0):
		_icon.set_kind(icon_kind, ActiveSkillBar.READY_COLOR if left <= 0.0 else ActiveSkillBar.WAIT_COLOR)
	queue_redraw()


func ready_to_use() -> bool:
	return left <= 0.0


## 이 스킬의 지금 단축키 이름 (키 재지정 반영)
func key_text() -> String:
	if not InputMap.has_action(action):
		return ""
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			var k: int = ev.physical_keycode if ev.physical_keycode != 0 else ev.keycode
			return OS.get_keycode_string(k)
	return ""


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		accept_event()
		clicked.emit(skill_id)


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, Color(0.08, 0.07, 0.12, 0.82))
	var c := size / 2.0
	var rad := minf(size.x, size.y) / 2.0 - 2.0
	if left > 0.0:
		# 쿨타임: 테두리 호가 다시 채워지고, 남은 초를 가운데에 쓴다
		draw_rect(r, Color(0, 0, 0, 0.5))
		draw_arc(c, rad, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - left / total), 40, ActiveSkillBar.WAIT_COLOR, 3.0, true)
	else:
		draw_rect(r, ActiveSkillBar.READY_COLOR, false, 2.0)
	var f: Font = ThemeDB.fallback_font
	if left > 0.0:
		var t := "%d" % ceili(left)
		draw_string_outline(f, Vector2(0, c.y + 8), t, HORIZONTAL_ALIGNMENT_CENTER, size.x, 22, 4, Color.BLACK)
		draw_string(f, Vector2(0, c.y + 8), t, HORIZONTAL_ALIGNMENT_CENTER, size.x, 22, Color.WHITE)
	var key := key_text()
	if key != "":
		var y := size.y - 4.0
		draw_string_outline(f, Vector2(0, y), key, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 4.0, 12, 3, Color.BLACK)
		draw_string(f, Vector2(0, y), key, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 4.0, 12, Color(1, 1, 1, 0.95))
