# 설정창: 그래픽 · 사운드 · 키보드 · 언어 탭. 메인 메뉴와 메뉴 (P · ESC) 에서 연다.
# 바꾼 값은 사본 (_draft) 에만 담기고, "적용" 을 눌러야 반영 · 저장된다 (SET-08)
# 적용하지 않은 변경이 있으면 표시하고, 그 상태로 닫으면 "적용 후 닫기 / 버리고 닫기 / 돌아가기" 를 묻는다 (v3, UX 높음 1)
# 탭 전환: 마우스 · Ctrl+Tab · Ctrl+Shift+Tab. 탭을 바꾸면 그 탭의 첫 항목에 포커스 (v3, UX 높음 2 · 3)
class_name SettingsPanel
extends Control

const TABS := ["그래픽", "사운드", "키보드", "언어"]
const DIM := Color(0.75, 0.72, 0.82)
const WARN := Color(1, 0.8, 0.45)
const TEXT := Color(1, 0.95, 0.85)
const OK_COLOR := Color(0.6, 0.95, 0.65)

## 닫힌 프레임 (같은 프레임에 메뉴가 ESC 입력을 다시 받아 열리지 않도록)
static var closed_by_esc_frame := -1
var closed_frame := -1
signal closed

## 편집 중인 값 (SettingsService.values() 사본)
var _draft: Dictionary = {}
## 키 입력을 기다리는 동작 ("" 이면 아님)

var _tabs: TabContainer
var _fullscreen: CheckBox
var _window_size: OptionButton
var _vsync: CheckBox
var _fps: OptionButton
var _sliders := {}
var _slider_labels := {}
var _language: OptionButton
var _key_values := {}  # 키 보기 전용 글자 (동작 → Label)
var _status: Label
var _buttons_row: HBoxContainer
var _confirm_row: HBoxContainer
var _apply_button: Button
var _confirm_first: Button
var _dirty_dot: TextureRect

## 설정창 그림 (art/ui/settings, 시트에서 잘라 화면 크기로 줄인 것)
const ART := "res://art/ui/settings/"
const TAB_ICONS := ["icon_graphics", "icon_sound", "icon_keyboard", "icon_language"]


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
	column.offset_left = 180
	column.offset_right = -180
	column.offset_top = 28
	column.offset_bottom = -28
	column.add_theme_constant_override("separation", 10)
	add_child(column)
	var title := Label.new()
	title.text = "설정"
	title.add_theme_font_size_override("font_size", 34)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var hint := Label.new()
	hint.text = "Ctrl+Tab: 다음 탭 · Tab: 다음 항목 · ESC: 닫기"
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(hint)
	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tabs.tab_changed.connect(_on_tab_changed)
	column.add_child(_tabs)
	_build_graphics()
	_build_sound()
	_build_keyboard()
	_build_language()
	# 상태 줄: (미적용 점) + 문구
	var status_row := HBoxContainer.new()
	status_row.alignment = BoxContainer.ALIGNMENT_CENTER
	status_row.custom_minimum_size = Vector2(0, 26)
	status_row.add_theme_constant_override("separation", 8)
	column.add_child(status_row)
	_dirty_dot = TextureRect.new()
	_dirty_dot.texture = load(ART + "dirty_dot.png")
	_dirty_dot.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_dirty_dot.visible = false
	status_row.add_child(_dirty_dot)
	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_row.add_child(_status)
	_buttons_row = _row_of_buttons(column)
	# 왼쪽: 기본값 (되돌리기), 오른쪽: 취소 · 적용 (주 버튼은 맨 오른쪽). 가운데는 비워 둔다
	_buttons_row.add_child(_bottom_button("기본값으로", reset_defaults))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_buttons_row.add_child(gap)
	_buttons_row.add_child(_bottom_button("취소 (ESC)", request_close))
	_apply_button = _bottom_button("적용", apply)
	_apply_button.add_theme_color_override("font_color", Color(1, 0.85, 0.35))  # 주 버튼 (UI C1)
	_buttons_row.add_child(_apply_button)
	# 닫기 확인 (적용하지 않은 변경이 있을 때만 보인다)
	_confirm_row = _row_of_buttons(column)
	_confirm_first = _bottom_button("적용 후 닫기", func() -> void:
		apply()
		_close())
	_confirm_row.add_child(_confirm_first)
	_confirm_row.add_child(_bottom_button("버리고 닫기", func() -> void: discard_and_close()))
	_confirm_row.add_child(_bottom_button("돌아가기", func() -> void: _hide_confirm()))
	_confirm_row.visible = false
	_skin()
	hide()


