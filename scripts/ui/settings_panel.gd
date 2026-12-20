# 설정창: 화면 · 사운드 · 조작 3탭. 메인 메뉴와 메뉴 (P · ESC) 에서 연다.
# 바꾼 값은 사본 (_draft) 에만 담기고, "적용" 을 눌러야 반영 · 저장된다 (SET-08)
# 화면 모드 · 해상도가 바뀐 채 적용하면 임시 반영 후 15초 확인창을 띄운다. 확인 전에는 저장하지 않고,
#   거부 · 시간 초과 · ESC 면 화면을 이전 값으로 되돌린다 (다른 임시 변경은 유지해서 다시 적용할 수 있게 둔다)
# 음량은 슬라이더를 끄는 즉시 임시 반영하고, 취소 · 닫기 때 마지막 저장값으로 되돌린다
# 미리 듣기: 효과음 4종을 1초 간격으로 순서대로 반복 (BgmService 재생 · 정지). 탭을 떠나거나 닫으면 즉시 끈다
# 적용하지 않은 변경이 있으면 표시하고, 그 상태로 닫으면 "적용 후 닫기 / 버리고 닫기 / 돌아가기" 를 묻는다 (v3, UX 높음 1)
# 탭 전환: 마우스 · Ctrl+Tab · Ctrl+Shift+Tab. 탭을 바꾸면 그 탭의 첫 항목에 포커스 (v3, UX 높음 2 · 3)
class_name SettingsPanel
extends Control

const TABS := ["화면", "사운드", "조작"]
const TAB_DISPLAY := 0
const TAB_SOUND := 1
const TAB_CONTROLS := 2
const DIM := Color(0.75, 0.72, 0.82)
const WARN := Color(1, 0.8, 0.45)
const TEXT := Color(1, 0.95, 0.85)
const OK_COLOR := Color(0.6, 0.95, 0.65)
const KeyScrollBarScript := preload("res://scripts/ui/key_scroll_bar.gd")

## 화면 변경 확인 시간 (초)
const CONFIRM_SECONDS := 15
## 미리 듣기: 효과음 이벤트 순서 (BgmService.SFX_EVENTS 키), 재생 시작 간격 (초)
const PREVIEW_EVENTS := ["arrival", "pickup", "shelve", "success"]
const PREVIEW_INTERVAL := 1.0
const DISPLAY_MODE_NAMES := ["창 모드", "전체 화면", "테두리 없는 창"]
const SCREEN_KEYS := ["display_mode", "window_size"]
const VOLUME_KEYS := ["master_volume", "bgm_volume", "sfx_volume"]

## 닫힌 프레임 (같은 프레임에 메뉴가 ESC 입력을 다시 받아 열리지 않도록)
static var closed_by_esc_frame := -1
var closed_frame := -1
signal closed

## 편집 중인 값 (SettingsService.values() 사본)
var _draft: Dictionary = {}

var _tabs: TabContainer
var _display_mode: OptionButton
var _window_size: OptionButton
var _size_ids: Array[int] = []
var _vsync: CheckBox
var _fps: OptionButton
var _language: OptionButton
var _sliders := {}
var _slider_labels := {}
var _preview_button: Button
var _preview_timer: Timer
var _preview_on := false
var _preview_index := 0
var _preview_token := 0
var _key_values := {}  # 키 보기 전용 글자 (동작 → Label)
var _status: Label
var _buttons_row: HBoxContainer
var _reset_button: Button
var _confirm_row: HBoxContainer
var _confirm_first: Button
var _close_after_confirm := false
var _screen_row: VBoxContainer
var _screen_label: Label
var _screen_first: Button
var _screen_timer: Timer
var _screen_left := 0
var _screen_pending := false
var _screen_prev: Dictionary = {}
var _apply_button: Button
var _dirty_dot: TextureRect

