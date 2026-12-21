# 튜토리얼 안내 키캡 줄 (TUT-V3-01-P05-R02). 조작이 필요한 대사에서만 보인다. 조작 없는 대사는 숨긴다.
# 키캡 그림은 설정창 키보드와 같은 SettingsVisuals.draw_keycap 을 쓴다. 키 이름은 현재 설정 (SettingsService.keys) 에서 읽는다.
# 이동은 WASD 묶음과 방향키 묶음을 '또는' 으로 잇는다.
class_name TutorialKeycaps
extends Control

const KEY_SIZE := 40.0
const GAP := 6.0
const CAPTION_SIZE := 19
const KEY_FONT_SIZE := 16
const CAPTION_W := 64.0
const OR_W := 52.0

## 현재 그리는 묶음: [{"caption": 글, "groups": [[라벨, ...], [라벨, ...]]}] 는 한 단계 한 묶음
var _caption := ""
var _groups: Array = []  # 묶음 (배열 of 라벨 배열). 묶음 사이는 '또는'
var _font: Font
var _mouse: SettingsVisuals.IconView  # 끌기 안내: 설정창 마우스 그림 재사용 (왼쪽 강조)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0, KEY_SIZE)


## kind: "move" (이동), "space" (줍기), "e" (선반), "" (숨김)
func show_keys(kind: String) -> void:
	visible = kind != ""
	_groups.clear()
	var binds: Dictionary = SettingsService.keys
	match kind:
		"move":
			_caption = "이동"
			var wasd: Array = []
			var arrows: Array = []
			for action in ["move_up", "move_left", "move_down", "move_right"]:
				wasd.append(_key_label(int(binds[action])))
			for action in ["move_up", "move_left", "move_down", "move_right"]:
				for code in KeyBindings.move_keys(binds, action).slice(1):
					arrows.append(_key_label(int(code)))
			_groups = [wasd, arrows]
		"space":
			_caption = "줍기"
			_groups = [[_key_label(int(binds["interact"]))]]
		"e":
			_caption = "선반"
			_groups = [[_key_label(int(binds["open_shelf"]))]]
		"enter":
			_caption = "시간"  # 수면 중 Enter 는 바로 깨운다 (DungeonUi._unhandled_input)
			_groups = [["Enter"]]
		"drag":
			_caption = "끌기"
			_groups = []
	if _mouse == null:
		_mouse = SettingsVisuals.IconView.new("mouse", SettingsVisuals.C_MOVE.lightened(0.45))
		_mouse.highlight = 0
		_mouse.custom_minimum_size = Vector2(KEY_SIZE, KEY_SIZE)
		_mouse.size = Vector2(KEY_SIZE, KEY_SIZE)
		add_child(_mouse)
	_mouse.visible = kind == "drag"
	queue_redraw()


static func _key_label(code: int) -> String:
	if KeyBindings.ARROW_SYMBOLS.has(code):
		return str(KeyBindings.ARROW_SYMBOLS[code])
	return KeyBindings.key_name(code)


func _draw() -> void:
	if _groups.is_empty():
		if _mouse != null and _mouse.visible:
			var y0 := KEY_SIZE * 0.5 + CAPTION_SIZE * 0.36
			draw_string(get_theme_default_font(), Vector2(0, y0), _caption, HORIZONTAL_ALIGNMENT_LEFT, -1, CAPTION_SIZE, SettingsVisuals.C_MOVE.lightened(0.45))
			_mouse.position = Vector2(CAPTION_W, 0)
		return
	_font = get_theme_default_font()
	var y := KEY_SIZE * 0.5 + CAPTION_SIZE * 0.36
	draw_string(_font, Vector2(0, y), _caption, HORIZONTAL_ALIGNMENT_LEFT, -1, CAPTION_SIZE, SettingsVisuals.C_MOVE.lightened(0.45))
	var x := CAPTION_W
	var bg := SettingsVisuals.C_MOVE.darkened(0.55)
	var line := SettingsVisuals.C_MOVE
	var text_color := SettingsVisuals.C_MOVE.lightened(0.45)
	for gi in _groups.size():
		if gi > 0:
			draw_string(_font, Vector2(x + 4, y), "또는", HORIZONTAL_ALIGNMENT_LEFT, -1, CAPTION_SIZE, SettingsVisuals.C_UI)
			x += OR_W
		for label in _groups[gi]:
			var rect := Rect2(x, 0, KEY_SIZE, KEY_SIZE)
			SettingsVisuals.draw_keycap(self, _font, rect, str(label), bg, line, text_color, KEY_FONT_SIZE)
			x += KEY_SIZE + GAP