func show_panel() -> void:
	# 열 때마다 화면 전체로 맞춘다 (부모가 Control 이면 크기 0 으로 남는 경우를 막는다)
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = get_viewport_rect().size
	z_index = 50
	_draft = SettingsService.values()
	_confirm_row.visible = false
	_buttons_row.visible = true
	_set_status("", Color.WHITE)
	_refresh()
	show()
	_tabs.current_tab = 0
	_focus_tab(0)


## 편집 중인 값 (테스트 · 확인용)
func draft() -> Dictionary:
	return _draft


## 적용하지 않은 변경이 있는가
func is_dirty() -> bool:
	return not _draft.is_empty() and _draft != SettingsService.values()


func confirm_visible() -> bool:
	return _confirm_row.visible


func set_draft_value(key: String, value: Variant) -> void:
	_draft[key] = value
	_set_status("", Color.WHITE)
	_refresh()


func reset_defaults() -> void:
	_draft = SettingsService.defaults()
	_set_status("", Color.WHITE)
	_refresh()


func apply() -> void:
	SettingsService.apply_values(_draft)
	_draft = SettingsService.values()
	_refresh()
	_set_status(tr("적용함"), OK_COLOR)


## 취소 · ESC: 변경이 없으면 바로 닫고, 있으면 확인을 묻는다
func request_close() -> void:
	if is_dirty():
		_buttons_row.visible = false
		_confirm_row.visible = true
		_set_status(tr("적용하지 않은 변경이 있어요. 어떻게 할까요?"), WARN)
		_confirm_first.call_deferred("grab_focus")
		return
	discard_and_close()


func discard_and_close() -> void:
	_draft = {}
	_close()


## 확인 없이 버리고 닫는다 (테스트 · 외부 호출용)
func cancel() -> void:
	discard_and_close()


func _hide_confirm() -> void:
	_confirm_row.visible = false
	_buttons_row.visible = true
	_set_status("", Color.WHITE)
	_refresh()
	_focus_tab(_tabs.current_tab)


func next_tab(step: int) -> void:
	_tabs.current_tab = posmod(_tabs.current_tab + step, TABS.size())


func _on_tab_changed(i: int) -> void:
	if visible:
		_focus_tab(i)


## 탭의 첫 항목에 포커스 (UX 높음 3)
func _focus_tab(i: int) -> void:
	if _language == null:
		return  # 만드는 중 (탭이 추가될 때도 tab_changed 가 온다)
	var first: Control = [_fullscreen, _sliders["master_volume"], _tabs, _language][i]
	first.call_deferred("grab_focus")


func focused_tab_first() -> Control:
	return [_fullscreen, _sliders["master_volume"], _tabs, _language][_tabs.current_tab]


func current_tab() -> int:
	return _tabs.current_tab


func _build_graphics() -> void:
	var grid := _form(_page("그래픽"))
	_fullscreen = CheckBox.new()
	_fullscreen.toggled.connect(func(on: bool) -> void: set_draft_value("fullscreen", on))
	_add_row(grid, "전체 화면", _fullscreen)
	_window_size = OptionButton.new()
	for s in SettingsService.WINDOW_SIZES:
		_window_size.add_item("%d x %d" % [s.x, s.y])
	_window_size.item_selected.connect(func(i: int) -> void: set_draft_value("window_size", i))
	_add_row(grid, "창 크기", _window_size)
	_vsync = CheckBox.new()
	_vsync.toggled.connect(func(on: bool) -> void: set_draft_value("vsync", on))
	_add_row(grid, "수직 동기화 (VSync)", _vsync)
	_fps = OptionButton.new()
	for f in SettingsService.FPS_CHOICES:
		_fps.add_item(str(f))
	_fps.item_selected.connect(func(i: int) -> void: set_draft_value("max_fps", SettingsService.FPS_CHOICES[i]))
	_add_row(grid, "최대 FPS", _fps)