## 설정창 그림 (art/ui/settings, 시트에서 잘라 화면 크기로 줄인 것)
const ART := "res://art/ui/settings/"
const TAB_ICONS := ["icon_graphics", "icon_sound", "icon_keyboard"]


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
	hint.add_theme_font_size_override("font_size", 15)
	FontService.use_light(hint)
	hint.add_theme_color_override("font_color", DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(hint)
	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tabs.tab_changed.connect(_on_tab_changed)
	column.add_child(_tabs)
	_build_display()
	_build_sound()
	_build_controls()
	# 타이머 (설정창은 일시 정지 중에도 돈다)
	_screen_timer = Timer.new()
	_screen_timer.wait_time = 1.0
	_screen_timer.timeout.connect(_on_screen_tick)
	add_child(_screen_timer)
	_preview_timer = Timer.new()
	_preview_timer.wait_time = PREVIEW_INTERVAL
	_preview_timer.timeout.connect(_play_preview_step)
	add_child(_preview_timer)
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
	# 왼쪽: 기본값 (현재 탭만), 오른쪽: 취소 · 적용 (주 버튼은 맨 오른쪽). 가운데는 비워 둔다
	_reset_button = _bottom_button("기본값으로", reset_defaults)
	_buttons_row.add_child(_reset_button)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_buttons_row.add_child(gap)
	_buttons_row.add_child(_bottom_button("취소 (ESC)", request_close))
	_apply_button = _bottom_button("적용", apply)
	_apply_button.add_theme_color_override("font_color", Color(1, 0.85, 0.35))  # 주 버튼 (UI C1)
	_buttons_row.add_child(_apply_button)
	# 화면 확인 (화면 모드 · 해상도를 바꿔 적용했을 때만 보인다)
	# 안내 문장은 버튼 위 한 줄 (가로로 나란히 두면 판 밖으로 넘친다)
	_screen_row = VBoxContainer.new()
	_screen_row.add_theme_constant_override("separation", 8)
	column.add_child(_screen_row)
	_screen_label = Label.new()
	_screen_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_screen_label.add_theme_font_size_override("font_size", 18)
	_screen_label.add_theme_color_override("font_color", WARN)
	_screen_row.add_child(_screen_label)
	var screen_buttons := HBoxContainer.new()
	screen_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	screen_buttons.add_theme_constant_override("separation", 16)
	_screen_row.add_child(screen_buttons)
	_screen_first = _bottom_button("확인", _confirm_screen)
	screen_buttons.add_child(_screen_first)
	screen_buttons.add_child(_bottom_button("되돌리기", func() -> void: _reject_screen(false)))
	_screen_row.visible = false
	# 닫기 확인 (적용하지 않은 변경이 있을 때만 보인다)
	_confirm_row = _row_of_buttons(column)
	_confirm_first = _bottom_button("적용 후 닫기", _apply_then_close)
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
	_stop_preview()
	_draft = SettingsService.saved_values()
	_confirm_row.visible = false
	_screen_row.visible = false
	_buttons_row.visible = true
	_set_status("", Color.WHITE)
	_refresh()
	show()
	_tabs.current_tab = 0
	_focus_tab(0)


## 편집 중인 값 (테스트 · 확인용)
func draft() -> Dictionary:
	return _draft


## 적용하지 않은 변경이 있는가 (마지막 저장값과 비교)
func is_dirty() -> bool:
	return not _draft.is_empty() and _draft != SettingsService.saved_values()


func confirm_visible() -> bool:
	return _confirm_row.visible


## 화면 확인 (15초) 을 기다리는 중인가
func screen_confirm_pending() -> bool:
	return _screen_pending


func set_draft_value(key: String, value: Variant) -> void:
	_draft[key] = value
	_set_status("", Color.WHITE)
	_refresh()


## 현재 탭의 값만 기본값으로 돌린다 (적용 전에는 저장하지 않는다). 조작 탭에는 이 버튼이 없다
func reset_defaults() -> void:
	var d := SettingsService.defaults()
	var keys: Array = []
	match _tabs.current_tab:
		TAB_DISPLAY:
			keys = ["display_mode", "window_size", "vsync", "max_fps", "language"]
		TAB_SOUND:
			keys = VOLUME_KEYS
		_:
			return
	for k in keys:
		_draft[k] = d[k]
	if _tabs.current_tab == TAB_SOUND:
		_preview_volumes()  # 사운드 기본값은 바로 들리게 (임시)
	_set_status("", Color.WHITE)
	_refresh()


## 적용: 화면 모드 · 해상도가 바뀌었으면 15초 확인을 거친다. 그 밖의 변경은 바로 저장한다
func apply() -> void:
	if _screen_pending:
		return
	if SettingsService.is_screen_change(SettingsService.saved_values(), _draft):
		_begin_screen_wait()
		return
	SettingsService.apply_values(_draft)
	_draft = SettingsService.saved_values()
	_refresh()
	_set_status(tr("적용함"), OK_COLOR)


## 적용 후 닫기: 화면 확인이 필요하면 확인이 끝난 뒤에 닫는다
func _apply_then_close() -> void:
	_close_after_confirm = true
	apply()
	if not _screen_pending:
		_close_after_confirm = false
		_close()


## 화면 변경 임시 적용 + 15초 확인 시작. 되돌릴 때의 값은 마지막 저장값에 (다른 임시 변경은 그대로 둔) 화면 값만 바꾼 것
func _begin_screen_wait() -> void:
	var prev := SettingsService.saved_values()
	for k in _draft:
		if not SCREEN_KEYS.has(k):
			prev[k] = _draft[k]
	_screen_prev = prev
	_stop_preview()
	SettingsService.apply_temp(_draft)
	_screen_pending = true
	_screen_left = CONFIRM_SECONDS
	_buttons_row.visible = false
	_confirm_row.visible = false
	_screen_row.visible = true
	_update_screen_label()
	_set_status("", Color.WHITE)
	_screen_timer.start()
	_screen_first.call_deferred("grab_focus")


func _update_screen_label() -> void:
	_screen_label.text = tr("화면 모드나 해상도 변경 후 15초 이내에 확인하지 않으면 이전 설정으로 돌아갑니다.") \
		+ "  " + tr("%d초 안에 확인하세요") % _screen_left


func _on_screen_tick() -> void:
	_screen_left -= 1
	if _screen_left <= 0:
		_reject_screen(true)
	else:
		_update_screen_label()


## 확인: 임시 적용한 값을 저장한다
func _confirm_screen() -> void:
	if not _screen_pending:
		return
	_end_screen_wait()
	SettingsService.save_settings()
	_draft = SettingsService.saved_values()
	_refresh()
	_set_status(tr("적용함"), OK_COLOR)
	if _close_after_confirm:
		_close_after_confirm = false
		_close()


## 되돌리기 · 시간 초과 · ESC: 화면을 이전 값으로 돌린다. 저장하지 않고, 편집 중인 값은 남겨 다시 적용할 수 있게 한다
func _reject_screen(_timeout: bool) -> void:
	if not _screen_pending:
		return
	_end_screen_wait()
	_close_after_confirm = false
	SettingsService.apply_temp(_screen_prev)
	_refresh()
	_set_status(tr("화면 설정을 이전 값으로 되돌렸어요"), WARN)


func _end_screen_wait() -> void:
	_screen_timer.stop()
	_screen_pending = false
	_screen_row.visible = false
	_buttons_row.visible = true


## 취소 · ESC: 변경이 없으면 바로 닫고, 있으면 확인을 묻는다 (화면 확인 중이면 먼저 되돌린다)
func request_close() -> void:
	if _screen_pending:
		_reject_screen(false)
	if is_dirty():
		_buttons_row.visible = false
		_confirm_row.visible = true
		_set_status(tr("적용하지 않은 변경이 있어요. 어떻게 할까요?"), WARN)
		_confirm_first.call_deferred("grab_focus")
		return
	discard_and_close()


## 버리고 닫기: 마지막 저장값으로 되돌린 뒤 닫는다 (음량 미리 듣기 값도 복원)
func discard_and_close() -> void:
	_draft = {}
	SettingsService.revert_to_saved()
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
	_stop_preview()  # 탭을 떠나면 미리 듣기를 끈다
	if _reset_button != null:
		_reset_button.visible = i != TAB_CONTROLS  # 조작 탭에는 기본값 복원이 없다
	if visible:
		_focus_tab(i)


## 탭의 첫 항목에 포커스 (UX 높음 3)
func _focus_tab(i: int) -> void:
	if _display_mode == null:
		return  # 만드는 중 (탭이 추가될 때도 tab_changed 가 온다)
	focused_tab_first().call_deferred("grab_focus")


func focused_tab_first() -> Control:
	match _tabs.current_tab:
		TAB_SOUND:
			return _sliders["master_volume"]
		TAB_CONTROLS:
			return _tabs
		_:
			return _display_mode


func current_tab() -> int:
	return _tabs.current_tab


## 화면 탭: 화면 모드 · 해상도 · VSync · 최대 FPS · 표시 언어
func _build_display() -> void:
	var page := _page("화면")
	var grid := _form(page)
	_display_mode = OptionButton.new()
	for mode_name in DISPLAY_MODE_NAMES:
		_display_mode.add_item(tr(mode_name))
	_display_mode.item_selected.connect(func(i: int) -> void: set_draft_value("display_mode", i))
	_add_row(grid, "화면 모드", _display_mode)
	# 해상도: 이 화면에 들어가는 16:9 후보만 보인다 (WINDOW_SIZES 순서 유지)
	_size_ids = SettingsService.window_sizes_fitting(_screen_size())
	_window_size = OptionButton.new()
	for id in _size_ids:
		var s: Vector2i = SettingsService.WINDOW_SIZES[id]
		_window_size.add_item("%d x %d" % [s.x, s.y])
	_window_size.item_selected.connect(func(i: int) -> void: set_draft_value("window_size", _size_ids[i]))
	_add_row(grid, "해상도", _window_size)
	_vsync = CheckBox.new()
	_vsync.toggled.connect(func(on: bool) -> void: set_draft_value("vsync", on))
	_add_row(grid, "수직 동기화 (VSync)", _vsync)
	_fps = OptionButton.new()
	for f in SettingsService.FPS_CHOICES:
		_fps.add_item(tr("무제한") if f == SettingsService.UNLIMITED_FPS else str(f))
	_fps.item_selected.connect(func(i: int) -> void: set_draft_value("max_fps", SettingsService.FPS_CHOICES[i]))
	_add_row(grid, "최대 FPS", _fps)
	_language = OptionButton.new()
	_language.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	for code in SettingsService.LANGUAGES:
		_language.add_item(UiText.LANGUAGE_NAMES[code])
	_language.item_selected.connect(func(i: int) -> void: set_draft_value("language", SettingsService.LANGUAGES[i]))
	_add_row(grid, "표시 언어", _language)
	page.add_child(_note("화면 모드나 해상도 변경 후 15초 이내에 확인하지 않으면 이전 설정으로 돌아갑니다."))
	page.add_child(_note("VSync 를 켜면 최대 FPS 는 수직 동기화를 따릅니다 (선택은 유지). 메뉴 · 설정만 번역됨"))


## 이 기기의 화면 크기. 알 수 없으면 (헤드리스 · 0) 모든 후보를 보인다
static func _screen_size() -> Vector2i:
	var size := Vector2i(3840, 2160)
	if DisplayServer.get_name() != "headless":
		var real := DisplayServer.screen_get_size()
		if real.x > 0 and real.y > 0:
			size = real
	return size


## 사운드 탭: 전체 · BGM · SFX (1% 단위). 바꾸는 즉시 임시 반영. 미리 듣기 버튼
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
		slider.step = 1
		slider.custom_minimum_size = Vector2(420, 24)
		slider.value_changed.connect(func(v: float) -> void:
			_draft[key] = v / 100.0
			_preview_volumes()
			_refresh())
		_sliders[key] = slider
		box.add_child(slider)
		var pct := Label.new()
		pct.custom_minimum_size = Vector2(56, 0)
		box.add_child(pct)
		_slider_labels[key] = pct
		_add_row(grid, pair[1], box)
	var preview_row := HBoxContainer.new()
	_preview_button = _bottom_button("미리 듣기", _toggle_preview)
	preview_row.add_child(_preview_button)
	page.add_child(preview_row)
	page.add_child(_note("효과음: 입고 · 줍기 · 적재 · 성공을 1초 간격으로 순서대로 들려줍니다"))


func _preview_volumes() -> void:
	SettingsService.preview_volumes(float(_draft["master_volume"]), float(_draft["bgm_volume"]), float(_draft["sfx_volume"]))


## 미리 듣기 토글
func _toggle_preview() -> void:
	if _preview_on:
		_stop_preview()
		return
	_preview_on = true
	_preview_index = 0
	_preview_button.text = tr("정지")
	_play_preview_step()
	_preview_timer.start()


## 한 효과음 재생. 같은 순간에 이전 재생이 남아 있으면 먼저 끊어 중첩을 막는다
func _play_preview_step() -> void:
	if _preview_token != 0:
		BgmService.stop_sfx_token(_preview_token)
	_preview_token = BgmService.play_sfx_token(PREVIEW_EVENTS[_preview_index])
	_preview_index = (_preview_index + 1) % PREVIEW_EVENTS.size()


## 미리 듣기 정지 (정지 · 탭 이탈 · 닫기 · 화면 전환 · 확인 대기 공통)
func _stop_preview() -> void:
	if _preview_timer != null:
		_preview_timer.stop()
	if _preview_token != 0:
		BgmService.stop_sfx_token(_preview_token)
	_preview_token = 0
	_preview_on = false
	if _preview_button != null:
		_preview_button.text = tr("미리 듣기")


## 조작 탭: 읽기 전용. 묶음 제목 + 한 줄씩 (이름 왼쪽, 키캡 오른쪽). 줄이 넘치면 목록 영역에서 스크롤.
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
		{"name": "시간 정지", "actions": ["time_stop"]},
	]},
	{"title": "메뉴 · 기타", "rows": [
		{"name": "메뉴", "fixed": "ESC"},
		{"name": "리롤", "fixed": "R"},
		{"name": "넘기기 · 구매", "fixed": "Enter"},
	]},
]


