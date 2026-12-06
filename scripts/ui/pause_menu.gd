# 메뉴 (P 키 또는 ESC). 열면 게임이 멈추고 메뉴가 나온다: 계속하기 · 전체 화면 · 조작 안내 · 메인 메뉴로
# 레벨업 증강 선택으로 자동 멈춘 상태는 건드리지 않는다 (선택을 끝내야 풀린다)
class_name PauseMenu
extends CanvasLayer

## 조작 안내 표 (왼쪽: 동작, 오른쪽: 키). 다시 정한 키를 반영해서 매번 만든다 (KEY-06)
static func control_rows() -> Array:
	var k: Dictionary = SettingsService.keys if not SettingsService.keys.is_empty() else KeyBindings.defaults()
	var n := func(action: String) -> String: return KeyBindings.key_name(int(k[action]))
	return [
		["이동", "%s %s %s %s" % [n.call("move_up"), n.call("move_down"), n.call("move_left"), n.call("move_right")]],
		["대시 (스킬)", n.call("dash")],
		["줍기 · 선반에서 꺼내기", n.call("interact")],
		["선반 열기 · 닫기", n.call("open_shelf")],
		["선반 고르기", "%s%s %s · %s%s %s" % [n.call("move_up"), n.call("move_down"), TranslationServer.translate("칸"), n.call("move_left"), n.call("move_right"), TranslationServer.translate("아이템")]],
		["선반에서 표시", "%s (%s)" % [n.call("mark_item"), TranslationServer.translate("표시한 것은 한꺼번에")]],
		["칸에 넣기 (들고 있을 때)", "숫자 키 (보이는 칸 번호)"],
		["전달 선반에 넣기", n.call("drop_item")],
		["같은 아이템 찾기 (스킬)", n.call("find_same")],
		["던전 끝 증강 제안 (자동)", "←→ 고르기 · Enter 구매 · R 리롤 · Esc 넘기기"],
		["스킬 초기화 (스킬 화면)", "초기화 버튼 두 번 (단축키 없음)"],
		["메뉴", "P 또는 ESC"],
	]

var _user_paused := false
var _overlay: ColorRect
var _hint: Label
var _buttons: VBoxContainer
var _help: ScrollContainer
var _grid: GridContainer
var _codex: CodexPanel
var _codex_closed_frame := -1
var _back: Button
var _resume_button: Button
var _rebirth_button: Button
var _rebirth_armed := false


func _ready() -> void:
	layer = 7
	process_mode = Node.PROCESS_MODE_ALWAYS
	# 오른쪽 위 안내 (오른쪽 여백 32px 에 맞춘다)
	_hint = _corner_label("메뉴 (P · ESC)", 1098, 8)
	add_child(_hint)
	_overlay = ColorRect.new()
	# 메뉴 뒤 화면은 흐리게 (블러 + 어둡게). 뒤의 물건이나 퀘스트 위치를 읽을 수 없게 한다
	_overlay.material = ShaderMaterial.new()
	_overlay.material.shader = load("res://shaders/menu_blur.gdshader")
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.visible = false
	add_child(_overlay)
	# 모든 줄을 화면 가운데에 쌓는다 (글자와 버튼이 같은 중심선에 맞는다)
	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.offset_top = 140
	column.alignment = BoxContainer.ALIGNMENT_BEGIN
	column.add_theme_constant_override("separation", 10)
	_overlay.add_child(column)
	var title := _centered_label("메뉴", 36)
	column.add_child(title)
	_buttons = VBoxContainer.new()
	_buttons.custom_minimum_size = Vector2(280, 0)
	_buttons.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_buttons.add_theme_constant_override("separation", 8)
	column.add_child(_buttons)
	_resume_button = _add_button("계속하기 (P)", toggle)
	_add_button("전체 화면 전환", func() -> void: _toggle_fullscreen())
	_add_button("조작 안내", _show_help)
	_add_button("설정", _open_settings)
	# TODO: 도감은 아직 열지 않는다 (메뉴 버튼 숨김). 구현부 (_open_codex) 는 그대로 둔다
	# 메인 메뉴로: 진행은 마지막 저장 지점에서 이어진다 (튜토리얼에서도 나갈 수 있다)
	_add_button("메인 메뉴로", go_to_menu)
	# 환생: 이번 판을 끝내고 스킬 포인트를 받아 새로 시작한다 (튜토리얼에서는 없다)
	_rebirth_button = _add_button("환생 (포인트 받기)", _on_rebirth_pressed)
	_rebirth_button.visible = get_parent().get("auto_return") == null
	_help = ScrollContainer.new()
	_help.custom_minimum_size = Vector2(620, 300)
	_help.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_help.focus_mode = Control.FOCUS_NONE
	_help.visible = false
	column.add_child(_help)
	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.custom_minimum_size = Vector2(600, 0)
	_grid.add_theme_constant_override("h_separation", 24)
	_grid.add_theme_constant_override("v_separation", 6)
	_help.add_child(_grid)
	_fill_help()
	_back = Button.new()
	_back.text = "뒤로"
	_back.custom_minimum_size = Vector2(160, 44)
	_back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_back.visible = false
	_back.pressed.connect(_hide_help)
	column.add_child(_back)
	column.add_child(_centered_label("(마지막 자동 저장 이후 진행은 저장되지 않습니다)", 16))


