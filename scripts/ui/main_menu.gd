# 메인 메뉴: 새 게임 / 이어하기 / 튜토리얼 (튜토리얼 완료 표시)
extends Control

const GAME_SCENE := "res://scenes/game/game.tscn"
const TUTORIAL_SCENE := "res://scenes/storage/tutorial_storage.tscn"
const PrologueRoute := preload("res://scripts/prologue/prologue_route.gd")


const Row := preload("res://scripts/ui/main_menu_row.gd")
const ART := "res://assets/art/ui/main_menu/"
## 버튼판: 원본 (main_menu/buttons) 의 세 조각 경계 색 차이만 맞춘 파생본 (UI-BUTTON-SEAM-01). 팝업과 같은 파일이고 원본은 그대로 둔다
const BUTTON_ART := "res://assets/art/ui/popup/buttons_menu/"
const DESIGN_SIZE := Vector2(1280, 720)
const ROW_SIZE := Vector2(276, 48)
const ITEM_SIZE := Vector2(100, 50)
const ITEMS := ["continue", "new_game", "skill", "collection", "tutorial", "settings", "exit"]
const TEXTS := ["이어하기", "새 게임", "", "도감", "", "설정", "게임 종료"]
# .docs/design/main_menu/layout.json의 1280×720 표시 좌표.
const ITEM_BOTTOM := [209, 281, 349, 412, 476, 536, 604]
const BUTTON_CENTER_Y := [179, 253, 322, 388, 451, 512, 577]
const LOGO_RECT := Rect2(408, 0, 464, 142)
const MENU_FADE_DURATION := 0.4
## P05 (PLAY-FIX-04): 엔딩에서 돌아온 직후의 잔류 · 연타 입력 (Enter · Space · 왼쪽 클릭) 은 버린다.
## 이 시간 동안 입력이 없어야 풀린다 (계속 누르거나 연타하면 그때마다 다시 잰다)
const RETURN_QUIET_MSEC := 400
## 다음 메뉴 진입에서 입력 보호를 건다 (엔딩 화면이 켠다)
static var guard_next_entry := false
var _guard_until := 0

var _layout := Control.new()
var _logo: TextureRect
var _rows: Array[Row] = []
var _skills: SkillPanel
var _skill_button: Row
var _tutorial_button: Row


func _ready() -> void:
	DebugPlay.end()  # 메인 메뉴로 돌아오면 디버그 테스트 상태를 버리고 일반 데이터를 쓴다
	if guard_next_entry:
		guard_next_entry = false
		_guard_until = Time.get_ticks_msec() + RETURN_QUIET_MSEC
	call_deferred("_restore_codex_return")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_layout)
	_layout.name = "ShelfMenu"
	_layout.size = DESIGN_SIZE
	_layout.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	resized.connect(_fit_layout)
	_fit_layout()
	_place_art(Rect2(Vector2.ZERO, DESIGN_SIZE)).texture = _texture("background/main_bg")
	_build_rows()
	_logo = _place_art(LOGO_RECT)
	if not SaveService.recover_settlement():
		_notice(tr("정산 기록을 저장하지 못했어요. 판은 보존되었습니다. 저장 공간을 확인해 주세요"))
	elif SaveService.notice != "":
		_notice(SaveService.notice)
		SaveService.notice = ""
	_refresh_texts()
	# 최초 진입 페이드인 (검은 화면 → 전체 밝아짐). 화면 안 복귀 때는 다시 재생하지 않는다
	modulate.a = 0.0
	create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT).tween_property(self, "modulate:a", 1.0, MENU_FADE_DURATION)
	SettingsService.changed.connect(_refresh_texts)
	tree_exiting.connect(func() -> void: SettingsService.changed.disconnect(_refresh_texts))
	var first := 1 if _rows[0].disabled else 0
	_rows[first].call_deferred("grab_focus")


func _input(event: InputEvent) -> void:
	if _guard_until == 0:
		return
	var accept: bool = event.is_action("ui_accept") or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT)
	if not accept:
		return
	var now := Time.get_ticks_msec()
	if now >= _guard_until:
		_guard_until = 0
		return
	if event.is_pressed():
		_guard_until = now + RETURN_QUIET_MSEC
	get_viewport().set_input_as_handled()


func _fit_layout() -> void:
	var factor := minf(size.x / DESIGN_SIZE.x, size.y / DESIGN_SIZE.y)
	_layout.scale = Vector2.ONE * factor
	_layout.position = (size - DESIGN_SIZE * factor) * 0.5


