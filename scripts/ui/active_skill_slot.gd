# 액티브 스킬 칸 하나: 어두운 판 위 아이콘, 오른쪽 아래 단축키, 쿨타임 중이면 어둡게 + 남은 초 + 원형 호
class_name ActiveSkillSlot
extends Control

signal clicked(id: String)

var skill_id := ""
var action := ""
var icon_kind := ""
var left := 0.0
var total := 1.0
var _tex: Texture2D
const ICON := 41.0
## 스킬별 아이콘 그림 (art/ui/active_skill, 투명 배경 PNG)
const ICON_PATHS := {
	"dash": "res://art/ui/active_skill/icon_dash.png",
	"find_same": "res://art/ui/active_skill/icon_find_same.png",
	"auto_pick": "res://art/ui/active_skill/icon_pickup_skill.png",
	"auto_sort": "res://art/ui/active_skill/icon_shelf_sort.png",
}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_NONE


func _ready() -> void:
	# 그림 아이콘 (41px 고정, 칸 위쪽 가운데). 단축키는 아이콘 바로 아래 (겹치지 않게)
	# 가져오기 (.import) 파일이 없는 새 클론에서도 보이도록 파일을 직접 읽는다
	var img := Image.load_from_file(ProjectSettings.globalize_path(ICON_PATHS.get(icon_kind, ICON_PATHS["dash"])))
	if img != null:
		_tex = ImageTexture.create_from_image(img)


func set_cooldown(l: float, t: float) -> void:
	left = maxf(0.0, l)
	total = maxf(0.01, t)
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
	# 검은 판 · 테두리 없이 아이콘만 그린다. 쿨타임은 아이콘 위에 호 · 남은 초
	var icon_rect := Rect2(Vector2((size.x - ICON) / 2.0, 0), Vector2(ICON, ICON))
	var c := icon_rect.get_center()
	var rad := ICON / 2.0 - 1.0
	var f: Font = ThemeDB.fallback_font
	if _tex != null:
		# 쿨타임 중에는 그림을 어둡게
		var tint := Color(1, 1, 1) if left <= 0.0 else Color(0.5, 0.5, 0.55)
		draw_texture_rect(_tex, icon_rect, false, tint)
	if left > 0.0:
		draw_rect(icon_rect, Color(0, 0, 0, 0.5))
		draw_arc(c, rad, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - left / total), 40, ActiveSkillBar.WAIT_COLOR, 3.0, true)
		var t := "%d" % ceili(left)
		draw_string_outline(f, Vector2(0, c.y + 8), t, HORIZONTAL_ALIGNMENT_CENTER, size.x, 22, 4, Color.BLACK)
		draw_string(f, Vector2(0, c.y + 8), t, HORIZONTAL_ALIGNMENT_CENTER, size.x, 22, Color.WHITE)
	var key := key_text()
	if key != "":
		# 단축키: 칸 가운데, 아이콘 바로 아래
		var y := ICON + 13.0
		draw_string_outline(f, Vector2(0, y), key, HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, 3, Color.BLACK)
		draw_string(f, Vector2(0, y), key, HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, Color(1, 1, 1, 0.95))
