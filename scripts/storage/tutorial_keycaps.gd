# 튜토리얼 안내 키캡 줄 (TUT-V3-01-P05-R01 샘플). 조작을 안내하는 단계에서만 보인다.
# 키캡 그림은 설정창 키보드와 같은 SettingsVisuals.draw_keycap 을 쓰고, 키 이름은 현재 설정 (SettingsService.keys) 에서 읽는다.
class_name TutorialKeycaps
extends Control

const KEY_SIZE := 40.0
const GAP := 6.0
const CAPTION_SIZE := 19
const KEY_FONT_SIZE := 16
const CAPTION_W := 64.0

var _caption := ""
var _labels: Array[String] = []
var _font: Font


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0, KEY_SIZE)


## 이동 키 (주 키 + 방향키) 를 보여 준다. 설정이 바뀌면 현재 설정값을 따른다
func show_move_keys() -> void:
	_caption = "이동"
	_labels.clear()
	var binds: Dictionary = SettingsService.keys
	var actions := ["move_up", "move_left", "move_down", "move_right"]
	# 순서: 주 키 W A S D 를 먼저, 방향키 ↑ ← ↓ → 를 그 뒤에 (action 순서 그대로)
	for action in actions:
		_labels.append(_key_label(int(binds[action])))
	for action in actions:
		for code in KeyBindings.move_keys(binds, action).slice(1):
			_labels.append(_key_label(int(code)))
	queue_redraw()


static func _key_label(code: int) -> String:
	if KeyBindings.ARROW_SYMBOLS.has(code):
		return str(KeyBindings.ARROW_SYMBOLS[code])
	return KeyBindings.key_name(code)


func _draw() -> void:
	_font = get_theme_default_font()
	var y := KEY_SIZE * 0.5 + CAPTION_SIZE * 0.36
	draw_string(_font, Vector2(0, y), _caption, HORIZONTAL_ALIGNMENT_LEFT, -1, CAPTION_SIZE, SettingsVisuals.C_MOVE.lightened(0.45))
	var x := CAPTION_W
	var bg := SettingsVisuals.C_MOVE.darkened(0.55)
	var line := SettingsVisuals.C_MOVE
	var text_color := SettingsVisuals.C_MOVE.lightened(0.45)
	for label in _labels:
		var rect := Rect2(x, 0, KEY_SIZE, KEY_SIZE)
		SettingsVisuals.draw_keycap(self, _font, rect, label, bg, line, text_color, KEY_FONT_SIZE)
		x += KEY_SIZE + GAP
