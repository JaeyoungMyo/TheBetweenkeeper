# 설정창 그림: 벡터 도형 아이콘 · 키보드 키캡 배열 · 마우스 그림.
# 기존 자산으로 대신할 수 없는 것만 그린다 (지시서 R01 § 2 · 5). 신규 일러스트는 만들지 않는다.
# 키 역할 (이동 · 행동 · 스킬 · 메뉴 · UI) 은 실제 KeyBindings 기본값에서 계산한다. 시안의 키 배치를 그대로 믿지 않는다.
class_name SettingsVisuals
extends RefCounted

const C_MOVE := Color(0.60, 0.52, 1.0)
const C_ACTION := Color(0.98, 0.80, 0.36)
const C_SKILL := Color(1.0, 0.64, 0.38)
const C_MENU := Color(0.42, 0.84, 0.66)
const C_UI := Color(0.70, 0.72, 0.84)
const C_UNUSED := Color(0.36, 0.32, 0.46)
const C_KEY_BG := Color(0.12, 0.09, 0.18)
const C_KEY_LINE := Color(0.30, 0.25, 0.42)
const C_TEXT := Color(0.92, 0.86, 1.0)
const C_GOLD := Color(1.0, 0.86, 0.50)
const C_MOUSE := Color(0.82, 0.76, 0.98)

## 키 배열 (1 단위 = 40px, 키 간격 4px). 실제 입력과 연결되는 키는 code 로 찾는다.
## 행 y 번호, x 시작 (단위), w 너비 (단위). 이름 없는 빈 키는 code 0.
const KEYS := [
	{"label": "Esc", "code": KEY_ESCAPE, "x": 0.0, "y": 0, "w": 1.0},
	{"label": "F1", "code": KEY_F1, "x": 2.0, "y": 0, "w": 1.0},
	{"label": "F2", "code": KEY_F2, "x": 3.0, "y": 0, "w": 1.0},
	{"label": "F3", "code": KEY_F3, "x": 4.0, "y": 0, "w": 1.0},
	{"label": "F4", "code": KEY_F4, "x": 5.0, "y": 0, "w": 1.0},
	{"label": "`", "code": KEY_QUOTELEFT, "x": 0.0, "y": 1, "w": 1.0},
	{"label": "1", "code": KEY_1, "x": 1.0, "y": 1, "w": 1.0},
	{"label": "2", "code": KEY_2, "x": 2.0, "y": 1, "w": 1.0},
	{"label": "3", "code": KEY_3, "x": 3.0, "y": 1, "w": 1.0},
	{"label": "4", "code": KEY_4, "x": 4.0, "y": 1, "w": 1.0},
	{"label": "5", "code": KEY_5, "x": 5.0, "y": 1, "w": 1.0},
	{"label": "6", "code": KEY_6, "x": 6.0, "y": 1, "w": 1.0},
	{"label": "Tab", "code": KEY_TAB, "x": 0.0, "y": 2, "w": 1.5},
	{"label": "Q", "code": KEY_Q, "x": 1.5, "y": 2, "w": 1.0},
	{"label": "W", "code": KEY_W, "x": 2.5, "y": 2, "w": 1.0},
	{"label": "E", "code": KEY_E, "x": 3.5, "y": 2, "w": 1.0},
	{"label": "R", "code": KEY_R, "x": 4.5, "y": 2, "w": 1.0},
	{"label": "T", "code": KEY_T, "x": 5.5, "y": 2, "w": 1.0},
	{"label": "Caps", "code": KEY_CAPSLOCK, "x": 0.0, "y": 3, "w": 1.75},
	{"label": "A", "code": KEY_A, "x": 1.75, "y": 3, "w": 1.0},
	{"label": "S", "code": KEY_S, "x": 2.75, "y": 3, "w": 1.0},
	{"label": "D", "code": KEY_D, "x": 3.75, "y": 3, "w": 1.0},
	{"label": "F", "code": KEY_F, "x": 4.75, "y": 3, "w": 1.0},
	{"label": "G", "code": KEY_G, "x": 5.75, "y": 3, "w": 1.0},
	{"label": "Enter", "code": KEY_ENTER, "x": 11.0, "y": 3, "w": 2.25},
	{"label": "Shift", "code": KEY_SHIFT, "x": 0.0, "y": 4, "w": 2.25},
	{"label": "Z", "code": KEY_Z, "x": 2.25, "y": 4, "w": 1.0},
	{"label": "X", "code": KEY_X, "x": 3.25, "y": 4, "w": 1.0},
	{"label": "C", "code": KEY_C, "x": 4.25, "y": 4, "w": 1.0},
	{"label": "V", "code": KEY_V, "x": 5.25, "y": 4, "w": 1.0},
	{"label": "↑", "code": KEY_UP, "x": 12.25, "y": 4, "w": 1.0},
	{"label": "Ctrl", "code": KEY_CTRL, "x": 0.0, "y": 5, "w": 1.25},
	{"label": "Space", "code": KEY_SPACE, "x": 2.0, "y": 5, "w": 6.0},
	{"label": "←", "code": KEY_LEFT, "x": 11.25, "y": 5, "w": 1.0},
	{"label": "↓", "code": KEY_DOWN, "x": 12.25, "y": 5, "w": 1.0},
	{"label": "→", "code": KEY_RIGHT, "x": 13.25, "y": 5, "w": 1.0},
]
const UNIT := 40.0
const KEY_H := 36.0