func _build_sound() -> void:
	var page := _page("사운드")
	var grid := _form(page)
	for pair in [["master_volume", "전체 음량"], ["bgm_volume", "배경음 음량"], ["sfx_volume", "효과음 음량"]]:
		var key: String = pair[0]
		var box := HBoxContainer.new()
		box.add_theme_constant_override("separation", 12)
		var slider := HSlider.new()
		slider.min_value = 0
		slider.max_value = 100
		slider.step = 5
		slider.custom_minimum_size = Vector2(420, 24)
		slider.value_changed.connect(func(v: float) -> void: set_draft_value(key, v / 100.0))
		_sliders[key] = slider
		box.add_child(slider)
		var pct := Label.new()
		pct.custom_minimum_size = Vector2(56, 0)
		box.add_child(pct)
		_slider_labels[key] = pct
		_add_row(grid, pair[1], box)
	page.add_child(_note("효과음: 긴급 요청 사이렌 · 실패 (아이템 쏟아짐) 소리"))


## 키보드 탭: 묶음 제목 + 한 줄씩 (이름 왼쪽, 키캡 오른쪽). 줄이 넘치면 목록 영역에서 스크롤.
## 이동은 W A S D 를 한 줄에 묶는다. 키는 바꿀 수 없어 글자만 보여 준다 (개발용 메뉴 F1 은 넣지 않음).
const KEY_GROUPS := [
	{"title": "이동 · 행동", "rows": [
		{"name": "이동", "actions": ["move_up", "move_left", "move_down", "move_right"]},
		{"name": "줍기", "actions": ["interact"]},
		{"name": "보자기 창 열기 · 닫기", "actions": ["open_shelf"]},
	]},
	{"title": "스킬", "rows": [
		{"name": "대시", "actions": ["dash"]},
		{"name": "같은 아이템 찾기", "actions": ["find_same"]},
		{"name": "자동 줍기", "actions": ["auto_pick"]},
		{"name": "자동 정리", "actions": ["auto_sort"]},
		{"name": "스킬 (예정)", "fixed": "4"},
	]},
	{"title": "메뉴 · 기타", "rows": [
		{"name": "메뉴", "fixed": "ESC"},
		{"name": "리롤", "fixed": "R"},
		{"name": "넘기기 · 구매", "fixed": "Enter"},
	]},
]


func _build_keyboard() -> void:
	var page := _page("키보드")
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	# 스크롤바: 그림을 원본 비율대로 줄여 가로 24px 로 쓴다 (찌그러뜨리지 않음)
	var vb := scroll.get_v_scroll_bar()
	# 폭을 그림 폭과 맞춘다. 안 맞추면 기본 폭 (약 8px) 에 눌려 찌그러진다
	vb.custom_minimum_size.x = 24
	# 트랙: 그림 전체 (위 · 아래 화살표 포함). 위 아래 화살표 부분은 늘리지 않고 가운데만 늘린다
	var track := _proportional_tex(ART + "scrollbar_vertical.png", 24)
	var track_box := StyleBoxTexture.new()
	track_box.texture = track
	track_box.texture_margin_top = 22
	track_box.texture_margin_bottom = 22
	vb.add_theme_stylebox_override("scroll", track_box)
	vb.add_theme_stylebox_override("scroll_focus", track_box)
	# 손잡이: 가운데 금색 알약 부분만 잘라 쓴다 (움직이는 것은 손잡이뿐)
	var grab := _cropped_tex(ART + "scrollbar_vertical.png", Rect2i(0, 110, 59, 98), 24)
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
		var sbt := StyleBoxTexture.new()
		sbt.texture = grab
		sbt.texture_margin_top = 10  # 둥근 양 끝은 그대로, 가운데만 늘림
		sbt.texture_margin_bottom = 10
		vb.add_theme_stylebox_override(state, sbt)
	# 키캡이 스크롤바에 붙지 않게 오른쪽 여백 18px
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_right", 36)
	scroll.add_child(pad)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	pad.add_child(list)
	for group in KEY_GROUPS:
		list.add_child(_key_group_title(group["title"]))
		for row_spec in group["rows"]:
			list.add_child(_key_row(row_spec))


