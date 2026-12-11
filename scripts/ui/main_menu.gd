# 메인 메뉴: 새 게임 / 이어하기 / 튜토리얼 (튜토리얼 완료 표시)
extends Control

const GAME_SCENE := "res://scenes/game/game.tscn"
const TUTORIAL_SCENE := "res://scenes/storage/tutorial_storage.tscn"


func _ready() -> void:
	# 화면 전체 (배경 그림과 가운데 정렬의 기준). 부모 크기에 기대지 않고 뷰포트 크기를 쓴다
	position = Vector2.ZERO
	size = get_viewport_rect().size
	set_anchors_preset(Control.PRESET_FULL_RECT)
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
	# 타이틀 로고: 화면 위쪽 가운데 (가로 420)
	var logo := TextureRect.new()
	logo.name = "title-logo"
	logo.texture = load("res://art/ui/title_logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.anchor_left = 0.5
	logo.anchor_right = 0.5
	logo.offset_left = -210
	logo.offset_right = 210
	logo.offset_top = 24
	logo.offset_bottom = 260
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(logo)
	box.position = Vector2(500, 290)
	box.custom_minimum_size = Vector2(280, 0)
	box.add_theme_constant_override("separation", 8)  # 버튼 사이 간격 (48px 버튼 + 8px)
	add_child(box)
	# 순서: 자주 쓰는 것 위로 (이어하기 → 새 게임 → 스킬 → 도감 → 튜토리얼 → 설정 → 게임 종료)
	var cont := _button("이어하기", _continue)
	cont.disabled = not SaveService.has_save()
	box.add_child(cont)
	box.add_child(_button("새 게임", _new_game))
	_skill_button = _button("", _open_skills)
	box.add_child(_skill_button)
	_refresh_skill_button()
	# 도감: 얻은 아이템 · 스킬 · 증강 (0.5.0 에 다시 열었다)
	_codex_button = _button("도감", _open_codex)
	box.add_child(_codex_button)
	_tutorial_button = _button("", _tutorial)
	box.add_child(_tutorial_button)
	_refresh_texts()
	SettingsService.changed.connect(_refresh_texts)
	tree_exiting.connect(func() -> void: SettingsService.changed.disconnect(_refresh_texts))
	_settings_button = _button("설정", _open_settings)
	box.add_child(_settings_button)
	box.add_child(_button("게임 종료", _quit))
	_focus_first_button(box)
	if OS.is_debug_build():
		_open_debug()  # F1 은 DebugMenu 가 받는다 (패널은 처음에 숨김)


func _focus_first_button(box: Node) -> void:
	for c in box.get_children():
		if c is Button and not c.disabled:
			c.call_deferred("grab_focus")
			return


## 스킬 화면: 메인 메뉴 위에 덮어서 연다
var _skills: SkillPanel


var _skill_button: Button
var _tutorial_button: Button


## 언어를 바꾸면 조합한 문구 (포인트 수, 완료 표시) 를 다시 만든다
func _refresh_texts() -> void:
	_refresh_skill_button()
	var done := tr("  ✔ 완료") if SaveService.tutorial_done_saved() else ""
	_tutorial_button.text = tr("튜토리얼") + done


func _refresh_skill_button() -> void:
	_skill_button.text = tr("스킬 (포인트 %d)") % MetaService.points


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


## 설정창: 메인 메뉴 위에 덮어서 연다
var _settings: SettingsPanel
var _settings_button: Button


func _open_settings() -> void:
	if _settings == null:
		_settings = SettingsPanel.new()
		add_child(_settings)
		_settings.closed.connect(func() -> void: _settings_button.call_deferred("grab_focus"))
	_settings.show_panel()


func _on_skills_closed() -> void:
	_refresh_skill_button()
	_skill_button.call_deferred("grab_focus")


func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(280, 48)
	# 버튼 그림 (일반 · 선택 · 비활성). 모서리 22px 를 9-슬라이스로 두고 가운데를 늘린다
	b.add_theme_stylebox_override("normal", _button_style("normal"))
	b.add_theme_stylebox_override("hover", _button_style("focus"))
	b.add_theme_stylebox_override("focus", _button_style("focus"))
	b.add_theme_stylebox_override("pressed", _button_style("focus"))
	b.add_theme_stylebox_override("disabled", _button_style("disabled"))
	b.add_theme_color_override("font_color", Color(1, 0.97, 0.9))
	b.add_theme_color_override("font_disabled_color", Color(0.82, 0.78, 0.88))  # 비활성이지만 읽을 수 있게 (UI 담당자 발견 2)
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


## 디버그 메뉴 (디버그 빌드만): F1 으로 메인 화면에서도 연다. 목록 버튼은 없다 (0.15.15)
func _open_debug() -> void:
	if get_node_or_null("DebugMenu") != null:
		return
	var d := DebugMenu.new()
	d.name = "DebugMenu"
	d.menu_mode = true
	add_child(d)


func _quit() -> void:
	get_tree().quit()


func _button_style(kind: String) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load("res://art/ui/menu_button/%s.png" % kind)
	sb.texture_margin_left = 22
	sb.texture_margin_right = 22
	sb.texture_margin_top = 12  # 위아래는 버튼 높이를 48px 로 맞추려고 줄임 (텍스처가 1:1 로 그려지므로 모서리 변형 없음)
	sb.texture_margin_bottom = 12
	return sb