## 키 하나의 역할 (실제 기본 입력 기준). 역할이 없으면 "" (미사용)
static func key_role(code: int, binds: Dictionary) -> String:
	if code == 0:
		return ""
	if KeyBindings.WASD_KEYS.has(code) or KeyBindings.ARROW_KEYS.has(code):
		return "move"
	for action in binds:
		if int(binds[action]) == code:
			if ["move_up", "move_down", "move_left", "move_right"].has(action):
				return "move"
			if ["interact", "open_shelf", "dash"].has(action):
				return "action"
			if ["find_same", "auto_pick", "auto_sort", "time_stop"].has(action):
				return "skill"
	if [KEY_ESCAPE, KEY_R, KEY_ENTER, KEY_KP_ENTER].has(code):
		return "menu"
	if code == KEY_TAB:
		return "ui"
	return ""


static func role_color(role: String) -> Color:
	match role:
		"move":
			return C_MOVE
		"action":
			return C_ACTION
		"skill":
			return C_SKILL
		"menu":
			return C_MENU
		"ui":
			return C_UI
	return C_UNUSED


## 키 목록 (배열 그림과 범례 · 테스트 공용). 역할은 binds 기준
static func key_roles(binds: Dictionary) -> Array:
	var out := []
	for k in KEYS:
		out.append({"label": k["label"], "code": k["code"], "role": key_role(int(k["code"]), binds)})
	return out