## 그림의 일부 (rect) 를 잘라 가로 width 픽셀로 줄인다 (비율 유지)
func _cropped_tex(path: String, rect: Rect2i, width: int) -> Texture2D:
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	img = img.get_region(rect)
	var h := int(round(float(width) * img.get_height() / img.get_width()))
	img.resize(width, h, Image.INTERPOLATE_LANCZOS)
	return ImageTexture.create_from_image(img)


## 그림을 가로 width 픽셀로 줄이되 원본 비율을 지킨다
func _proportional_tex(path: String, width: int) -> Texture2D:
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	var h := int(round(float(width) * img.get_height() / img.get_width()))
	img.resize(width, h, Image.INTERPOLATE_LANCZOS)
	return ImageTexture.create_from_image(img)


func _key_group_title(title: String) -> Control:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	var t := Label.new()
	t.text = title
	t.add_theme_font_size_override("font_size", 22)
	t.add_theme_color_override("font_color", Color(1, 0.86, 0.5))
	box.add_child(t)
	var line := HSeparator.new()
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.add_child(line)
	box.add_theme_constant_override("separation", 14)
	return box


func _key_row(spec: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var name_label := Label.new()
	name_label.text = spec["name"]
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.add_theme_font_size_override("font_size", 24)
	name_label.add_theme_color_override("font_color", TEXT)
	row.add_child(name_label)
	var caps := HBoxContainer.new()
	caps.add_theme_constant_override("separation", 8)
	caps.alignment = BoxContainer.ALIGNMENT_END
	row.add_child(caps)
	if spec.has("actions"):
		for action in spec["actions"]:
			var cap := _keycap("")
			caps.add_child(cap)
			_key_values[action] = cap.get_child(0)
	else:
		caps.add_child(_keycap(spec["fixed"]))
	return row


## 키캡 모양 박스 (글자 가운데). 자식 0 번이 글자 Label
func _keycap(text: String) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(64, 36)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.12, 0.10, 0.15)
	sb.border_color = Color(0.78, 0.63, 0.31)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	panel.add_theme_stylebox_override("panel", sb)
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 22)
	l.add_theme_color_override("font_color", Color(1, 0.92, 0.75))
	panel.add_child(l)
	return panel


func _build_language() -> void:
	var page := _page("언어")
	var grid := _form(page)
	_language = OptionButton.new()
	_language.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	for code in SettingsService.LANGUAGES:
		_language.add_item(UiText.LANGUAGE_NAMES[code])
	_language.item_selected.connect(func(i: int) -> void: set_draft_value("language", SettingsService.LANGUAGES[i]))
	_add_row(grid, "표시 언어", _language)
	page.add_child(_note("메뉴 · 설정만 번역됨. 나머지는 한국어로 표시"))


