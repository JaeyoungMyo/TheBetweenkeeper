# 메뉴 (ESC). 열면 게임이 멈추고 메뉴가 나온다: 계속하기 · 설정 · 도감 · 메인 메뉴로 (전체 화면 · 조작 안내는 없다. 설정에서 바꾼다)
# 레벨업 증강 선택으로 자동 멈춘 상태는 건드리지 않는다 (선택을 끝내야 풀린다)
class_name PauseMenu
extends CanvasLayer

var _user_paused := false
var _overlay: ColorRect
var _buttons: VBoxContainer
var _codex: CodexPanel
var _codex_closed_frame := -1
var _resume_button: Button
var _rebirth_button: Button
var _rebirth_armed := false


func _ready() -> void:
	layer = 7
	process_mode = Node.PROCESS_MODE_ALWAYS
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
	_resume_button = _add_button("계속하기 (ESC)", toggle)
	_add_button("설정", _open_settings)
	_add_button("도감", _open_codex)
	# 메인 메뉴로: 진행은 마지막 저장 지점에서 이어진다 (튜토리얼에서도 나갈 수 있다)
	_add_button("메인 메뉴로", go_to_menu)
	# 환생: 이번 판을 끝내고 스킬 포인트를 받아 새로 시작한다 (튜토리얼에서는 없다)
	_rebirth_button = _add_button("환생 (포인트 받기)", _on_rebirth_pressed)
	_rebirth_button.visible = get_parent().get("auto_return") == null
	column.add_child(_centered_label("(마지막 자동 저장 이후 진행은 저장되지 않습니다)", 16))


func _centered_label(text: String, font_size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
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


## 환생은 두 번 눌러 확정한다 (실수로 판을 잃지 않게)
func rebirth_allowed() -> bool:
	if TrueEnding.blocks_settlement(EconomyManager.true_phase) or EconomyManager.true_locked:
		return false  # END-QA-02: 진엔딩 절차 중 환생 정산 금지 (핸들러 단계에서 막는다)
	return DungeonManager.flow.dungeon_no >= 2


func _on_rebirth_pressed() -> void:
	if not rebirth_allowed():
		return
	if not _rebirth_armed:
		_rebirth_armed = true
		_rebirth_button.text = "정말 환생? 이번 판과 저장이 지워짐 · 한 번 더"
		_style_rebirth(true)
		return
	_rebirth_armed = false
	if not SaveService.settle_complete(EconomyManager.run_sp, EconomyManager.run_id, EconomyManager.run_rebirth, true):
		_rebirth_button.text = tr("정산을 저장하지 못했어요. 판은 보존되었습니다")
		return
	EconomyManager.set_run_sp(0)
	go_to_menu(false)


## 확인 대기 (와 정산 실패 안내) 동안만 중요 경고 모양: 와인색 판 + 금테 + 느낌표
func _style_rebirth(warning: bool) -> void:
	if warning:
		PopupStyle.skin(_rebirth_button, "danger")
	else:
		PopupStyle.unskin(_rebirth_button)
		UiStyle.button(_rebirth_button)
	PopupStyle.mark_danger(_rebirth_button, warning, false)  # 금테는 선택 상태 그림이 그린다


func go_to_menu(save_sleep := true) -> void:
	if save_sleep:
		SaveService.save_v22_sleep()
	# 진행 중 · 대기 중 긴급 요청을 정리한다 (사이렌 · 요청 타이머 · 실패 소리가 메인 메뉴로 넘어가지 않게, QA S-1).
	# 판 진행은 마지막 저장에서 이어지므로 여기서 지워도 된다
	DungeonManager.quests.clear_pending()
	DungeonManager.quests.quest = null
	MagicService.clear()  # 메인 메뉴로 나가면 지속 효과도 끊는다 (QA M-1)
	_user_paused = false
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _process(_delta: float) -> void:
	if DebugMenu.blocking():
		return  # 디버그 메뉴가 열려 있으면 ESC 로 일시정지 메뉴를 열지 않는다
	# 도감이 열려 있으면 도감이 입력을 받는다
	if _codex != null and _codex.visible:
		return
	# 설정창이 열려 있으면 설정창이 입력을 받는다
	if _settings != null and _settings.visible:
		return
	if Input.is_action_just_pressed("pause"):
		if Engine.get_process_frames() == DebugMenu.handled_escape_frame:
			return
		# 도감을 방금 닫은 같은 입력은 메뉴를 다시 열지 않는다
		if Engine.get_process_frames() == _codex_closed_frame:
			return
		# 증강 제안을 ESC 로 방금 넘긴 같은 입력도 메뉴를 열지 않는다
		if Engine.get_process_frames() == GrowthUi.closed_by_esc_frame:
			return
		# 설정창을 ESC 로 방금 닫은 같은 입력도 메뉴를 열지 않는다
		if Engine.get_process_frames() == SettingsPanel.closed_by_esc_frame:
			return
		toggle()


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


## 계속할 수 있는지. 정산 기록이 남아 있으면 (지급은 됐는데 정리가 끝나지 않았다) 판을 이어 가지 않는다 (P0-02 2차)
func can_resume() -> bool:
	return SaveService.settlement_state()["state"] == "none"  # 정산 기록이 있거나 깨졌으면 계속하기 차단


func toggle() -> void:
	if _user_paused and not can_resume():
		_rebirth_button.text = tr("정산을 마치기 전에는 계속할 수 없어요. 환생으로 정산을 다시 시도해 주세요")
		return
	if not _user_paused:
		# 증강 선택 등 다른 이유로 멈춰 있으면 끼어들지 않는다
		if get_tree().paused:
			return
		_user_paused = true
		get_tree().paused = true
		_overlay.visible = true
		_rebirth_armed = false
		_style_rebirth(false)
		_rebirth_button.text = "환생 (포인트 받기)" if rebirth_allowed() else "환생 (던전 2 도달 후)"
		_rebirth_button.disabled = not rebirth_allowed()
		_resume_button.call_deferred("grab_focus")
	else:
		_user_paused = false
		get_tree().paused = false
		_overlay.visible = false