func _place_art(rect: Rect2) -> TextureRect:
	var art := TextureRect.new()
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.position = rect.position
	art.size = rect.size
	_layout.add_child(art)
	return art


func _build_rows() -> void:
	var actions: Array[Callable] = [_continue, _new_game, _open_skills, _open_codex, _tutorial, _open_settings, _quit]
	var plates := {}
	for kind in ["normal", "focus", "pressed", "disabled"]:
		plates[kind] = _load_tex(BUTTON_ART + kind + ".png")
	for index in ITEMS.size():
		var row := Row.new()
		row.name = ITEMS[index].to_pascal_case() + "Button"
		row.position = Vector2(690, BUTTON_CENTER_Y[index]) - ROW_SIZE * 0.5
		row.size = ROW_SIZE
		# R3 QA-06: 완료된 진엔딩 판 (true_done) 은 이어하기 후보에서 제외한다
		row.disabled = index == 0 and (not SaveService.has_save() or SaveService.peek_point() == TrueEnding.POINT_DONE)
		_layout.add_child(row)
		row.configure(plates)
		row.pressed.connect(actions[index])
		_rows.append(row)
		row.add_item(_layout, _texture("items/" + ITEMS[index]), Rect2(Vector2(429, ITEM_BOTTOM[index]) - Vector2(0, ITEM_SIZE.y), ITEM_SIZE))
	# 물품은 버튼판 뒤에 보이고, 히트 영역은 PNG의 불투명 부분만 사용한다.
	for row in _rows:
		_layout.move_child(row, -1)
	_skill_button = _rows[2]
	_codex_button = _rows[3]
	_tutorial_button = _rows[4]
	_settings_button = _rows[5]
	_wire_focus()


# 포커스 이웃 연결. 활성 행만 순환하고, 상태가 바뀌었으면 비활성 행의 포커스를 옮긴다
func _wire_focus() -> void:
	# 상태가 바뀌었을 수 있으므로 행마다 포커스 상태를 다시 맞춘다 (비활성 행에 남은 포커스는 활성 행으로 옮김)
	for row in _rows:
		row.sync_state()
	var enabled := _rows.filter(func(row: Row) -> bool: return not row.disabled)
	for index in enabled.size():
		var row: Row = enabled[index]
		var next: Row = enabled[(index + 1) % enabled.size()]
		var previous: Row = enabled[posmod(index - 1, enabled.size())]
		row.focus_neighbor_top = row.get_path_to(previous)
		row.focus_neighbor_bottom = row.get_path_to(next)
		row.focus_previous = row.focus_neighbor_top
		row.focus_next = row.focus_neighbor_bottom


func _refresh_texts() -> void:
	_refresh_logo()
	for index in [0, 1, 3, 5, 6]:
		_rows[index].set_caption(tr(TEXTS[index]))
	_refresh_skill_button()
	var done := tr("  ✔ 완료") if SaveService.tutorial_done_saved() else ""
	_tutorial_button.set_caption(tr("튜토리얼") + done)


func _refresh_skill_button() -> void:
	_skill_button.set_caption(tr("스킬 (포인트 %d)") % MetaService.points)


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
		_codex.allow_replay = true  # 메인 메뉴에서만 다시 보기 (진행 중인 판이 없다)
		add_child(_codex)
		_codex.closed.connect(func() -> void: _codex_button.call_deferred("grab_focus"))
	_codex.show_panel()


## 엔딩 다시 보기에서 돌아왔다: 도감 엔딩 탭의 같은 칸을 다시 연다
func _restore_codex_return() -> void:
	if EndingPlayback.return_to.is_empty():
		return
	var r := EndingPlayback.return_to
	EndingPlayback.return_to = {}
	_open_codex()
	_codex.open_at(int(r.get("tab", 4)), int(r.get("sel", 0)))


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


## 새 게임: 중단된 정산을 먼저 끝낸다. 진행 중 판이 있으면 확인창 (취소가 기본). 판이 없을 때만 바로 시작
func _new_game() -> void:
	if not SaveService.recover_settlement():
		_notice(tr("정산 기록을 저장하지 못해 새 게임을 시작할 수 없어요. 저장 공간을 확인해 주세요"))
		return
	if SaveService.main_blocked():
		_notice(tr("판 파일을 읽지 못해 새 게임을 시작할 수 없어요. 파일은 지우지 않았습니다. 저장 공간과 권한을 확인해 주세요"))
		return
	if SaveService.has_save():
		_open_new_game_confirm()
		return
	_start_new_game()