func _refresh() -> void:
	if _draft.is_empty():
		return
	_fullscreen.set_pressed_no_signal(_draft["fullscreen"])
	_window_size.select(int(_draft["window_size"]))
	_window_size.disabled = bool(_draft["fullscreen"])
	_window_size.tooltip_text = tr("전체 화면에서는 창 크기를 쓰지 않는다") if _draft["fullscreen"] else ""
	_vsync.set_pressed_no_signal(_draft["vsync"])
	_fps.select(SettingsService.FPS_CHOICES.find(int(_draft["max_fps"])))
	for key in _sliders:
		_sliders[key].set_value_no_signal(float(_draft[key]) * 100.0)
		_slider_labels[key].text = "%d%%" % int(round(float(_draft[key]) * 100.0))
	for action in _key_values:
		_key_values[action].text = KeyBindings.key_name(int(_draft["keys"][action]))
	_language.select(SettingsService.LANGUAGES.find(_draft["language"]))
	for i in TABS.size():
		_tabs.set_tab_title(i, tr(TABS[i]))
	# 적용하지 않은 변경 표시 (UX 높음 1, UI C2). "적용함" 은 다음 변경에서 지운다
	if not _confirm_row.visible and _status.text == "":
		if is_dirty():
			_set_status(tr("적용하지 않은 변경 있음"), WARN)


## 그림 9-슬라이스. margin: 늘어나지 않는 모서리 폭, pad: 글자 안쪽 여백
static func _tex(name: String, margin: Vector4, pad := Vector2(10, 4)) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load(ART + name + ".png")
	sb.texture_margin_left = margin.x
	sb.texture_margin_top = margin.y
	sb.texture_margin_right = margin.z
	sb.texture_margin_bottom = margin.w
	sb.content_margin_left = pad.x
	sb.content_margin_right = pad.x
	sb.content_margin_top = pad.y
	sb.content_margin_bottom = pad.y
	return sb


## 설정창 그림 입히기 (탭 판 · 탭 · 체크 · 드롭다운 · 슬라이더 · 키 버튼 · 아이콘)
func _skin() -> void:
	var none := StyleBoxEmpty.new()
	_tabs.add_theme_stylebox_override("panel", _tex("settings_panel_bg", Vector4(34, 34, 34, 34), Vector2(14, 10)))
	_tabs.add_theme_stylebox_override("tab_unselected", _tex("tab_normal", Vector4(16, 14, 16, 8), Vector2(18, 8)))
	_tabs.add_theme_stylebox_override("tab_hovered", _tex("tab_hover", Vector4(16, 14, 16, 8), Vector2(18, 8)))
	_tabs.add_theme_stylebox_override("tab_selected", _tex("tab_selected", Vector4(16, 14, 16, 8), Vector2(18, 8)))
	_tabs.add_theme_stylebox_override("tab_focus", none)
	_tabs.add_theme_color_override("font_selected_color", Color(1, 0.92, 0.6))
	_tabs.add_theme_color_override("font_unselected_color", DIM)
	_tabs.add_theme_constant_override("icon_separation", 6)
	for i in TAB_ICONS.size():
		_tabs.set_tab_icon(i, load(ART + TAB_ICONS[i] + ".png"))
	for cb: CheckBox in [_fullscreen, _vsync]:
		cb.add_theme_icon_override("unchecked", load(ART + "checkbox_off.png"))
		cb.add_theme_icon_override("checked", load(ART + "checkbox_on.png"))
		for state in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
			cb.add_theme_stylebox_override(state, none)
		cb.focus_entered.connect(_skin_check.bind(cb, true))
		cb.focus_exited.connect(_skin_check.bind(cb, false))
	var arrow := ImageTexture.create_from_image(Image.create(1, 1, false, Image.FORMAT_RGBA8))  # 화살표는 바탕 그림에 들어 있다
	for ob: OptionButton in [_window_size, _fps, _language]:
		ob.custom_minimum_size = Vector2(170, 40)
		ob.add_theme_stylebox_override("normal", _tex("dropdown_bg", Vector4(20, 20, 44, 20), Vector2(14, 4)))
		for state in ["hover", "focus", "pressed"]:
			ob.add_theme_stylebox_override(state, _tex("dropdown_focus", Vector4(20, 20, 44, 20), Vector2(14, 4)))
		ob.add_theme_stylebox_override("disabled", _tex("dropdown_disabled", Vector4(20, 20, 44, 20), Vector2(14, 4)))
		ob.add_theme_icon_override("arrow", arrow)
		ob.get_popup().add_theme_stylebox_override("panel", _tex("dropdown_popup_bg", Vector4(14, 14, 14, 14), Vector2(10, 10)))
		ob.get_popup().add_theme_icon_override("radio_unchecked", load(ART + "radio_unchecked.png"))
		ob.get_popup().add_theme_icon_override("radio_checked", load(ART + "radio_checked.png"))
		ob.get_popup().add_theme_stylebox_override("hover", _tex("dropdown_popup_highlight", Vector4(16, 16, 16, 16), Vector2(10, 2)))
	for key in _sliders:
		var sl: HSlider = _sliders[key]
		sl.add_theme_stylebox_override("slider", _tex("slider_track", Vector4(12, 8, 12, 8), Vector2(0, 10)))
		sl.add_theme_stylebox_override("grabber_area", _tex("slider_fill", Vector4(10, 7, 10, 7), Vector2(0, 9)))
		sl.add_theme_stylebox_override("grabber_area_highlight", _tex("slider_fill", Vector4(10, 7, 10, 7), Vector2(0, 9)))
		sl.add_theme_stylebox_override("focus", none)
		sl.add_theme_icon_override("grabber", load(ART + "slider_grabber.png"))
		sl.add_theme_icon_override("grabber_highlight", load(ART + "slider_grabber_focus.png"))
		sl.focus_entered.connect(func() -> void: sl.add_theme_icon_override("grabber", load(ART + "slider_grabber_focus.png")))
		sl.focus_exited.connect(func() -> void: sl.add_theme_icon_override("grabber", load(ART + "slider_grabber.png")))


