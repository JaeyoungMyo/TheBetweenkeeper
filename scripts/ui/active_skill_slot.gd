# 액티브 스킬 칸 하나: 아이콘 (41px), 아이콘 아래 단축키. 쿨타임 중이면 흑백 아이콘 + 아이콘 가운데 남은 초 숫자
class_name ActiveSkillSlot
extends Control

signal clicked(id: String)

var skill_id := ""
var action := ""
var icon_kind := ""
var left := 0.0
var total := 1.0
var _tex: Texture2D
var _tex_gray: Texture2D
const ICON := 41.0
## 스킬별 아이콘 그림 (art/ui/active_skill, 투명 배경 PNG)
const ICON_PATHS := {
	"dash": "res://art/ui/active_skill/icon_dash.png",
	"find_same": "res://art/ui/active_skill/icon_find_same.png",
	"auto_pick": "res://art/ui/active_skill/icon_pickup_skill.png",
	"auto_sort": "res://art/ui/active_skill/icon_shelf_sort.png",
	"time_stop": "res://art/ui/active_skill/icon_dash.png",  # 시간 정지 전용 그림 없음: 임시로 대시 그림
}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_NONE


## 스킬 이름 (마우스를 올리면 툴팁으로 이름만 보인다)
const NAMES := {
	"dash": "대시",
	"find_same": "같은 아이템 찾기",
	"auto_pick": "자동 줍기",
	"auto_sort": "자동 정리",
	"time_stop": "시간 정지",
}


func _ready() -> void:
	tooltip_text = NAMES.get(skill_id, "")
	# 그림 아이콘 (41px 고정, 칸 위쪽 가운데). 단축키는 아이콘 바로 아래 (겹치지 않게)
	var icon_path: String = ICON_PATHS.get(icon_kind, ICON_PATHS["dash"])
	var src: Texture2D = (load(icon_path) as Texture2D) if ResourceLoader.exists(icon_path, "Texture2D") else null
	var img := _safe_copy(src)
	if img != null:
		# 작게 줄인 뒤 흑백 사본을 만든다 (쿨타임 중 표시용)
		img.resize(96, 96, Image.INTERPOLATE_LANCZOS)
		_tex = ImageTexture.create_from_image(img)
		var gray := img.duplicate()
		for y in gray.get_height():
			for x in gray.get_width():
				var px: Color = gray.get_pixel(x, y)
				var v: float = px.r * 0.299 + px.g * 0.587 + px.b * 0.114
				gray.set_pixel(x, y, Color(v, v, v, px.a))
		_tex_gray = ImageTexture.create_from_image(gray)


## 텍스처의 독립 RGBA8 복사본을 만든다 (공유 원본은 건드리지 않음). 실패하면 null
static func _safe_copy(src: Texture2D) -> Image:
	if src == null:
		return null
	var raw := src.get_image()
	if raw == null or raw.is_empty():
		return null
	var img := raw.duplicate() as Image
	if img == null or img.is_empty():
		return null
	if img.is_compressed() and img.decompress() != OK:
		return null
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	return img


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


## 툴팁: 어두운 바탕 · 금색 테두리 · 흰 글씨 이름 한 줄
func _make_custom_tooltip(for_text: String) -> Object:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.07, 0.11, 0.92)
	style.border_color = Color(1.0, 0.84, 0.3)
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(8)
	panel.add_theme_stylebox_override("panel", style)
	var label := Label.new()
	label.text = for_text
	label.add_theme_font_size_override("font_size", 16)
	FontService.use_light(label)
	panel.add_child(label)
	return panel


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		accept_event()
		clicked.emit(skill_id)


func _draw() -> void:
	# 검은 판 · 테두리 없이 아이콘만 그린다. 쿨타임은 아이콘 위에 호 · 남은 초
	var icon_rect := Rect2(Vector2((size.x - ICON) / 2.0, 0), Vector2(ICON, ICON))
	var c := icon_rect.get_center()
	var f: Font = ThemeDB.fallback_font
	# 쿨타임 중에는 흑백 아이콘, 준비되면 원래 색
	var tex := _tex_gray if (left > 0.0 and _tex_gray != null) else _tex
	if tex != null:
		draw_texture_rect(tex, icon_rect, false)
	if left > 0.0:
		var t := "%d" % ceili(left)
		draw_string_outline(f, Vector2(0, c.y + 8), t, HORIZONTAL_ALIGNMENT_CENTER, size.x, 22, 4, Color.BLACK)
		draw_string(f, Vector2(0, c.y + 8), t, HORIZONTAL_ALIGNMENT_CENTER, size.x, 22, Color.WHITE)
	var key := key_text()
	if key != "":
		# 단축키: 칸 가운데, 아이콘 바로 아래
		var y := ICON + 13.0
		draw_string_outline(f, Vector2(0, y), key, HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, 3, Color.BLACK)
		draw_string(f, Vector2(0, y), key, HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, Color(1, 1, 1, 0.95))