func _build_controls() -> void:
	var page := _page("조작")
	page.add_child(_note("이동은 WASD와 방향키를 모두 지원합니다. 키는 바꿀 수 없습니다."))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# 가로 줄: 목록 (왼쪽) + 직접 그린 스크롤바 (오른쪽, 24px). 목록은 바 왼쪽 12px 에서 끝난다
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 12)
	page.add_child(row)
	row.add_child(scroll)
	# 기본 스크롤바는 숨긴다 (휠 스크롤은 그대로). 보이는 바는 아래 KeyScrollBar
	var vb := scroll.get_v_scroll_bar()
	vb.custom_minimum_size.x = 0
	for state in ["scroll", "scroll_focus", "grabber", "grabber_highlight", "grabber_pressed"]:
		vb.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var bar: Control = KeyScrollBarScript.new()
	row.add_child(bar)
	bar.call("attach", scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	scroll.add_child(list)
	for group in KEY_GROUPS:
		list.add_child(_key_group_title(group["title"]))
		for row_spec in group["rows"]:
			list.add_child(_key_row(row_spec))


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


func _refresh() -> void:
	if _draft.is_empty():
		return
	_display_mode.select(int(_draft["display_mode"]))
	# 해상도: 목록에 없는 (이 화면에 안 들어가는) 값이면 첫 후보를 보인다
	if not _size_ids.is_empty():
		_window_size.select(maxi(_size_ids.find(int(_draft["window_size"])), 0))
	var windowed := SettingsService.uses_window_size(int(_draft["display_mode"]))
	_window_size.disabled = not windowed
	_window_size.tooltip_text = "" if windowed else tr("전체 화면 · 테두리 없는 창에서는 해상도를 바꿀 수 없어요")
	_vsync.set_pressed_no_signal(bool(_draft["vsync"]))
	_fps.select(maxi(SettingsService.FPS_CHOICES.find(int(_draft["max_fps"])), 0))
	# VSync 가 켜져 있으면 최대 FPS 는 잠근다 (선택값은 max_fps 에 남아 VSync 를 끄면 되살아난다)
	_fps.disabled = bool(_draft["vsync"])
	_fps.tooltip_text = tr("VSync 가 켜져 있으면 최대 FPS 는 수직 동기화를 따릅니다") if _fps.disabled else ""
	for key in _sliders:
		_sliders[key].set_value_no_signal(float(_draft[key]) * 100.0)
		_slider_labels[key].text = "%d%%" % int(round(float(_draft[key]) * 100.0))
	for action in _key_values:
		# 이동은 실제 입력과 같은 키 (주 키 / 방향키) 를 보인다 (P20-R01)
		if KeyBindings.is_move_action(action):
			_key_values[action].text = KeyBindings.direction_label(_draft["keys"], action)
		else:
			_key_values[action].text = KeyBindings.key_name(int(_draft["keys"][action]))
	_language.select(SettingsService.LANGUAGES.find(_draft["language"]))
	for i in TABS.size():
		_tabs.set_tab_title(i, tr(TABS[i]))
	_reset_button.visible = _tabs.current_tab != TAB_CONTROLS
	# 적용하지 않은 변경 표시 (UX 높음 1, UI C2). "적용함" 은 다음 변경에서 지운다
	if not _confirm_row.visible and not _screen_row.visible and _status.text == "":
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


## 설정창 그림 입히기 (탭 판 · 탭 · 체크 · 드롭다운 · 슬라이더 · 아이콘)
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
	for cb: CheckBox in [_vsync]:
		cb.add_theme_icon_override("unchecked", load(ART + "checkbox_off.png"))
		cb.add_theme_icon_override("checked", load(ART + "checkbox_on.png"))
		for state in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
			cb.add_theme_stylebox_override(state, none)
		cb.focus_entered.connect(_skin_check.bind(cb, true))
		cb.focus_exited.connect(_skin_check.bind(cb, false))
	var arrow := ImageTexture.create_from_image(Image.create(1, 1, false, Image.FORMAT_RGBA8))  # 화살표는 바탕 그림에 들어 있다
	for ob: OptionButton in [_display_mode, _window_size, _fps, _language]:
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
	FontService.use_light(note)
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
	_stop_preview()
	closed_frame = Engine.get_process_frames()
	closed_by_esc_frame = closed_frame
	_confirm_row.visible = false
	_buttons_row.visible = true
	hide()
	closed.emit()


func _exit_tree() -> void:
	_stop_preview()


func _input(event: InputEvent) -> void:
	if DebugMenu.blocking():
		return  # 전역 디버그 메뉴가 열려 있으면 이 화면은 입력을 받지 않는다
	if not visible or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	# Ctrl+Tab · Ctrl+Shift+Tab: 탭 전환 (UX 높음 2). 확인 중에는 막는다
	if event.keycode == KEY_TAB and event.ctrl_pressed and not _confirm_row.visible and not _screen_pending:
		next_tab(-1 if event.shift_pressed else 1)
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if DebugMenu.blocking():
		return  # 전역 디버그 메뉴가 열려 있으면 이 화면은 입력을 받지 않는다
	if not visible:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		if _screen_pending:
			_reject_screen(false)  # 화면 확인 중 ESC 는 되돌리기
		elif _confirm_row.visible:
			_hide_confirm()  # 확인 중 ESC 는 돌아가기
		else:
			request_close()