func _start_new_game() -> void:
	# 최초 판정은 초기화 (판 저장 삭제) 전에 한다: 초기화 뒤에는 기존 진행 흔적이 사라진다
	var route: Dictionary = PrologueRoute.judge(PrologueRoute.read_trace())
	if not SaveService.abandon_run():
		_notice(tr("판 파일을 지우지 못해 새 게임을 시작할 수 없어요. 저장 공간을 확인해 주세요"))
		return
	SaveService.village_visits = 0
	SaveService.tutorial_done = false
	EconomyManager.reset_run()
	ItemManager.reset_run()
	DungeonManager.reset_run()
	GameSession.continue_requested = false
	if route["first"]:
		# 새 게임: (프롤로그) → (튜토리얼) → 던전 1. 프롤로그 · 튜토리얼 각각 기록이 있으면 건너뛴다 (T09 정책 표)
		var target: String = PrologueRoute.GAME_SCENE
		if route["prologue"]:
			target = PrologueRoute.HOST_SCENE
		elif route["tutorial"]:
			target = PrologueRoute.TUTORIAL_SCENE
		GameSession.after_tutorial_scene = GAME_SCENE if target != PrologueRoute.GAME_SCENE else ""
		get_tree().change_scene_to_file(target)
		return
	GameSession.after_tutorial_scene = ""
	get_tree().change_scene_to_file(GAME_SCENE)


var _confirm: NewGameConfirm
var _notice_label: Label


## 선택 대기 저장이 복구 가능하면 새 게임 대신 "결말 확인하기" (이어하기 복구 경로) 를 안내한다. 판을 실수로 버리지 못하게 한다
var _pending_dialog: NewGameConfirm


func _open_pending_choice_dialog(true_ending: bool) -> void:
	if _pending_dialog == null:
		_pending_dialog = NewGameConfirm.new()
		add_child(_pending_dialog)
		_pending_dialog.confirmed.connect(_continue)
		_pending_dialog.cancelled.connect(func() -> void: _rows[1].call_deferred("grab_focus"))
	var t: Dictionary = EndingCodex.texts()["true_ending"]
	if true_ending:
		_pending_dialog.open(tr(str(t["pending_body"])), tr(str(t["pending_title"])), tr(str(t["continue"])), false)
	else:
		_pending_dialog.open(tr("아직 정산하지 않은 결말이 있습니다.\n결말을 확인한 후 새로운 모험을 시작할 수 있습니다."), tr("아직 끝나지 않은 모험"), tr("결말 확인하기"), false)


func _open_new_game_confirm() -> void:
	if SaveService.peek_true_pending():
		_open_pending_choice_dialog(true)
		return
	if SaveService.peek_choice_ready():
		_open_pending_choice_dialog(false)
		return
	if _confirm == null:
		_confirm = NewGameConfirm.new()
		add_child(_confirm)
		_confirm.confirmed.connect(_start_new_game)
		_confirm.cancelled.connect(func() -> void: _rows[1].call_deferred("grab_focus"))
	_confirm.open(tr("진행 중인 탐험과 아직 정산되지 않은 SP를 포기하고 새 게임을 시작할까요? 이미 정산된 SP와 영구 스킬은 유지됩니다."))


func _notice(text: String) -> void:
	if _notice_label == null:
		_notice_label = Label.new()
		_notice_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_notice_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		_notice_label.custom_minimum_size = Vector2(640, 0)
		add_child(_notice_label)
	_notice_label.text = text
	_notice_label.visible = text != ""


func _continue() -> void:
	if not SaveService.recover_settlement():
		_notice(tr("정산 기록을 저장하지 못해 이어하기를 할 수 없어요. 저장 공간을 확인해 주세요"))
		return
	GameSession.continue_requested = true
	get_tree().change_scene_to_file(GAME_SCENE)


func _tutorial() -> void:
	GameSession.continue_requested = false
	get_tree().change_scene_to_file(TUTORIAL_SCENE)


func _quit() -> void:
	get_tree().quit()


func _texture(path: String) -> Texture2D:
	return _load_tex(ART + path + ".png")


# res:// 그림은 가져오기 결과 (ResourceLoader) 로 읽는다. 없으면 null
func _load_tex(path: String) -> Texture2D:
	if not ResourceLoader.exists(path, "Texture2D"):
		return null
	return load(path) as Texture2D


func _refresh_logo() -> void:
	var locale := TranslationServer.get_locale().replace("-", "_").to_lower()
	var language := locale.get_slice("_", 0)
	for candidate in [locale, language, "ko"]:
		var tex := _load_tex(ART + "logo/logo_%s.png" % candidate)
		if tex != null:
			_logo.texture = tex
			return
