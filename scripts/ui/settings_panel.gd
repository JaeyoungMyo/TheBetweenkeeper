# 설정창: 그래픽 · 사운드 · 키보드 · 언어 탭. 메인 메뉴와 메뉴 (P · ESC) 에서 연다. ESC · P · 닫기 버튼으로 닫는다
# 그래픽 = 전체 화면, 사운드 = 배경음 켜기 · 음량, 키보드 = 조작 안내 (읽기 전용), 언어 = 한국어 (다른 언어는 준비 중)
class_name SettingsPanel
extends Control

const TABS := ["그래픽", "사운드", "키보드", "언어"]

## 닫힌 프레임 (같은 프레임에 메뉴가 ESC 입력을 다시 받아 열리지 않도록)
static var closed_by_esc_frame := -1
var closed_frame := -1
signal closed

var _tabs: TabContainer
var _fullscreen: CheckBox
var _bgm_on: CheckBox
var _volume: HSlider
var _volume_label: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.04, 0.08, 0.92)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.offset_left = 240
	column.offset_right = -240
	column.offset_top = 60
	column.offset_bottom = -60
	column.add_theme_constant_override("separation", 12)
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
	var close := Button.new()
	close.text = "닫기 (ESC)"
	close.custom_minimum_size = Vector2(280, 44)
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UiStyle.button(close)
	close.pressed.connect(_close)
	column.add_child(close)
	hide()


func show_panel() -> void:
	_fullscreen.set_pressed_no_signal(SettingsService.fullscreen)
	_bgm_on.set_pressed_no_signal(SettingsService.bgm_on)
	_volume.set_value_no_signal(SettingsService.bgm_volume * 100.0)
	_refresh_volume_label()
	show()
	_tabs.current_tab = 0
	_fullscreen.call_deferred("grab_focus")


func _build_graphics() -> void:
	var page := _page("그래픽")
	_fullscreen = CheckBox.new()
	_fullscreen.text = "전체 화면"
	_fullscreen.toggled.connect(func(on: bool) -> void: SettingsService.set_fullscreen(on))
	page.add_child(_fullscreen)


func _build_sound() -> void:
	var page := _page("사운드")
	_bgm_on = CheckBox.new()
	_bgm_on.text = "배경음악 켜기"
	_bgm_on.toggled.connect(func(on: bool) -> void: SettingsService.set_bgm_on(on))
	page.add_child(_bgm_on)
	var row := HBoxContainer.new()
	var lbl := Label.new()
	lbl.text = "배경음 음량  "
	row.add_child(lbl)
	_volume = HSlider.new()
	_volume.min_value = 0
	_volume.max_value = 100
	_volume.step = 5
	_volume.custom_minimum_size = Vector2(360, 24)
	_volume.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_volume.value_changed.connect(func(v: float) -> void:
		SettingsService.set_bgm_volume(v / 100.0)
		_refresh_volume_label())
	row.add_child(_volume)
	_volume_label = Label.new()
	_volume_label.custom_minimum_size = Vector2(56, 0)
	row.add_child(_volume_label)
	page.add_child(row)


func _build_keyboard() -> void:
	var page := _page("키보드")
	var note := Label.new()
	note.text = "조작 키는 아직 바꿀 수 없다. 현재 조작은 다음과 같다."
	page.add_child(note)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 32)
	for row in PauseMenu.CONTROL_ROWS:
		var a := Label.new()
		a.text = row[0]
		grid.add_child(a)
		var b := Label.new()
		b.text = row[1]
		grid.add_child(b)
	page.add_child(grid)


func _build_language() -> void:
	var page := _page("언어")
	var ko := CheckBox.new()
	ko.text = "한국어 (현재 지원)"
	ko.button_pressed = true
	ko.disabled = true
	page.add_child(ko)
	var en := CheckBox.new()
	en.text = "English (준비 중)"
	en.disabled = true
	page.add_child(en)


func _page(tab_name: String) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.name = tab_name
	box.add_theme_constant_override("separation", 14)
	_tabs.add_child(box)
	return box


func _refresh_volume_label() -> void:
	_volume_label.text = "%d%%" % int(round(_volume.value))


func _close() -> void:
	closed_frame = Engine.get_process_frames()
	closed_by_esc_frame = closed_frame
	hide()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		_close()
		get_viewport().set_input_as_handled()