func _centered_label(text: String, font_size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _corner_label(text: String, x: float, y: float) -> Label:
	var l := Label.new()
	l.text = text
	l.position = Vector2(x, y)
	l.size = Vector2(1248 - x, 24)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", 20)
	return l


func _add_button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(280, 44)
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.button(b)
	b.pressed.connect(action)
	_buttons.add_child(b)
	return b


func _fill_help() -> void:
	for c in _grid.get_children():
		c.queue_free()
	for row in control_rows():
		var k := Label.new()
		k.text = row[0]
		k.add_theme_font_size_override("font_size", 18)
		_grid.add_child(k)
		var v := Label.new()
		v.text = row[1]
		v.add_theme_font_size_override("font_size", 18)
		_grid.add_child(v)


func _show_help() -> void:
	_fill_help()
	_buttons.visible = false
	_help.visible = true
	_back.visible = true
	_back.call_deferred("grab_focus")


func _hide_help() -> void:
	_buttons.visible = true
	_help.visible = false
	_back.visible = false
	_resume_button.call_deferred("grab_focus")


func _toggle_fullscreen() -> void:
	SettingsService.toggle_fullscreen()  # 설정 (그래픽) 과 같은 값을 쓰고 저장한다


## 환생은 두 번 눌러 확정한다 (실수로 판을 잃지 않게)
func rebirth_allowed() -> bool:
	return DungeonManager.flow.dungeon_no >= 2


func _on_rebirth_pressed() -> void:
	if not rebirth_allowed():
		return
	if not _rebirth_armed:
		_rebirth_armed = true
		_rebirth_button.text = "정말 환생? 이번 판과 저장이 지워짐 · 한 번 더"
		return
	_rebirth_armed = false
	var fresh := MetaService.bank(EconomyManager.run_sp, EconomyManager.run_id, EconomyManager.run_rebirth)
	EconomyManager.set_run_sp(0)
	if fresh:
		MetaService.rebirth()
	SaveService.delete_save()
	go_to_menu()


func go_to_menu() -> void:
	# 진행 중 · 대기 중 긴급 요청을 정리한다 (사이렌 · 요청 타이머 · 실패 소리가 메인 메뉴로 넘어가지 않게, QA S-1).
	# 판 진행은 마지막 저장에서 이어지므로 여기서 지워도 된다
	DungeonManager.quests.clear_pending()
	DungeonManager.quests.quest = null
	MagicService.clear()  # 메인 메뉴로 나가면 지속 효과도 끊는다 (QA M-1)
	_user_paused = false
	KeyboardOnly.allow_mouse = false
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _process(_delta: float) -> void:
	# 도감이 열려 있으면 도감이 입력을 받는다
	if _codex != null and _codex.visible:
		return
	# 설정창이 열려 있으면 설정창이 입력을 받는다
	if _settings != null and _settings.visible:
		return
	if Input.is_action_just_pressed("pause"):
		# 도감을 방금 닫은 같은 입력은 메뉴를 다시 열지 않는다
		if Engine.get_process_frames() == _codex_closed_frame:
			return
		# 선반을 ESC 로 방금 닫은 같은 입력도 메뉴를 열지 않는다
		if Engine.get_process_frames() == ShelfPanel.closed_by_esc_frame:
			return
		# 증강 제안을 ESC 로 방금 넘긴 같은 입력도 메뉴를 열지 않는다
		if Engine.get_process_frames() == GrowthUi.closed_by_esc_frame:
			return
		# 설정창을 ESC 로 방금 닫은 같은 입력도 메뉴를 열지 않는다
		if Engine.get_process_frames() == SettingsPanel.closed_by_esc_frame:
			return
		# 조작 안내가 열려 있으면 P · ESC 는 안내만 닫는다
		if _help.visible:
			_hide_help()
			return
		toggle()


func _unhandled_input(event: InputEvent) -> void:
	if not _user_paused or not _help.visible:
		return
	if event.is_action_pressed("ui_down"):
		_help.scroll_vertical += 48
	elif event.is_action_pressed("ui_up"):
		_help.scroll_vertical -= 48
	else:
		return
	get_viewport().set_input_as_handled()


var _settings: SettingsPanel


func _open_settings() -> void:
	if _settings == null:
		_settings = SettingsPanel.new()
		add_child(_settings)
		_settings.closed.connect(func() -> void: _resume_button.call_deferred("grab_focus"))
	_settings.show_panel()


func _open_codex() -> void:
	if _codex == null:
		_codex = CodexPanel.new()
		add_child(_codex)
		_codex.closed.connect(func() -> void:
			_codex_closed_frame = Engine.get_process_frames()
			_resume_button.call_deferred("grab_focus"))
	_codex.show_panel()


func toggle() -> void:
	if not _user_paused:
		# 증강 선택 등 다른 이유로 멈춰 있으면 끼어들지 않는다
		if get_tree().paused:
			return
		_user_paused = true
		KeyboardOnly.allow_mouse = true  # 메뉴가 열려 있는 동안만 마우스 클릭 허용
		get_tree().paused = true
		_overlay.visible = true
		_hide_help()
		_rebirth_armed = false
		_rebirth_button.text = "환생 (포인트 받기)" if rebirth_allowed() else "환생 (던전 2 도달 후)"
		_rebirth_button.disabled = not rebirth_allowed()
		_resume_button.call_deferred("grab_focus")
	else:
		_user_paused = false
		KeyboardOnly.allow_mouse = false
		get_tree().paused = false
		_overlay.visible = false
