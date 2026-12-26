# 설정창 (R01 재작업): 1280×720 논리 좌표 고정 레이아웃. 화면 · 사운드 · 조작 3탭.
# 제목 · 탭 · 좌측 내용 패널 · 우측 설명 패널 · 하단 버튼의 위치는 세 탭에서 움직이지 않는다 (지시서 R01 § 2).
# 바꾼 값은 사본 (_draft) 에만 담기고, "적용" 을 눌러야 반영 · 저장된다 (SET-08)
# 화면 모드 · 해상도가 바뀐 채 적용하면 임시 반영 후 15초 확인 (적용 자리 = 확인, 취소 자리 = 되돌리기).
#   거부 · 시간 초과 · ESC 면 화면을 이전 값으로 되돌리고, 다른 임시 변경은 유지해 다시 적용할 수 있게 둔다.
# 음량은 바꾸는 즉시 임시 반영하고, 취소 · 닫기 때 마지막 저장값으로 되돌린다.
# 미리 듣기: 효과음 4종을 1초 간격으로 순서대로 반복. 정지 · 탭 이탈 · 닫기 · 화면 전환 시 즉시 끈다.
# 닫기 확인 팝업은 두지 않는다 (대표 확정, SETTINGS-UI-01-R03-R01). 취소 · 닫기는 바로 변경을 버리고 닫는다.
class_name SettingsPanel
extends Control

const TABS := ["화면", "사운드", "조작"]
const TAB_DISPLAY := 0
const TAB_SOUND := 1
const TAB_CONTROLS := 2
## PLAY-FIX-02-P02: 설정창 안에서 막는 방향 키 (WASD · 방향키). Tab · Shift+Tab 은 막지 않는다
const NAV_BLOCK_KEYS := [KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]
## 시안 좌표 (1280×720 논리 px). 지시서 R01 § 2 표 그대로
const STAGE_SIZE := Vector2(1280, 720)
const TITLE_RECT := Rect2(60, 25, 145, 52)
const TAB_RECTS := [Rect2(220, 30, 180, 48), Rect2(418, 30, 180, 48), Rect2(615, 30, 180, 48)]
const PANEL_RECT := Rect2(38, 96, 888, 476)
const SIDE_RECT := Rect2(941, 96, 307, 476)
const RESET_RECT := Rect2(40, 614, 210, 58)
const CANCEL_RECT := Rect2(854, 614, 188, 58)
const APPLY_RECT := Rect2(1060, 614, 188, 58)
const STATUS_RECT := Rect2(262, 612, 580, 62)

const DIM := Color(0.75, 0.72, 0.82)
const WARN := Color(1, 0.8, 0.45)
const TEXT := Color(1, 0.95, 0.85)
const OK_COLOR := Color(0.6, 0.95, 0.65)
const GOLD := Color(1, 0.86, 0.5)
const LINE := Color(0.42, 0.34, 0.60)
const ART := "res://assets/art/ui/settings/"

## 화면 변경 확인 시간 (초)
const CONFIRM_SECONDS := 15
## 미리 듣기: 효과음 이벤트 순서 (BgmService.SFX_EVENTS 키), 재생 시작 간격 (초)
const PREVIEW_EVENTS := ["arrival", "pickup", "shelve", "success"]
const PREVIEW_INTERVAL := 1.0
const DISPLAY_MODE_NAMES := ["창 모드", "전체 화면", "테두리 없는 창"]
const SCREEN_KEYS := ["display_mode", "window_size"]
const VOLUME_KEYS := ["master_volume", "bgm_volume", "sfx_volume"]
## PLAY-SETTINGS-R03 P01: 음량 조절 항목에 포커스가 있을 때 A · 왼쪽 (-5), D · 오른쪽 (+5)
const VOLUME_STEP := 5
const VOLUME_DOWN_KEYS := [KEY_A, KEY_LEFT]
const VOLUME_UP_KEYS := [KEY_D, KEY_RIGHT]
const FPS_LABELS := ["30", "60", "120", "144", "무제한"]
const SIDE_TEXT := [
	["화면 설정", "게임 화면의 표시 방식을 설정할 수 있습니다."],
	["사운드 설정", "게임의 전체 음량, 배경음, 효과음의 크기를 조절하고 효과음을 미리 들어볼 수 있습니다."],
	["조작 설정", "게임의 주요 조작 키와 입력 방식을 확인할 수 있습니다."],
]
const SIDE_ICONS := ["monitor", "headphones", "keyboard"]

## 닫힌 프레임 (같은 프레임에 메뉴가 ESC 입력을 다시 받아 열리지 않도록)
static var closed_by_esc_frame := -1
var closed_frame := -1
signal closed

## 편집 중인 값 (SettingsService.values() 사본)
var _draft: Dictionary = {}
var _tab := 0

var _stage: Control
var _tab_buttons: Array = []
var _pages: Array = []
var _side_icon: SettingsVisuals.IconView
var _side_title: Label
var _side_text: Label
var _display_mode: OptionButton
var _window_size: OptionButton
var _size_ids: Array[int] = []
var _vsync_on: Button
var _vsync_off: Button
var _fps_buttons: Array = []
var _language: OptionButton
var _lock_note: Label
var _sliders := {}
var _slider_labels := {}
var _preview_button: Button
var _preview_timer: Timer
var _preview_on := false
var _preview_index := 0
var _preview_token := 0
var _keyboard: SettingsVisuals.KeyboardView
var _legend_rows: Array = []
var _status: Label
var _status_plate: Panel
var _reset_button: Button
var _cancel_button: Button
var _apply_button: Button
var _dirty_dot: TextureRect
var _screen_timer: Timer
var _screen_left := 0
var _screen_pending := false
var _screen_prev: Dictionary = {}
## PLAY-SETTINGS-R03 P03: ESC 첫 입력으로 변경을 취소한 상태. 다시 ESC 를 누르면 버리고 닫는다. 값을 바꾸면 풀린다
var _esc_armed := false
# PLAY-FIX-13 P01: tr() 로 만든 문구는 언어를 바꿔도 그대로라, _refresh 에서 다시 쓴다
var _relocalize: Array[Callable] = []