## 벡터 아이콘 (Control). kind: gear · monitor · headphones · keyboard · mouse · info · play · reset · x · check · arrow
class IconView extends Control:
	var kind := "gear"
	var color := Color(1, 0.86, 0.5)
	var accent := Color(0.2, 0.15, 0.3)
	var highlight := -1  # 마우스: 0 왼쪽, 1 오른쪽 강조 (-1 없음)

	func _init(k: String = "gear", c: Color = Color(1, 0.86, 0.5)) -> void:
		kind = k
		color = c
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var c := r.get_center()
		var s := minf(size.x, size.y)
		match kind:
			"gear":
				for i in 8:
					var d := Vector2.RIGHT.rotated(i * TAU / 8.0)
					draw_line(c + d * s * 0.34, c + d * s * 0.5, color, s * 0.16)
				draw_circle(c, s * 0.36, color)
				draw_circle(c, s * 0.16, accent)
			"monitor":
				draw_rect(Rect2(r.position.x + s * 0.05, r.position.y + s * 0.08, size.x - s * 0.1, size.y * 0.62), color, false, s * 0.08)
				draw_rect(Rect2(r.position.x + s * 0.18, r.position.y + s * 0.2, size.x - s * 0.36, size.y * 0.42), accent, true)
				draw_line(Vector2(c.x, r.position.y + size.y * 0.7), Vector2(c.x, r.position.y + size.y * 0.86), color, s * 0.08)
				draw_line(Vector2(c.x - s * 0.22, r.position.y + size.y * 0.9), Vector2(c.x + s * 0.22, r.position.y + size.y * 0.9), color, s * 0.08)
			"headphones":
				draw_arc(c + Vector2(0, s * 0.05), s * 0.36, PI, TAU, 24, color, s * 0.08)
				draw_rect(Rect2(c.x - s * 0.44, c.y + s * 0.0, s * 0.16, s * 0.34), color, true)
				draw_rect(Rect2(c.x + s * 0.28, c.y + s * 0.0, s * 0.16, s * 0.34), color, true)
			"keyboard":
				draw_rect(Rect2(r.position.x + 2, r.position.y + size.y * 0.2, size.x - 4, size.y * 0.6), color, false, s * 0.07)
				for row in 3:
					for col in 6:
						var kx := r.position.x + s * 0.12 + col * s * 0.15
						var ky := r.position.y + size.y * 0.3 + row * size.y * 0.17
						draw_rect(Rect2(kx, ky, s * 0.1, size.y * 0.1), color, true)
			"mouse":
				var body := Rect2(c.x - s * 0.3, r.position.y + s * 0.06, s * 0.6, size.y - s * 0.12)
				draw_rect(body, accent, true)
				draw_rect(body, color, false, s * 0.05)
				draw_line(Vector2(c.x, body.position.y), Vector2(c.x, body.position.y + body.size.y * 0.45), color, s * 0.04)
				if highlight == 0:
					draw_rect(Rect2(body.position.x + s * 0.04, body.position.y + s * 0.04, s * 0.22, body.size.y * 0.42), C_GOLD, true)
				elif highlight == 1:
					draw_rect(Rect2(body.position.x + s * 0.34, body.position.y + s * 0.04, s * 0.22, body.size.y * 0.42), C_GOLD, true)
			"info":
				draw_arc(c, s * 0.46, 0, TAU, 32, color, s * 0.07)
				draw_rect(Rect2(c.x - s * 0.05, c.y - s * 0.3, s * 0.1, s * 0.36), color, true)
				draw_rect(Rect2(c.x - s * 0.05, c.y + s * 0.14, s * 0.1, s * 0.1), color, true)
			"play":
				draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.2, -s * 0.28), c + Vector2(-s * 0.2, s * 0.28), c + Vector2(s * 0.3, 0)]), color)
			"reset":
				draw_arc(c, s * 0.34, -PI * 0.1, PI * 1.25, 28, color, s * 0.1)
				draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.46, -s * 0.2), c + Vector2(-s * 0.1, -s * 0.36), c + Vector2(-s * 0.18, -s * 0.02)]), color)
			"x":
				draw_line(c + Vector2(-s * 0.3, -s * 0.3), c + Vector2(s * 0.3, s * 0.3), color, s * 0.12)
				draw_line(c + Vector2(s * 0.3, -s * 0.3), c + Vector2(-s * 0.3, s * 0.3), color, s * 0.12)
			"check":
				draw_polyline(PackedVector2Array([c + Vector2(-s * 0.36, 0), c + Vector2(-s * 0.08, s * 0.3), c + Vector2(s * 0.4, -s * 0.3)]), color, s * 0.12)
			"arrow":
				draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.22, -s * 0.32), c + Vector2(-s * 0.22, s * 0.32), c + Vector2(s * 0.3, 0)]), color)
			_:
				pass


## 키보드 배열 (Control). 키마다 역할 색 · 미사용은 흐린 글자
class KeyboardView extends Control:
	var binds: Dictionary = {}
	var font: Font

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(14.25 * UNIT, 6 * UNIT)

	func _draw() -> void:
		font = get_theme_default_font()
		for k in SettingsVisuals.KEYS:
			var code := int(k["code"])
			var role := SettingsVisuals.key_role(code, binds)
			var rect := Rect2(float(k["x"]) * UNIT, int(k["y"]) * UNIT, float(k["w"]) * UNIT - 4, KEY_H)
			var used := role != ""
			var bg := SettingsVisuals.C_KEY_BG
			var line := SettingsVisuals.C_KEY_LINE
			var text_color := SettingsVisuals.C_UNUSED
			if used:
				var col := SettingsVisuals.role_color(role)
				bg = col.darkened(0.55)
				line = col
				text_color = col.lightened(0.45)
			SettingsVisuals.draw_keycap(self, font, rect, str(k["label"]), bg, line, text_color, 15)


## 키캡 한 개 그림 (설정창 키보드와 튜토리얼 안내 키캡이 같이 쓴다). rect 는 키 영역, 글자는 가운데 맞춤
static func draw_keycap(ci: CanvasItem, font: Font, rect: Rect2, label: String, bg: Color, line: Color, text_color: Color, fs: int) -> void:
	ci.draw_rect(rect, bg, true)
	ci.draw_rect(rect, line, false, 2.0)
	var tw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
	var pos := Vector2(rect.position.x + (rect.size.x - tw) * 0.5, rect.position.y + rect.size.y * 0.5 + fs * 0.36)
	ci.draw_string(font, pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, text_color)