## 체크 상자 포커스: 포커스 그림 (체크된 것은 합성한 그림)
func _skin_check(cb: CheckBox, focused: bool) -> void:
	cb.add_theme_icon_override("unchecked", load(ART + ("checkbox_focus.png" if focused else "checkbox_off.png")))
	cb.add_theme_icon_override("checked", load(ART + ("checkbox_on_focus.png" if focused else "checkbox_on.png")))


## 키 버튼: 일반 · 포커스 · 입력 대기 (호박색)
func _set_status(text: String, color: Color) -> void:
	_dirty_dot.visible = text == tr("적용하지 않은 변경 있음")
	_status.text = text
	_status.add_theme_color_override("font_color", color)


func _page(tab_name: String) -> VBoxContainer:
	# 탭 안쪽 여백 (UI C5)
	var margin := MarginContainer.new()
	margin.name = tab_name
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	_tabs.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	margin.add_child(box)
	return box


## "라벨 | 컨트롤" 2열 (UI G2)
func _form(page: VBoxContainer) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 14)
	page.add_child(grid)
	return grid


func _add_row(grid: GridContainer, text: String, control: Control) -> void:
	var l := Label.new()
	l.text = text
	l.custom_minimum_size = Vector2(220, 0)
	grid.add_child(l)
	# 컨트롤은 늘어나지 않게 (포커스 테두리가 판 폭으로 늘어나지 않도록, UI G1)
	control.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	grid.add_child(control)


func _note(text: String) -> Label:
	var note := Label.new()
	note.text = text
	note.add_theme_font_size_override("font_size", 15)
	note.add_theme_color_override("font_color", DIM)
	return note


func _row_of_buttons(column: VBoxContainer) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	column.add_child(row)
	return row


func _bottom_button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(220, 48)
	UiStyle.menu_button(b)  # 메인 메뉴와 같은 그림 버튼 (UI C1)
	b.pressed.connect(action)
	return b


func _close() -> void:
	closed_frame = Engine.get_process_frames()
	closed_by_esc_frame = closed_frame
	_confirm_row.visible = false
	_buttons_row.visible = true
	hide()
	closed.emit()


func _input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	# Ctrl+Tab · Ctrl+Shift+Tab: 탭 전환 (UX 높음 2)
	if event.keycode == KEY_TAB and event.ctrl_pressed and not _confirm_row.visible:
		next_tab(-1 if event.shift_pressed else 1)
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		if _confirm_row.visible:
			_hide_confirm()  # 확인 중 ESC 는 돌아가기
		else:
			request_close()