# PLAY-FIX-02-P02/P03: 확인 상태 (닫기 확인 · 화면 확인) 의 포커스 진입 · 복구
var _modal_was_active := false
var _focus_before_modal: Control = null
# PLAY-FIX-02-P02-R02: 확인 상태 동안 배경 마우스 입력을 막는 투명 레이어 (하단 버튼은 위에 남는다)
var _mouse_gate: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.04, 0.08, 0.97)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	# 고정 좌표 무대 (1280×720). 창 비율이 달라도 이 무대 안에서만 배치한다 (나머지는 검은 여백)
	_stage = Control.new()
	_stage.size = STAGE_SIZE
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.set_anchors_preset(Control.PRESET_CENTER)
	_stage.offset_left = -STAGE_SIZE.x * 0.5
	_stage.offset_right = STAGE_SIZE.x * 0.5
	_stage.offset_top = -STAGE_SIZE.y * 0.5
	_stage.offset_bottom = STAGE_SIZE.y * 0.5
	add_child(_stage)
	_build_title()
	_build_tabs()
	_build_panel()
	_build_side()
	_build_bottom()
	_build_mouse_gate()
	_screen_timer = Timer.new()
	_screen_timer.wait_time = 1.0
	_screen_timer.timeout.connect(_on_screen_tick)
	add_child(_screen_timer)
	_preview_timer = Timer.new()
	_preview_timer.wait_time = PREVIEW_INTERVAL
	_preview_timer.timeout.connect(_play_preview_step)
	add_child(_preview_timer)
	hide()


# ---------- 골격 ----------

func _build_title() -> void:
	var gear := SettingsVisuals.IconView.new("gear", GOLD)
	gear.accent = Color(0.12, 0.08, 0.18)
	gear.position = Vector2(TITLE_RECT.position.x, TITLE_RECT.position.y + 4)
	gear.size = Vector2(44, 44)
	_stage.add_child(gear)
	var title := Label.new()
	title.text = "설정"
	title.position = Vector2(TITLE_RECT.position.x + 52, TITLE_RECT.position.y)
	title.size = Vector2(90, TITLE_RECT.size.y)
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", TEXT)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_stage.add_child(title)
	# 탭 (x 220) 앞까지만 쓴다: "Settings" 는 글자를 줄여 겹침을 막는다
	_localize(func() -> void: _fit_font(title, 34, TAB_RECTS[0].position.x - title.position.x - 8.0))
	var hint := Label.new()
	hint.text = "Ctrl+Tab: 다음 탭 · Tab: 다음 항목 · ESC: 닫기"
	hint.position = Vector2(820, 40)
	hint.size = Vector2(420, 26)
	hint.add_theme_font_size_override("font_size", 14)
	FontService.use_light(hint)
	hint.add_theme_color_override("font_color", DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_stage.add_child(hint)


func _build_tabs() -> void:
	for i in TABS.size():
		var b := Button.new()
		b.text = TABS[i]
		b.toggle_mode = true
		b.position = TAB_RECTS[i].position
		b.size = TAB_RECTS[i].size
		b.focus_mode = Control.FOCUS_ALL
		b.add_theme_font_size_override("font_size", 22)
		_style_tab(b)
		b.pressed.connect(_select_tab.bind(i))
		_stage.add_child(b)
		_tab_buttons.append(b)


func _build_panel() -> void:
	var frame := Panel.new()
	frame.position = PANEL_RECT.position
	frame.size = PANEL_RECT.size
	frame.add_theme_stylebox_override("panel", _panel_style(LINE, 2, Color(0.11, 0.08, 0.17)))
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(frame)
	# 내용 영역: 세 탭이 같은 자리를 쓴다 (패널 크기 · 위치 불변)
	for i in 3:
		var page := Control.new()
		page.position = PANEL_RECT.position
		page.size = PANEL_RECT.size
		page.mouse_filter = Control.MOUSE_FILTER_IGNORE
		page.visible = false
		_stage.add_child(page)
		_pages.append(page)
	_build_display(_pages[TAB_DISPLAY])
	_build_sound(_pages[TAB_SOUND])
	_build_controls(_pages[TAB_CONTROLS])


func _build_side() -> void:
	var side := Panel.new()
	side.position = SIDE_RECT.position
	side.size = SIDE_RECT.size
	side.add_theme_stylebox_override("panel", _panel_style(GOLD, 2, Color(0.10, 0.07, 0.15)))
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(side)
	_side_icon = SettingsVisuals.IconView.new("monitor", Color(0.86, 0.76, 1.0))
	_side_icon.accent = Color(0.42, 0.24, 0.62)
	_side_icon.position = Vector2(SIDE_RECT.position.x + 93, SIDE_RECT.position.y + 40)
	_side_icon.size = Vector2(120, 120)
	_stage.add_child(_side_icon)
	_side_title = _label("", 24, GOLD)
	_side_title.position = Vector2(SIDE_RECT.position.x, SIDE_RECT.position.y + 176)
	_side_title.size = Vector2(SIDE_RECT.size.x, 34)
	_side_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stage.add_child(_side_title)
	# 구분선 (아이콘 · 제목 · 구분선 · 설명 순서, 세 탭 같은 좌표)
	var rule := ColorRect.new()
	rule.color = GOLD.darkened(0.25)
	rule.position = Vector2(SIDE_RECT.position.x + 30, SIDE_RECT.position.y + 218)
	rule.size = Vector2(SIDE_RECT.size.x - 60, 2)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(rule)
	_side_text = _label("", 17, TEXT)
	_side_text.position = Vector2(SIDE_RECT.position.x + 26, SIDE_RECT.position.y + 236)
	_side_text.size = Vector2(SIDE_RECT.size.x - 52, 200)
	_side_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_side_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stage.add_child(_side_text)


func _build_bottom() -> void:
	_status = _label("", 16, DIM)
	_status.position = STATUS_RECT.position
	_status.size = STATUS_RECT.size
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_status_plate = Panel.new()
	_status_plate.position = STATUS_RECT.position
	_status_plate.size = STATUS_RECT.size
	_status_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_plate.add_theme_stylebox_override("panel", PopupStyle.flat(PopupStyle.PARCHMENT_FLAT, PopupStyle.GOLD_LINE, 3))
	_status_plate.visible = false
	_stage.add_child(_status_plate)
	_stage.add_child(_status)
	_dirty_dot = TextureRect.new()
	_dirty_dot.texture = load(ART + "dirty_dot.png")
	_dirty_dot.position = Vector2(STATUS_RECT.position.x - 18, STATUS_RECT.position.y + 26)
	_dirty_dot.visible = false
	_dirty_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_dirty_dot)
	_reset_button = _bottom_button("기본값 복원", RESET_RECT, _on_reset_pressed)
	_cancel_button = _bottom_button("취소", CANCEL_RECT, _on_cancel_pressed)
	_apply_button = _bottom_button("적용", APPLY_RECT, _on_apply_pressed)


