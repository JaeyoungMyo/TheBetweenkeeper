# 메인 메뉴: 새 게임 / 이어하기 / 튜토리얼 (튜토리얼 완료 표시)
extends Control

const GAME_SCENE := "res://scenes/game/game.tscn"
const TUTORIAL_SCENE := "res://scenes/storage/tutorial_storage.tscn"


func _ready() -> void:
	# 화면 전체 (배경 그림과 가운데 정렬의 기준). 부모 크기에 기대지 않고 뷰포트 크기를 쓴다
	position = Vector2.ZERO
	size = get_viewport_rect().size
	set_anchors_preset(Control.PRESET_FULL_RECT)
	KeyboardOnly.allow_mouse = true  # 메인 메뉴는 마우스로도 누를 수 있다
	tree_exiting.connect(func() -> void: KeyboardOnly.allow_mouse = false)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	# 배경 그림 (화면을 꽉 채우고, 메뉴 글자가 읽히도록 어두운 막을 한 겹 덮는다)
	var bg := TextureRect.new()
	bg.texture = load("res://art/main_bg/main_bg.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var shade := ColorRect.new()
	shade.color = Color(0.06, 0.04, 0.1, 0.45)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var box := VBoxContainer.new()
	box.position = Vector2(500, 200)
	box.custom_minimum_size = Vector2(280, 0)
	add_child(box)
	var title := Label.new()
	title.text = "아공간 관리인"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 40)
	box.add_child(title)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 30)
	box.add_child(spacer)
	box.add_child(_button("새 게임", _new_game))
	var cont := _button("이어하기", _continue)
	cont.disabled = not SaveService.has_save()
	box.add_child(cont)
	_skill_button = _button("", _open_skills)
	box.add_child(_skill_button)
	_refresh_skill_button()
	_codex_button = _button("도감", _open_codex)
	box.add_child(_codex_button)
	var done := "  ✔ 완료" if SaveService.tutorial_done_saved() else ""
	box.add_child(_button("튜토리얼" + done, _tutorial))
	box.add_child(_button("게임 종료", _quit))
	_focus_first_button(box)


func _focus_first_button(box: Node) -> void:
	for c in box.get_children():
		if c is Button and not c.disabled:
			c.call_deferred("grab_focus")
			return


## 스킬 화면: 메인 메뉴 위에 덮어서 연다
var _skills: SkillPanel


var _skill_button: Button


func _refresh_skill_button() -> void:
	_skill_button.text = "스킬 (포인트 %d)" % MetaService.points


func _open_skills() -> void:
	if _skills == null:
		_skills = SkillPanel.new()
		add_child(_skills)
		_skills.closed.connect(_on_skills_closed)
	_skills.show_panel()


## 도감: 얻은 아이템 · 스킬 · 증강을 보는 화면
var _codex: CodexPanel
var _codex_button: Button


func _open_codex() -> void:
	if _codex == null:
		_codex = CodexPanel.new()
		add_child(_codex)
		_codex.closed.connect(func() -> void: _codex_button.call_deferred("grab_focus"))
	_codex.show_panel()


func _on_skills_closed() -> void:
	_refresh_skill_button()
	_skill_button.call_deferred("grab_focus")


func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(280, 48)
	b.pressed.connect(action)
	return b


func _new_game() -> void:
	SaveService.delete_save()
	SaveService.village_visits = 0
	SaveService.tutorial_done = false
	EconomyManager.reset_run()
	ItemManager.reset_run()
	DungeonManager.reset_run()
	GameSession.continue_requested = false
	get_tree().change_scene_to_file(GAME_SCENE)


func _continue() -> void:
	GameSession.continue_requested = true
	get_tree().change_scene_to_file(GAME_SCENE)


func _tutorial() -> void:
	GameSession.continue_requested = false
	get_tree().change_scene_to_file(TUTORIAL_SCENE)


func _quit() -> void:
	get_tree().quit()
