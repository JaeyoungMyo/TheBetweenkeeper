# 설정창: 그래픽 · 사운드 · 키보드 · 언어 탭. 메인 메뉴와 메뉴 (P · ESC) 에서 연다.
# 바꾼 값은 사본 (_draft) 에만 담기고, "적용" 을 눌러야 반영 · 저장된다. "취소" · ESC 는 사본을 버린다 (SET-08)
# "기본값으로" 는 사본을 기본값으로 바꾼다 (적용해야 저장, SET-09)
class_name SettingsPanel
extends Control

const TABS := ["그래픽", "사운드", "키보드", "언어"]

## 닫힌 프레임 (같은 프레임에 메뉴가 ESC 입력을 다시 받아 열리지 않도록)
static var closed_by_esc_frame := -1
var closed_frame := -1
signal closed

## 편집 중인 값 (SettingsService.values() 사본)
var _draft: Dictionary = {}
## 키 입력을 기다리는 동작 ("" 이면 아님)
var _capturing := ""

var _tabs: TabContainer
var _fullscreen: CheckBox
var _window_size: OptionButton
var _vsync: CheckBox
var _fps: OptionButton
var _sliders := {}
var _slider_labels := {}
var _key_buttons := {}
var _key_message: Label
var _language: OptionButton
var _status: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.04, 0.08, 0.97)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.offset_left = 200
	column.offset_right = -200
	column.offset_top = 40
	column.offset_bottom = -40
	column.add_theme_constant_override("separation", 10)
	add_child(column)
	var title := Label.new()
	title.text = "설정"
	title.add_theme_font_size_override("font_size", 34)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_tabs)
	_build_graphics()
	_build_sound()
	_build_keyboard()
	_build_language()
	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_status)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	column.add_child(row)
	row.add_child(_bottom_button("기본값으로", reset_defaults))
	row.add_child(_bottom_button("취소 (ESC)", cancel))
	row.add_child(_bottom_button("적용", apply))
	hide()


func show_panel() -> void:
	# 열 때마다 화면 전체로 맞춘다 (부모가 Control 이면 크기 0 으로 남는 경우를 막는다)
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = get_viewport_rect().size
	z_index = 50
	_draft = SettingsService.values()
	_capturing = ""
	_status.text = ""
	_key_message.text = ""
	_refresh()
	show()
	_tabs.current_tab = 0
	_fullscreen.call_deferred("grab_focus")


## 편집 중인 값 (테스트 · 확인용)
func draft() -> Dictionary:
	return _draft


func set_draft_value(key: String, value: Variant) -> void:
	_draft[key] = value
	_status.text = ""
	_refresh()


func reset_defaults() -> void:
	_draft = SettingsService.defaults()
	_capturing = ""
	_key_message.text = ""
	_status.text = ""
	_refresh()


func apply() -> void:
	SettingsService.apply_values(_draft)
	_draft = SettingsService.values()
	_refresh()
	_status.text = tr("적용함")


func cancel() -> void:
	_draft = {}
	_capturing = ""
	_close()


## 키 재지정: action 에 key 를 정한다 (겹치면 교환, 고정 키 거부)
func rebind(action: String, key: int) -> Dictionary:
	var r := KeyBindings.rebind(_draft["keys"], action, key)
	if r["ok"]:
		_draft["keys"] = r["binds"]
		_key_message.text = "" if r["swapped"] == "" else tr("%s 와 키를 바꿨다") % tr(KeyBindings.LABELS[r["swapped"]])
	else:
		_key_message.text = tr("그 키는 고정 키라 쓸 수 없다")
	_status.text = ""
	_refresh()
	return r


func _build_graphics() -> void:
	var page := _page("그래픽")
	_fullscreen = CheckBox.new()
	_fullscreen.text = "전체 화면"
	_fullscreen.toggled.connect(func(on: bool) -> void: set_draft_value("fullscreen", on))
	page.add_child(_fullscreen)
	_window_size = OptionButton.new()
	for s in SettingsService.WINDOW_SIZES:
		_window_size.add_item("%d x %d" % [s.x, s.y])
	_window_size.item_selected.connect(func(i: int) -> void: set_draft_value("window_size", i))
	page.add_child(_labeled("창 크기", _window_size))
	_vsync = CheckBox.new()
	_vsync.text = "수직 동기화 (VSync)"
	_vsync.toggled.connect(func(on: bool) -> void: set_draft_value("vsync", on))
	page.add_child(_vsync)
	_fps = OptionButton.new()
	for f in SettingsService.FPS_CHOICES:
		_fps.add_item(str(f))
	_fps.item_selected.connect(func(i: int) -> void: set_draft_value("max_fps", SettingsService.FPS_CHOICES[i]))
	page.add_child(_labeled("최대 FPS", _fps))