func _bottom_button(text: String, rect: Rect2, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.position = rect.position
	b.size = rect.size
	b.add_theme_font_size_override("font_size", 20)
	UiStyle.menu_button(b)
	b.pressed.connect(action)
	_stage.add_child(b)
	return b


## 하단 버튼 3개는 상태에 따라 글자만 바뀐다 (_refresh). 누르면 지금 보이는 글자의 동작을 한다
func _on_reset_pressed() -> void:
	reset_defaults()  # 기본값 복원


func _on_cancel_pressed() -> void:
	if _screen_pending:
		_reject_screen(false)  # 되돌리기
	else:
		discard_and_close()  # 취소: 변경을 버리고 바로 닫는다 (확인 팝업 없음)


func _on_apply_pressed() -> void:
	if _screen_pending:
		_confirm_screen()  # 확인
	else:
		apply()


# ---------- 화면 탭 ----------

const ROW_Y := [22, 94, 166, 238, 310]
const ROW_LABEL_X := 60
const CONTROL_X := 300


func _build_display(page: Control) -> void:
	var labels := ["화면 모드", "해상도", "수직 동기화 (VSync)", "최대 FPS", "언어"]
	for i in labels.size():
		_row_label(page, i, labels[i])
		if i < labels.size() - 1:
			_row_rule(page, i)
	_display_mode = _dropdown(page, Vector2(CONTROL_X, ROW_Y[0] + 6), Vector2(440, 46))
	for mode_name in DISPLAY_MODE_NAMES:
		_display_mode.add_item(tr(mode_name))
	_localize(func() -> void:
		for i in DISPLAY_MODE_NAMES.size():
			_display_mode.set_item_text(i, tr(DISPLAY_MODE_NAMES[i])))
	_display_mode.item_selected.connect(func(i: int) -> void: set_draft_value("display_mode", i))
	_window_size = _dropdown(page, Vector2(CONTROL_X, ROW_Y[1] + 6), Vector2(440, 46))
	_size_ids = SettingsService.window_sizes_fitting(_screen_size())
	for id in _size_ids:
		var s: Vector2i = SettingsService.WINDOW_SIZES[id]
		_window_size.add_item("%d × %d (16:9)" % [s.x, s.y])
	_window_size.item_selected.connect(func(i: int) -> void: set_draft_value("window_size", _size_ids[i]))
	_vsync_on = _segment(page, Vector2(CONTROL_X, ROW_Y[2] + 4), "ON")
	_vsync_on.pressed.connect(func() -> void: set_draft_value("vsync", true))
	_vsync_off = _segment(page, Vector2(CONTROL_X + 124, ROW_Y[2] + 4), "OFF")
	_vsync_off.pressed.connect(func() -> void: set_draft_value("vsync", false))
	for i in FPS_LABELS.size():
		var b := _segment(page, Vector2(CONTROL_X + i * 104, ROW_Y[3] + 4), tr(FPS_LABELS[i]), Vector2(96, 40))
		b.pressed.connect(func() -> void: set_draft_value("max_fps", SettingsService.FPS_CHOICES[i]))
		_fps_buttons.append(b)
		_localize(func() -> void: b.text = tr(FPS_LABELS[i]))
	_language = _dropdown(page, Vector2(CONTROL_X, ROW_Y[4] + 6), Vector2(300, 46))
	_language.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	for code in SettingsService.LANGUAGES:
		_language.add_item(UiText.LANGUAGE_NAMES[code])
	_language.item_selected.connect(func(i: int) -> void: set_draft_value("language", SettingsService.LANGUAGES[i]))
	# 하단 안내: 15초 규칙 (고정 문구) + 잠금 사유 (화면에 바로 보인다)
	var info := SettingsVisuals.IconView.new("info", WARN)
	info.position = Vector2(CONTROL_X - 300 + 40, 398)
	info.size = Vector2(26, 26)
	page.add_child(info)
	var note := _label("화면 모드나 해상도 변경 후 15초 이내에 확인하지 않으면 이전 설정으로 돌아갑니다.", 16, TEXT)
	note.position = Vector2(60 + 36, 396)
	note.size = Vector2(780, 30)
	page.add_child(note)
	_localize(func() -> void: _fit_font(note, 16, 780.0))  # 긴 언어도 한 줄에 전체가 보이게
	_lock_note = _label("", 15, WARN)
	_lock_note.position = Vector2(96, 432)
	_lock_note.size = Vector2(760, 28)
	page.add_child(_lock_note)


func _lock_text() -> String:
	if _draft.is_empty():
		return ""
	if not SettingsService.uses_window_size(int(_draft["display_mode"])):
		return tr("전체 화면 · 테두리 없는 창에서는 해상도를 바꿀 수 없어요")
	if bool(_draft["vsync"]):
		return tr("VSync 가 켜져 있어 최대 FPS 는 수직 동기화를 따릅니다 (선택은 유지)")
	return ""


# ---------- 사운드 탭 ----------

func _build_sound(page: Control) -> void:
	var labels := ["전체 음량", "배경음 (BGM)", "효과음 (SFX)"]
	for i in 3:
		var key: String = VOLUME_KEYS[i]
		_row_label(page, i, labels[i])
		_row_rule(page, i)
		var slider := HSlider.new()
		slider.min_value = 0
		slider.max_value = 100
		slider.step = 1
		slider.position = Vector2(CONTROL_X, ROW_Y[i] + 12)
		slider.size = Vector2(440, 30)
		slider.value_changed.connect(func(v: float) -> void:
			_draft[key] = v / 100.0
			_esc_armed = false
			_preview_volumes()
			_refresh())
		_style_slider(slider)
		page.add_child(slider)
		_sliders[key] = slider
		var pct := Panel.new()
		pct.position = Vector2(764, ROW_Y[i] + 4)
		pct.size = Vector2(96, 46)
		pct.add_theme_stylebox_override("panel", _panel_style(LINE, 2, Color(0.14, 0.10, 0.22), 8))
		pct.mouse_filter = Control.MOUSE_FILTER_IGNORE
		page.add_child(pct)
		var l := _label("", 20, TEXT)
		l.position = Vector2(0, 0)
		l.size = pct.size
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		pct.add_child(l)
		_slider_labels[key] = l
	# 효과음 미리 듣기
	_row_label(page, 3, "효과음 미리 듣기")
	_row_rule(page, 3)
	_preview_button = Button.new()
	_preview_button.text = tr("미리 듣기")
	_preview_button.position = Vector2(CONTROL_X, ROW_Y[3] + 2)
	_preview_button.size = Vector2(230, 56)
	_preview_button.toggle_mode = false
	_preview_button.add_theme_font_size_override("font_size", 20)
	UiStyle.menu_button(_preview_button)
	_preview_button.pressed.connect(_toggle_preview)
	page.add_child(_preview_button)
	# 줄바꿈은 직접 넣는다 (자동 줄바꿈은 이 폭에서 판 밖으로 나간 적이 있다)
	var desc := _label("", 15, DIM)
	_localize(func() -> void: desc.text = tr("입고 → 줍기 → 적재 → 성공 효과음을") + "\n" + tr("순서대로 재생합니다. (1초 간격)"))
	desc.position = Vector2(CONTROL_X + 246, ROW_Y[3] + 6)
	desc.size = Vector2(300, 52)
	page.add_child(desc)
	var info := SettingsVisuals.IconView.new("info", WARN)
	info.position = Vector2(60, 398)
	info.size = Vector2(26, 26)
	page.add_child(info)
	var sound_note := _label("볼륨을 조정하면 즉시 적용되어 미리 들을 수 있습니다.", 16, TEXT)
	sound_note.position = Vector2(96, 396)
	sound_note.size = Vector2(760, 30)
	page.add_child(sound_note)


# ---------- 조작 탭 (읽기 전용) ----------

const MOUSE_ROWS := [
	{"title": "좌클릭", "color": GOLD, "lines": [
		"바닥 아이템 줍기 (범위 안에서)",
		"선반 · 전달 영역 클릭: 보자기 창 열기",
		"보자기 칸 클릭: 고르기 (다시 누르면 해제, 여러 개 고르기)",
		"빈 칸 클릭: 고른 것 모두 해제",
	]},
	{"title": "드래그", "color": Color(0.75, 0.70, 0.95), "lines": [
		"고른 아이템을 끌어서 다른 칸으로 옮기기",
	]},
	{"title": "우클릭", "color": Color(0.55, 0.85, 0.75), "lines": [
		"보자기 열기 / 닫기",
	]},
]


func _build_controls(page: Control) -> void:
	_section_header(page, "키보드 조작", Vector2(24, 12))
	_keyboard = SettingsVisuals.KeyboardView.new()
	_keyboard.position = Vector2(24, 48)
	page.add_child(_keyboard)
	_build_legend(page, Vector2(616, 48))
	_section_header(page, "마우스 조작", Vector2(24, 300))
	var mouse := SettingsVisuals.IconView.new("mouse", SettingsVisuals.C_MOUSE)
	mouse.accent = Color(0.24, 0.18, 0.36)
	mouse.highlight = 0
	mouse.position = Vector2(34, 334)
	mouse.size = Vector2(72, 92)
	page.add_child(mouse)
	for idx in MOUSE_ROWS.size():
		var col: Dictionary = MOUSE_ROWS[idx]
		# 좌클릭 (왼쪽 열), 드래그 (오른쪽 열 위), 우클릭 (오른쪽 열 아래, 보자기 열기 · 닫기, FIX-01 P01)
		var x := 146.0 if idx == 0 else 606.0
		var y := 404.0 if idx == 2 else 334.0
		var chip := Panel.new()
		chip.position = Vector2(x, y)
		chip.size = Vector2(118, 34)
		chip.add_theme_stylebox_override("panel", _panel_style(col["color"], 2, Color(0.14, 0.10, 0.22), 17))
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		page.add_child(chip)
		var chip_text := _label(col["title"], 17, col["color"])
		chip_text.size = chip.size
		chip_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		chip_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		chip.add_child(chip_text)
		var lines := _label("", 14, TEXT)
		lines.position = Vector2(x, y + 42.0)
		lines.size = Vector2(440 if col["title"] == "좌클릭" else 270, 60)
		var source: Array = col["lines"]
		_localize(func() -> void:
			var bullets: Array[String] = []
			for line in source:
				bullets.append("・ " + tr(line))
			lines.text = "\n".join(bullets))
		lines.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		page.add_child(lines)
	var wasd := _label("이동은 WASD와 방향키를 모두 지원합니다.", 15, GOLD)
	wasd.position = Vector2(616, 296)
	wasd.size = Vector2(262, 50)
	wasd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(wasd)


func _build_legend(page: Control, at: Vector2) -> void:
	var rows := [
		[SettingsVisuals.C_MOVE, "이동 (WASD 또는 방향키)"],
		[SettingsVisuals.C_ACTION, "Space 줍기 · E 창 · Shift 대시"],
		[SettingsVisuals.C_SKILL, "1~4 마법 (스킬)"],
		[SettingsVisuals.C_MENU, "Esc 메뉴 · R 리롤 · Enter 확인 · 넘기기"],
		[SettingsVisuals.C_UI, "Tab 메뉴 항목 이동"],
		[SettingsVisuals.C_UNUSED, "흐린 글자: 사용하지 않는 키"],
	]
	for i in rows.size():
		var swatch := Panel.new()
		swatch.position = Vector2(at.x, at.y + 4 + i * 36)
		swatch.size = Vector2(22, 22)
		swatch.add_theme_stylebox_override("panel", _panel_style(rows[i][0], 2, rows[i][0].darkened(0.55), 5))
		swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		page.add_child(swatch)
		var l := _label(rows[i][1], 14, TEXT)
		l.position = Vector2(at.x + 32, at.y + i * 36)
		l.size = Vector2(262, 30)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		page.add_child(l)
		_legend_rows.append(l)


func _section_header(page: Control, text: String, at: Vector2) -> void:
	var l := _label(text, 18, GOLD)
	l.position = at
	l.size = Vector2(300, 28)
	page.add_child(l)
	var rule := ColorRect.new()
	rule.color = LINE
	rule.position = Vector2(at.x, at.y + 30)
	rule.size = Vector2(840, 1)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(rule)


# ---------- 공통 조각 ----------

func _row_label(page: Control, row: int, text: String) -> void:
	var arrow := SettingsVisuals.IconView.new("arrow", Color(0.6, 0.52, 0.85))
	arrow.position = Vector2(26, ROW_Y[row] + 14)
	arrow.size = Vector2(18, 18)
	page.add_child(arrow)
	var l := _label(text, 19, TEXT)
	l.position = Vector2(ROW_LABEL_X, ROW_Y[row] + 10)
	l.size = Vector2(230, 34)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	page.add_child(l)


func _row_rule(page: Control, row: int) -> void:
	var rule := ColorRect.new()
	rule.color = LINE
	rule.position = Vector2(24, ROW_Y[row] + 66)
	rule.size = Vector2(840, 1)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(rule)


func _dropdown(page: Control, at: Vector2, size: Vector2) -> OptionButton:
	var ob := OptionButton.new()
	ob.position = at
	ob.size = size
	ob.custom_minimum_size = size
	ob.add_theme_font_size_override("font_size", 18)
	_style_dropdown(ob)
	page.add_child(ob)
	return ob


func _segment(page: Control, at: Vector2, text: String, size := Vector2(110, 40)) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.position = at
	b.size = size
	b.add_theme_font_size_override("font_size", 18)
	_style_segment(b)
	page.add_child(b)
	return b


func _localize(apply: Callable) -> void:
	apply.call()
	_relocalize.append(apply)


## 번역한 글자가 max_width 를 넘으면 기본 크기에서 줄여 한 줄에 다 보이게 한다
func _fit_font(l: Label, base: int, max_width: float) -> void:
	var font := l.get_theme_font("font")
	var size := base
	while size > 10 and font.get_string_size(tr(l.text), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > max_width:
		size -= 1
	l.add_theme_font_size_override("font_size", size)
	l.size.x = max_width


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _panel_style(border: Color, width: int, bg: Color, radius := 14) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(radius)
	return sb


func _style_tab(b: Button) -> void:
	var normal := _panel_style(Color(0.42, 0.34, 0.60), 2, Color(0.15, 0.11, 0.23), 12)
	var selected := _panel_style(GOLD, 3, Color(0.36, 0.20, 0.52), 12)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", normal)
	b.add_theme_stylebox_override("pressed", selected)
	b.add_theme_stylebox_override("focus", selected)
	b.add_theme_color_override("font_color", DIM)
	b.add_theme_color_override("font_pressed_color", GOLD)
	b.add_theme_color_override("font_hover_color", TEXT)


func _style_segment(b: Button) -> void:
	var normal := _panel_style(Color(0.42, 0.34, 0.60), 2, Color(0.17, 0.13, 0.27), 10)
	var selected := _panel_style(GOLD, 3, Color(0.30, 0.20, 0.45), 10)
	var disabled := _panel_style(Color(0.30, 0.26, 0.40), 2, Color(0.12, 0.10, 0.17), 10)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", normal)
	b.add_theme_stylebox_override("focus", selected)
	b.add_theme_stylebox_override("pressed", selected)
	b.add_theme_stylebox_override("disabled", disabled)
	b.add_theme_color_override("font_color", DIM)
	b.add_theme_color_override("font_pressed_color", GOLD)
	b.add_theme_color_override("font_disabled_color", Color(0.42, 0.38, 0.52))


func _style_dropdown(ob: OptionButton) -> void:
	var normal := _panel_style(Color(0.62, 0.52, 0.86), 2, Color(0.18, 0.14, 0.28), 10)
	var focus := _panel_style(GOLD, 3, Color(0.22, 0.16, 0.34), 10)
	for sb: StyleBoxFlat in [normal, focus]:
		sb.content_margin_left = 16
		sb.content_margin_right = 36
	ob.add_theme_stylebox_override("normal", normal)
	ob.add_theme_stylebox_override("hover", focus)
	ob.add_theme_stylebox_override("focus", focus)
	ob.add_theme_stylebox_override("pressed", focus)
	ob.add_theme_stylebox_override("disabled", _panel_style(Color(0.35, 0.31, 0.45), 2, Color(0.14, 0.12, 0.2), 10))
	ob.add_theme_color_override("font_color", TEXT)
	ob.add_theme_color_override("font_disabled_color", Color(0.46, 0.42, 0.56))
	ob.get_popup().add_theme_font_size_override("font_size", 18)


func _style_slider(sl: HSlider) -> void:
	var track := _panel_style(Color(0.42, 0.34, 0.60), 1, Color(0.20, 0.16, 0.30), 8)
	var fill := _panel_style(GOLD, 0, Color(0.98, 0.88, 0.55), 8)
	sl.add_theme_stylebox_override("slider", track)
	sl.add_theme_stylebox_override("grabber_area", fill)
	sl.add_theme_stylebox_override("grabber_area_highlight", fill)
	sl.add_theme_stylebox_override("focus", _panel_style(GOLD, 2, Color(0, 0, 0, 0), 8))
	sl.add_theme_icon_override("grabber", load(ART + "slider_grabber.png"))
	sl.add_theme_icon_override("grabber_highlight", load(ART + "slider_grabber_focus.png"))


func _screen_size() -> Vector2i:
	var size := Vector2i(3840, 2160)
	if DisplayServer.get_name() != "headless":
		var real := DisplayServer.screen_get_size()
		if real.x > 0 and real.y > 0:
			size = real
	return size


# ---------- 값 · 적용 · 되돌리기 ----------

func show_panel() -> void:
	# 열 때마다 화면 전체로 맞춘다
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = get_viewport_rect().size
	z_index = 50
	_stop_preview()
	_screen_pending = false
	_esc_armed = false
	_draft = SettingsService.saved_values()
	_set_status("", Color.WHITE)
	_select_tab(TAB_DISPLAY)
	show()
	_refresh()
	_focus_tab(TAB_DISPLAY)


## 편집 중인 값 (테스트 · 확인용)
func draft() -> Dictionary:
	return _draft


## 적용하지 않은 변경이 있는가 (마지막 저장값과 비교)
func is_dirty() -> bool:
	return not _draft.is_empty() and _draft != SettingsService.saved_values()


## 화면 확인 (15초) 을 기다리는 중인가
func screen_confirm_pending() -> bool:
	return _screen_pending


func set_draft_value(key: String, value: Variant) -> void:
	_draft[key] = value
	_esc_armed = false
	_set_status("", Color.WHITE)
	_refresh()


## 현재 탭의 값만 기본값으로 돌린다 (적용 전에는 저장하지 않는다). 조작 탭에는 버튼이 없다
func reset_defaults() -> void:
	if _screen_pending:
		return
	var d := SettingsService.defaults()
	var keys: Array = []
	match _tab:
		TAB_DISPLAY:
			keys = ["display_mode", "window_size", "vsync", "max_fps", "language"]
		TAB_SOUND:
			keys = VOLUME_KEYS
		_:
			return
	for k in keys:
		_draft[k] = d[k]
	_esc_armed = false
	if _tab == TAB_SOUND:
		_preview_volumes()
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
	_screen_timer.start()
	_set_status("", Color.WHITE)
	_refresh()


func _on_screen_tick() -> void:
	_screen_left -= 1
	if _screen_left <= 0:
		_reject_screen(true)
	else:
		_refresh()


## 확인: 임시 적용한 값을 저장한다
func _confirm_screen() -> void:
	if not _screen_pending:
		return
	_end_screen_wait()
	SettingsService.save_settings()
	_draft = SettingsService.saved_values()
	_refresh()
	_set_status(tr("적용함"), OK_COLOR)


## 되돌리기 · 시간 초과 · ESC: 화면을 이전 값으로 돌린다. 저장하지 않고, 편집 중인 값은 남겨 다시 적용할 수 있게 한다
func _reject_screen(_timeout: bool) -> void:
	if not _screen_pending:
		return
	_end_screen_wait()
	SettingsService.apply_temp(_screen_prev)
	_refresh()
	_set_status(tr("화면 설정을 이전 값으로 되돌렸어요"), WARN)


func _end_screen_wait() -> void:
	_screen_timer.stop()
	_screen_pending = false


## PLAY-SETTINGS-R03 P03: ESC. 첫 입력은 변경 취소 (창 유지), 두 번째 입력은 버리고 닫기. 바꾼 값이 없으면 바로 닫는다
func _on_esc_pressed() -> void:
	if _esc_armed or not (is_dirty() or _screen_pending):
		discard_and_close()
		return
	if _screen_pending:
		_reject_screen(false)
	_stop_preview()
	_draft = SettingsService.saved_values()
	SettingsService.revert_to_saved()
	_esc_armed = true
	_set_status(tr("변경 사항을 취소했어요. 한 번 더 누르면 닫아요"), WARN)
	_refresh()


## 버리고 닫기: 마지막 저장값으로 되돌린 뒤 닫는다 (음량 미리 듣기 값도 복원)
func discard_and_close() -> void:
	_draft = {}
	_screen_timer.stop()
	_screen_pending = false
	SettingsService.revert_to_saved()
	_close()


## 확인 없이 버리고 닫는다 (테스트 · 외부 호출용)
func cancel() -> void:
	discard_and_close()


func next_tab(step: int) -> void:
	_select_tab(posmod(_tab + step, TABS.size()))


func current_tab() -> int:
	return _tab


func focused_tab_first() -> Control:
	match _tab:
		TAB_SOUND:
			return _sliders["master_volume"]
		TAB_CONTROLS:
			return _keyboard
		_:
			return _display_mode


## 탭 선택: 내용만 바뀐다. 떠난 탭의 미리 듣기는 끈다. 설명 패널만 탭에 맞춰 바뀐다
func _select_tab(i: int) -> void:
	if _tab != i:
		_stop_preview()
	_tab = i
	for k in _tab_buttons.size():
		_tab_buttons[k].set_pressed_no_signal(k == i)
	for k in _pages.size():
		_pages[k].visible = k == i
	_side_icon.kind = SIDE_ICONS[i]
	_side_title.text = tr(SIDE_TEXT[i][0])
	_side_text.text = tr(SIDE_TEXT[i][1])
	_side_icon.queue_redraw()
	if _display_mode != null:
		_refresh()
		if visible:
			_focus_tab(i)


## PLAY-FIX-02-P02/P03: 확인 상태 (닫기 확인 · 화면 확인) 동안 포커스는 하단 버튼 안에서만 돈다.
## 진입 시 기존 포커스를 기억하고 안전한 버튼 (되돌리기 · 취소) 으로 옮기며, 끝나면 기억한 곳으로 되돌린다
func _modal_active() -> bool:
	return _screen_pending


## PLAY-FIX-02-P02-R02: 배경 설정 입력 차단 레이어. 무대 전체를 덮되 하단 버튼은 그 위에 올려 계속 누를 수 있게 한다
func _build_mouse_gate() -> void:
	_mouse_gate = Control.new()
	_mouse_gate.position = Vector2.ZERO
	_mouse_gate.size = STAGE_SIZE
	_mouse_gate.mouse_filter = Control.MOUSE_FILTER_STOP
	_mouse_gate.visible = false
	_stage.add_child(_mouse_gate)
	for b in [_reset_button, _cancel_button, _apply_button]:
		b.move_to_front()


## 확인 상태 진입 · 종료 때 배경 마우스 입력을 켜고 끈다. 진입 시 눌려 있던 버튼은 발화 없이 취소하고 열린 목록은 닫는다.
## 슬라이더는 편집을 막아 드래그 중 값이 더 바뀌지 않게 하고, 종료 때 다시 연다
func _set_modal_mouse(blocked: bool) -> void:
	_mouse_gate.visible = blocked
	var content: Array = []
	_collect_content_buttons(_stage, content)
	for b: BaseButton in content:
		if blocked:
			# Godot 4 에는 눌림 취소 함수가 없어, 비활성 토글로 눌린 상태를 풀고 발화 없이 되돌린다
			b.disabled = true
			b.disabled = false
			if b is OptionButton:
				(b as OptionButton).get_popup().hide()
	for key in _sliders:
		_sliders[key].editable = not blocked


func _collect_content_buttons(node: Node, out: Array) -> void:
	for c in node.get_children():
		if c is BaseButton and not _is_bottom_button(c):
			out.append(c)
		_collect_content_buttons(c, out)


func _is_bottom_button(c: Control) -> bool:
	return c != null and (c == _reset_button or c == _cancel_button or c == _apply_button)


func _modal_buttons() -> Array:
	var out: Array = []
	for b: Button in [_reset_button, _cancel_button, _apply_button]:
		if b.visible and not b.disabled:
			out.append(b)
	return out


func _can_hold_focus(c: Control) -> bool:
	return is_instance_valid(c) and c.is_visible_in_tree() and c.focus_mode != Control.FOCUS_NONE and c.get("disabled") != true


func _sync_modal_focus() -> void:
	var active := _modal_active()
	if active and not _modal_was_active:
		var owner := get_viewport().gui_get_focus_owner()
		_focus_before_modal = null if _is_bottom_button(owner) else owner
		var first: Button = _reset_button if _reset_button.visible else _cancel_button
		_set_modal_mouse(true)
		first.grab_focus()
	elif not active and _modal_was_active:
		_set_modal_mouse(false)
		var target := _focus_before_modal
		_focus_before_modal = null
		if not _can_hold_focus(target):
			target = focused_tab_first()
		target.grab_focus()
	_modal_was_active = active


func _cycle_modal_focus(step: int) -> void:
	var buttons := _modal_buttons()
	if buttons.is_empty():
		return
	var idx := buttons.find(get_viewport().gui_get_focus_owner())
	var next_i := posmod(idx + step, buttons.size()) if idx >= 0 else (0 if step > 0 else buttons.size() - 1)
	buttons[next_i].grab_focus()


func _focus_tab(i: int) -> void:
	if _display_mode == null:
		return
	focused_tab_first().call_deferred("grab_focus")


## 화면 · 사운드 탭의 값을 그림 (검사 · 테스트 · 캡처 공용)
func _refresh() -> void:
	if _draft.is_empty() or _display_mode == null:
		return
	# 하단 버튼: 화면 확인 대기 / 평소 에 따라 같은 자리의 글자를 바꾼다 (자리 이동 없음)
	var pending := _screen_pending
	_reset_button.visible = _tab != TAB_CONTROLS and not pending
	if pending:
		_cancel_button.text = tr("되돌리기")
		_apply_button.text = tr("확인") + " (%d)" % _screen_left
		_cancel_button.disabled = false
		_apply_button.disabled = false
		_reset_button.visible = false
		_set_status(tr("화면 모드나 해상도 변경 후 15초 이내에 확인하지 않으면 이전 설정으로 돌아갑니다."), WARN)
		_dirty_dot.visible = false
	else:
		_reset_button.text = tr("기본값 복원")
		_cancel_button.text = tr("취소")
		_apply_button.text = tr("적용")
		_apply_button.disabled = not is_dirty()
		_cancel_button.disabled = false
		if _status.text == "" and is_dirty():
			_set_status(tr("적용하지 않은 변경 있음"), WARN)
	_sync_modal_focus()
	# 화면 탭
	_display_mode.select(int(_draft["display_mode"]))
	var windowed := SettingsService.uses_window_size(int(_draft["display_mode"]))
	_window_size.disabled = not windowed or _size_ids.is_empty() or pending
	if not _size_ids.is_empty():
		_window_size.select(maxi(_size_ids.find(int(_draft["window_size"])), 0))
	_display_mode.disabled = pending
	_vsync_on.set_pressed_no_signal(bool(_draft["vsync"]))
	_vsync_off.set_pressed_no_signal(not bool(_draft["vsync"]))
	var locked := bool(_draft["vsync"])
	# PLAY-FIX-02-P01: 비활성 (disabled) 버튼도 grab_focus · Tab 으로 포커스를 받는다. 순회에서 빼려면 포커스 모드를 끈다.
	# 포커스를 든 FPS 버튼이 잠기면 VSync 버튼으로 옮긴다
	var owner := get_viewport().gui_get_focus_owner()
	if locked and owner != null and _fps_buttons.has(owner):
		_vsync_on.grab_focus()
	for i in _fps_buttons.size():
		var b: Button = _fps_buttons[i]
		b.set_pressed_no_signal(SettingsService.FPS_CHOICES[i] == int(_draft["max_fps"]))
		b.disabled = locked
		b.focus_mode = Control.FOCUS_NONE if locked else Control.FOCUS_ALL
	_language.select(SettingsService.LANGUAGES.find(_draft["language"]))
	_lock_note.text = _lock_text()
	# 사운드 탭
	for key in _sliders:
		_sliders[key].set_value_no_signal(float(_draft[key]) * 100.0)
		_slider_labels[key].text = "%d%%" % int(round(float(_draft[key]) * 100.0))
	# 조작 탭: 실제 기본 키 기준 배열 · 범례
	_keyboard.binds = _draft["keys"]
	_keyboard.queue_redraw()
	for relocalize in _relocalize:
		relocalize.call()
	for i in TABS.size():
		_tab_buttons[i].text = tr(TABS[i])
	_side_title.text = tr(SIDE_TEXT[_tab][0])
	_side_text.text = tr(SIDE_TEXT[_tab][1])


func _set_status(text: String, color: Color) -> void:
	_status.text = text
	_status.add_theme_color_override("font_color", color)
	if _dirty_dot != null:
		_dirty_dot.visible = text == tr("적용하지 않은 변경 있음")
	_style_confirm()


## 확인 대기 · 취소 안내 중에는 상태줄을 양피지 판으로, 되돌리기는 양피지 버튼으로 보인다 (동작은 그대로)
func _style_confirm() -> void:
	var framed := _status.text != "" and (_screen_pending or _esc_armed)
	_status_plate.visible = framed
	_status.position = STATUS_RECT.position + (Vector2(12, 0) if framed else Vector2.ZERO)
	_status.size = STATUS_RECT.size - (Vector2(24, 0) if framed else Vector2.ZERO)
	if framed:
		_status.add_theme_color_override("font_color", PopupStyle.INK)
	if _screen_pending:
		PopupStyle.skin(_cancel_button, "secondary")
	elif _cancel_button.has_node(PopupStyle.PLATE_NAME):
		PopupStyle.unskin(_cancel_button)
		UiStyle.menu_button(_cancel_button)


func _preview_volumes() -> void:
	SettingsService.preview_volumes(float(_draft["master_volume"]), float(_draft["bgm_volume"]), float(_draft["sfx_volume"]))


# ---------- 미리 듣기 ----------

func _toggle_preview() -> void:
	if _preview_on:
		_stop_preview()
		return
	_preview_on = true
	_preview_index = 0
	_preview_button.text = tr("정지")
	_play_preview_step()
	_preview_timer.start()


## 한 효과음 재생. 이전 재생이 남아 있으면 먼저 끊어 같은 순간의 중첩을 막는다
func _play_preview_step() -> void:
	if _preview_token != 0:
		BgmService.stop_sfx_token(_preview_token)
	_preview_token = BgmService.play_sfx_token(PREVIEW_EVENTS[_preview_index])
	_preview_index = (_preview_index + 1) % PREVIEW_EVENTS.size()


func _stop_preview() -> void:
	if _preview_timer != null:
		_preview_timer.stop()
	if _preview_token != 0:
		BgmService.stop_sfx_token(_preview_token)
	_preview_token = 0
	_preview_on = false
	if _preview_button != null:
		_preview_button.text = tr("미리 듣기")


# ---------- 닫기 · 입력 ----------

func _close() -> void:
	_stop_preview()
	_screen_timer.stop()
	_screen_pending = false
	_modal_was_active = false
	_focus_before_modal = null
	_set_modal_mouse(false)
	closed_frame = Engine.get_process_frames()
	closed_by_esc_frame = closed_frame
	hide()
	closed.emit()


func _exit_tree() -> void:
	_stop_preview()


## 화면 · 탭 · 버튼의 현재 사각형 (검수용 좌표 표). 논리 좌표 (1280×720) 기준
func layout_rects() -> Dictionary:
	return {
		"title": TITLE_RECT, "tab_0": TAB_RECTS[0], "tab_1": TAB_RECTS[1], "tab_2": TAB_RECTS[2],
		"panel": PANEL_RECT, "side": SIDE_RECT,
		"reset": RESET_RECT, "cancel": CANCEL_RECT, "apply": APPLY_RECT,
	}


func _input(event: InputEvent) -> void:
	if DebugMenu.blocking():
		return
	if not visible or not (event is InputEventKey) or not event.pressed:
		return
	# PLAY-SETTINGS-R03 P01: 음량 조절 항목에 포커스가 있으면 A · D · 좌우 방향키로 5씩 조절 (0~100, 키 반복 포함)
	var volume := _focused_volume_slider()
	if volume != null and not _modal_active() and (VOLUME_DOWN_KEYS + VOLUME_UP_KEYS).has(event.keycode):
		var dir := -1 if VOLUME_DOWN_KEYS.has(event.keycode) else 1
		volume.value = clampf(volume.value + dir * VOLUME_STEP, volume.min_value, volume.max_value)
		get_viewport().set_input_as_handled()
		return
	# PLAY-FIX-02-P02: 설정창 활성 중 WASD · 방향키는 포커스 이동 · 슬라이더 · 선택 목록 값 변경 · 뒤쪽 게임 이동 어디에도 전달하지 않는다.
	# GUI 포커스 처리보다 먼저 소비하므로 전역 InputMap (P20) 은 건드리지 않는다. 키 반복 (echo) 도 막는다
	if NAV_BLOCK_KEYS.has(event.keycode):
		get_viewport().set_input_as_handled()
		return
	# PLAY-FIX-02-P02: 확인 중 Tab · Shift+Tab 은 하단 버튼 안에서만 돈다 (뒤쪽 설정창으로 넘어가지 않는다)
	if event.keycode == KEY_TAB and _modal_active():
		_cycle_modal_focus(-1 if event.shift_pressed else 1)
		get_viewport().set_input_as_handled()
		return
	if event.echo:
		return
	# Ctrl+Tab · Ctrl+Shift+Tab: 탭 전환. 확인 중에는 막는다
	if event.keycode == KEY_TAB and event.ctrl_pressed and not _modal_active():
		next_tab(-1 if event.shift_pressed else 1)
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if DebugMenu.blocking():
		return
	if not visible:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		# PLAY-SETTINGS-R03 P03: 길게 누르는 입력 반복 (echo) 은 무시한다. 한 번의 입력에 창이 연달아 닫히지 않게
		if event is InputEventKey and event.echo:
			return
		_on_esc_pressed()


## PLAY-SETTINGS-R03 P01: 포커스가 있는 음량 조절 슬라이더 (보이는 상태에서만)
func _focused_volume_slider() -> HSlider:
	var owner := get_viewport().gui_get_focus_owner()
	if owner == null:
		return null
	for key in VOLUME_KEYS:
		if _sliders.has(key) and _sliders[key] == owner and owner.is_visible_in_tree():
			return owner
	return null