func _build_sound() -> void:
	var page := _page("사운드")
	for pair in [["master_volume", "전체 음량"], ["bgm_volume", "배경음 음량"], ["sfx_volume", "효과음 음량"]]:
		var key: String = pair[0]
		var slider := HSlider.new()
		slider.min_value = 0
		slider.max_value = 100
		slider.step = 5
		slider.custom_minimum_size = Vector2(360, 24)
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.value_changed.connect(func(v: float) -> void: set_draft_value(key, v / 100.0))
		_sliders[key] = slider
		var row := _labeled(pair[1], slider)
		var pct := Label.new()
		pct.custom_minimum_size = Vector2(56, 0)
		row.add_child(pct)
		_slider_labels[key] = pct
		page.add_child(row)
	var note := Label.new()
	note.text = "효과음: 긴급 요청 사이렌 · 실패 (아이템 쏟아짐) 소리"
	note.add_theme_font_size_override("font_size", 15)
	page.add_child(note)


func _build_keyboard() -> void:
	var page := _page("키보드")
	var note := Label.new()
	note.text = "바꿀 동작을 고르고 새 키를 누른다. 다른 동작이 쓰던 키면 서로 바뀐다."
	note.add_theme_font_size_override("font_size", 15)
	page.add_child(note)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 32)
	scroll.add_child(grid)
	for action in KeyBindings.DEFAULTS:
		var l := Label.new()
		l.text = KeyBindings.LABELS[action]
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(l)
		var b := Button.new()
		b.custom_minimum_size = Vector2(200, 32)
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		b.pressed.connect(func() -> void: _start_capture(action))
		grid.add_child(b)
		_key_buttons[action] = b
	var fixed_title := Label.new()
	fixed_title.text = "바꿀 수 없는 키"
	fixed_title.add_theme_color_override("font_color", Color(0.75, 0.72, 0.82))
	grid.add_child(fixed_title)
	grid.add_child(Control.new())
	for row in KeyBindings.FIXED_ROWS:
		var a := Label.new()
		a.text = row[0]
		a.add_theme_color_override("font_color", Color(0.75, 0.72, 0.82))
		grid.add_child(a)
		var k := Label.new()
		k.text = row[1]
		k.add_theme_color_override("font_color", Color(0.75, 0.72, 0.82))
		grid.add_child(k)
	_key_message = Label.new()
	_key_message.add_theme_color_override("font_color", Color(1, 0.85, 0.5))
	page.add_child(_key_message)


func _build_language() -> void:
	var page := _page("언어")
	_language = OptionButton.new()
	_language.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	for code in SettingsService.LANGUAGES:
		_language.add_item(UiText.LANGUAGE_NAMES[code])
	_language.item_selected.connect(func(i: int) -> void: set_draft_value("language", SettingsService.LANGUAGES[i]))
	page.add_child(_labeled("표시 언어", _language))
	var note := Label.new()
	note.text = "메뉴 · 설정 · 조작 안내만 번역됨. 나머지는 한국어로 표시"
	note.add_theme_font_size_override("font_size", 15)
	page.add_child(note)


func _refresh() -> void:
	if _draft.is_empty():
		return
	_fullscreen.set_pressed_no_signal(_draft["fullscreen"])
	_window_size.select(int(_draft["window_size"]))
	_window_size.disabled = bool(_draft["fullscreen"])
	_vsync.set_pressed_no_signal(_draft["vsync"])
	_fps.select(SettingsService.FPS_CHOICES.find(int(_draft["max_fps"])))
	for key in _sliders:
		_sliders[key].set_value_no_signal(float(_draft[key]) * 100.0)
		_slider_labels[key].text = "%d%%" % int(round(float(_draft[key]) * 100.0))
	for action in _key_buttons:
		var b: Button = _key_buttons[action]
		b.text = tr("키를 누르세요 (ESC 취소)") if action == _capturing else KeyBindings.key_name(int(_draft["keys"][action]))
	_language.select(SettingsService.LANGUAGES.find(_draft["language"]))
	for i in TABS.size():
		_tabs.set_tab_title(i, tr(TABS[i]))


func _start_capture(action: String) -> void:
	_capturing = action
	_key_message.text = ""
	_refresh()


func _page(tab_name: String) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.name = tab_name
	box.add_theme_constant_override("separation", 14)
	_tabs.add_child(box)
	return box


func _labeled(text: String, control: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	var l := Label.new()
	l.text = text
	l.custom_minimum_size = Vector2(180, 0)
	row.add_child(l)
	row.add_child(control)
	return row


func _bottom_button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(200, 44)
	UiStyle.button(b)
	b.pressed.connect(action)
	return b


func _close() -> void:
	closed_frame = Engine.get_process_frames()
	closed_by_esc_frame = closed_frame
	hide()
	closed.emit()


func _input(event: InputEvent) -> void:
	# 키 입력 대기 중이면 다음 키를 그 동작에 정한다 (ESC 는 대기만 취소)
	if not visible or _capturing == "":
		return
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	get_viewport().set_input_as_handled()
	var key: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	var action := _capturing
	_capturing = ""
	if key == KEY_ESCAPE:
		_refresh()
		return
	rebind(action, key)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		cancel()
		get_viewport().set_input_as_handled()
