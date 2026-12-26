# 엔딩 재생 (멀티 엔딩 4단계). 요청은 EndingPlayback.request 에서 한 번 읽는다 (없으면 최종 엔딩 ID, 판 클리어 취급).
# 컷은 자동으로 넘어간다. Enter · Space · 클릭은 다음 컷, Esc 는 건너뛰기. 끝은 한 번만 처리된다.
# 판 클리어 (진엔딩 후반부 포함) · 게임오버 출처에서만 판 기록 크레딧을 올린다 (정산 줄 포함). 다시 보기는 기록을 바꾸지 않는다.
extends Control

const GAME_SCENE := "res://scenes/game/game.tscn"
const MENU_SCENE := "res://scenes/main_menu.tscn"
## 씬이 열린 직후 이 시간 동안 입력을 받지 않는다 (직전 버튼 입력이 첫 컷을 넘기지 않게)
const ENTRY_GUARD_MSEC := 400
## 에필로그 진입 후 이 시간 동안은 입력을 무시한다 (직전 Esc · Enter 가 에필로그를 바로 닫지 않게)
const EPI_GUARD_MSEC := 500
const EPI_SAVE_RETRY_LIMIT := 2
const PANEL_X := 880.0
const PANEL_W := 360.0
## 오른쪽 아래 조작 안내 줄 높이. 크레딧은 이 줄 위 (간격 CREDITS_GAP) 까지만 보인다
const HINT_H := 48.0
const CREDITS_GAP := 8.0
## 단어 연결 문자 (보이지 않음). 크레딧 한글이 단어 중간에서 줄바꿈되지 않게 한다
const WORD_JOINER := "\u2060"

var _cuts: Array = []
var _index := -1
var _source := "clear"
var _id := ""
var _started_ms := 0
var _finished := false
## QA-06 완료 재시도 상태: 저장 실패 뒤에는 아무 키 (A 포함) 나 클릭 한 번이 완료 저장만 다시 시도한다. 컷은 움직이지 않는다
var _retry_pending := false
var _tween: Tween
var _scroll: Tween
var _stage: Control
var _cut_view: TextureRect
var _fallback: ColorRect
var _dots: Label
var _dots_tween: Tween
var _title: Label
var _panel: ColorRect
var _clip: Control
var _credits: Label
## 실제 정산 줄 (판 기록 크레딧에 덧붙인다). 정산 없이 연 재생 (디버그 검수 등) 은 비어 있다
var _settle: Array = []
var _hint: Label
## T00 후반부 뒤 에필로그 1컷 (정상 종료 · 건너뛰기 공통, 한 번만). 메뉴 복귀 직전에 띄운다
var _epi: Control
var _epi_tween: Tween
var _epi_active := false
var _epi_shown := false
var _epi_started_ms := 0
## 최초 자동 재생만 감상 기록을 남긴다 (source true_clear). 도감 다시 보기는 기록을 바꾸지 않는다
var _epi_mark := false
## 감상 기록 저장 연속 실패 횟수. EPI_SAVE_RETRY_LIMIT 번째 실패부터는 메뉴로 보낸다 (화면 갇힘 방지)
var _epi_save_fails := 0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE  # 화면 위 빈 컨트롤이 클릭을 먹지 않게 (E-06)
	var req := EndingPlayback.take_request()
	_source = str(req.get("source", "clear"))
	_id = str(req.get("id", EconomyManager.final_ending if EconomyManager.final_ending != "" else "N00"))
	_cuts = EndingPlayback.cuts_for(_id, bool(req.get("special", false)), bool(req.get("full", true)), str(req.get("part", "")))
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_stage = Control.new()
	_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.modulate.a = 0.0
	add_child(_stage)
	_cut_view = TextureRect.new()
	_cut_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cut_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cut_view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_stage.add_child(_cut_view)
	# 이미지가 없는 컷의 임시 배경 (H, 5-2): 어두운 바탕 + 천천히 깜박이는 진행 표시. 스포일러 · 신규 대사 없음
	_fallback = ColorRect.new()
	_fallback.color = Color(0.05, 0.04, 0.08)
	_fallback.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fallback.visible = false
	_stage.add_child(_fallback)
	_dots = Label.new()
	_dots.text = "·  ·  ·"
	_dots.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_dots.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_dots.offset_top = -120
	_dots.offset_bottom = -90
	_dots.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dots.add_theme_font_size_override("font_size", 28)
	_dots.add_theme_color_override("font_color", Color(0.6, 0.55, 0.75))
	_dots.visible = false
	_stage.add_child(_dots)
	# 이미지가 없는 컷: 확정된 엔딩 이름 카드 (정체를 드러내는 대체 연출은 쓰지 않는다)
	_title = Label.new()
	_title.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 40)
	_title.add_theme_color_override("font_color", Color(1, 0.88, 0.5))
	_stage.add_child(_title)
	_settle = req.get("settle", []) as Array
	if _is_record_source():
		_build_credits()
	_hint = Label.new()
	_hint.text = "Enter · 클릭: 다음   Esc: 건너뛰기"
	_hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint.offset_left = -360
	_hint.offset_top = -HINT_H
	add_child(_hint)
	_ignore_mouse(self)
	_started_ms = Time.get_ticks_msec()
	if _source == "epilogue":
		# 도감 이야기 탭의 에필로그 다시 보기: 컷 없이 에필로그만 보여 주고 끝나면 도감으로 돌아간다
		if not _start_epilogue():
			_go_menu()
		return
	if _cuts.is_empty():
		# 재생할 컷이 없는 엔딩 (T00 등): 안전하게 메뉴로 돌아간다
		call_deferred("_leave")
		return
	if _is_record_source():
		_start_credits()
	if _id == "T00":
		T00Music.start_for_part(self, str(req.get("part", "")))
	_show_cut(0)


## 자식 컨트롤이 마우스 클릭을 가로채지 않도록 모두 무시 상태로 (재생 입력은 _unhandled_input 이 받는다)
func _ignore_mouse(node: Node) -> void:
	for c in node.get_children():
		if c is Control:
			(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ignore_mouse(c)

func _build_credits() -> void:
	_panel = ColorRect.new()
	_panel.color = Color(0, 0, 0, 0.6)
	_panel.position = Vector2(PANEL_X, 0)
	_panel.size = Vector2(PANEL_W, 720)
	add_child(_panel)
	_clip = Control.new()
	_clip.clip_contents = true
	_clip.position = Vector2(PANEL_X, 0)
	# 스크롤 위치 · 속도는 그대로 두고 보이는 영역만 줄여, 크레딧이 조작 안내와 겹치지 않게 한다
	_clip.size = Vector2(PANEL_W, 720.0 - HINT_H - CREDITS_GAP)
	add_child(_clip)
	_credits = Label.new()
	_credits.position = Vector2(16, 720)
	_credits.size = Vector2(PANEL_W - 32, 0)
	_credits.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_credits.add_theme_font_size_override("font_size", 24)
	_credits.text = keep_words(_credits_text())
	_clip.add_child(_credits)


## 낱말 (공백 사이) 안의 글자를 묶는다. 줄바꿈 엔진은 한글을 음절 사이에서 끊기 때문이다.
## 한 줄보다 긴 낱말은 AUTOWRAP_WORD_SMART 가 글자 단위로 끊어 화면 밖으로 나가지 않는다
static func keep_words(text: String) -> String:
	var out := ""
	for i in text.length():
		if i > 0 and not (text[i] in " \n") and not (text[i - 1] in " \n"):
			out += WORD_JOINER
		out += text[i]
	return out


func _start_credits() -> void:
	_credits.position.y = 720.0
	_scroll = create_tween()
	_scroll.tween_property(_credits, "position:y", -_credits.size.y - 40.0, _total_sec()).from(720.0)


func _total_sec() -> float:
	var t := 0.0
	for c: Dictionary in _cuts:
		t += float(c["fade"]) * 2.0 + float(c["hold"])
	return t


func _pulse_dots() -> void:
	if _dots_tween != null:
		_dots_tween.kill()
	_dots.modulate.a = 0.3
	_dots_tween = create_tween().set_loops()
	_dots_tween.tween_property(_dots, "modulate:a", 1.0, 0.9)
	_dots_tween.tween_property(_dots, "modulate:a", 0.3, 0.9)


## 컷 하나를 보여 준다 (페이드 인 → 유지 → 페이드 아웃 → 다음). 수동 진행 때는 이전 연출을 끊고 바로 넘어간다
func _show_cut(i: int) -> void:
	_index = i
	var c: Dictionary = _cuts[i]
	var tex: Texture2D = null
	var img := str(c["img"])
	# 파일이 없으면 (아직 제작 전) 빈 화면 대신 임시 배경을 쓴다. 로드 오류 로그도 내지 않는다
	if img != "" and ResourceLoader.exists(img):
		tex = load(img) as Texture2D
	_cut_view.texture = tex
	_fallback.visible = tex == null
	_dots.visible = tex == null
	if tex == null:
		_pulse_dots()
	# 이미지가 없으면 제목 카드 (title 이 false 인 컷은 빈 화면), 감상 카드는 문구만 보인다
	var text := str(c.get("text", ""))
	_title.text = text if text != "" else str(c["name"])
	_title.visible = tex == null and (text != "" or bool(c.get("title", true)))
	_stage.modulate.a = 0.0
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_stage, "modulate:a", 1.0, float(c["fade"]))
	_tween.tween_interval(float(c["hold"]))
	_tween.tween_property(_stage, "modulate:a", 0.0, float(c["fade"]))
	_tween.tween_callback(_on_cut_done.bind(i))


func _on_cut_done(i: int) -> void:
	# 수동 진행으로 이미 넘어간 컷의 뒤늦은 신호는 무시한다
	if _finished or i != _index:
		return
	if i + 1 < _cuts.size():
		_show_cut(i + 1)
	else:
		_finish()


func _advance() -> void:
	if _finished or _index < 0:
		return
	if _index + 1 < _cuts.size():
		_show_cut(_index + 1)
	else:
		_finish()


## 완료 · 건너뛰기 공통 경로. 한 번만 실행된다
func _finish() -> void:
	if _finished:
		return
	_finished = true
	if _tween != null:
		_tween.kill()
	if _scroll != null:
		_scroll.kill()
	_leave()


func _leave() -> void:
	if _source == "true_intro":
		_finish_true_intro()
		return
	if _source == "true_clear":
		# END-QA-06: 후반부를 끝까지 보거나 건너뛰면 진엔딩 판 완료 (정산은 이미 끝남)
		if not TrueEnding.finish_done_save():
			# R3 QA-06: 완료 저장 실패 시 POST 를 유지하고 재시도한다
			_finished = false
			_retry_pending = true
			_hint.text = "저장하지 못했습니다. 아무 키나 누르면 다시 시도합니다"
			return
		# 완료 저장 뒤에 에필로그를 한 번 띄운다 (저장 실패 재시도 때도 저장이 끝난 뒤에만 나온다)
		if not _epi_shown and EndingPlayback.epilogue_autoplay(MetaService.codex_endings, MetaService.epilogue_seen) and _start_epilogue():
			return
	_go_menu()


func _go_menu() -> void:
	load("res://scripts/ui/main_menu.gd").guard_next_entry = true  # P05: 남은 연타가 새 게임을 시작하지 않게
	get_tree().change_scene_to_file(MENU_SCENE)


## 에필로그 1컷 (승인 원화). 표시 시간 없음: 새 키 입력 · 클릭으로만 끝난다 (P03). 설정이 없거나 파일이 없으면 false
func _start_epilogue() -> bool:
	var cfg := EndingPlayback.epilogue()
	if cfg.is_empty():
		return false
	_epi_shown = true
	_epi_active = true
	_epi_mark = _source == "true_clear"
	_finished = true
	_stage.visible = false
	_hint.visible = false
	_epi = Control.new()
	_epi.set_anchors_preset(Control.PRESET_FULL_RECT)
	_epi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_epi.add_child(bg)
	var view := TextureRect.new()
	view.texture = load(str(cfg["img"])) as Texture2D
	view.set_anchors_preset(Control.PRESET_FULL_RECT)
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_epi.add_child(view)
	_epi.modulate.a = 0.0
	add_child(_epi)
	_epi_started_ms = Time.get_ticks_msec()
	_epi_tween = create_tween()
	_epi_tween.tween_property(_epi, "modulate:a", 1.0, EndingPlayback.CUT_FADE_SEC)
	return true


## 에필로그 종료. 최초 자동 재생이면 감상 기록을 저장하고 나서 메뉴로 간다. 저장 실패는 완료로 보지 않고 재시도한다
func _end_epilogue() -> void:
	if not _epi_active:
		return
	if _epi_mark:
		MetaService.epilogue_seen = true
		if not MetaService.save_meta():
			_epi_save_fails += 1
			# 연속 2회 저장 실패면 화면에 가두지 않는다. 감상 기록은 메모리에 남아 다음 성공 저장 때 함께 저장되고,
			# 에필로그는 도감 이야기 탭에서 언제든 다시 볼 수 있으므로 내용은 잃지 않는다
			if _epi_save_fails < EPI_SAVE_RETRY_LIMIT:
				_hint.text = "저장하지 못했습니다. 아무 키나 누르면 다시 시도합니다"
				_hint.visible = true
				return
	_epi_active = false
	_go_menu()


## 진엔딩 전반부 끝 (5-3a): 메인 메뉴로 가지 않고 REQUEST 를 저장한 뒤 판으로 돌아간다. 정산은 하지 않는다.
## 저장 실패 시 재생을 끝내지 않고 같은 자리에서 다시 누르면 재시도한다.
func _finish_true_intro() -> void:
	if TrueEnding.advance_to_request_save():
		GameSession.continue_requested = true
		get_tree().change_scene_to_file(GAME_SCENE)
		return
	_finished = false
	_retry_pending = true
	_hint.text = "저장하지 못했습니다. 아무 키나 누르면 다시 시도합니다"


func _exit_tree() -> void:
	# 전반 끝 (true_intro) 은 다음 씬 (창고) 이 음악을 잇게 BgmService 를 켜지 않는다
	T00Music.release(self, _source != "true_intro")
	if _tween != null:
		_tween.kill()
	if _scroll != null:
		_scroll.kill()
	if _epi_tween != null:
		_epi_tween.kill()


func _unhandled_input(event: InputEvent) -> void:
	if _epi_active:
		# 에필로그 중: 입력은 한 번만 메뉴 복귀로 이어진다 (컷 진행 · 재저장 없음)
		var ekey: bool = event is InputEventKey and event.pressed and not event.echo
		var eclick: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
		if ekey or eclick:
			get_viewport().set_input_as_handled()
			if Time.get_ticks_msec() - _epi_started_ms >= EPI_GUARD_MSEC:
				_end_epilogue()
		return
	if _finished:
		return
	var key: bool = event is InputEventKey and event.pressed and not event.echo
	var click: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if not (key or click):
		return
	get_viewport().set_input_as_handled()
	if Time.get_ticks_msec() - _started_ms < ENTRY_GUARD_MSEC:
		return
	if _retry_pending:
		# QA-06: 재시도 상태에서는 어떤 키든 저장만 다시 한다 (컷 이동 · 반복 입력 없음)
		_retry_pending = false
		_leave()
		return
	if key and (event.keycode == KEY_ESCAPE):
		_finish()
	elif key and (event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER or event.keycode == KEY_SPACE) or click:
		_advance()


## 판 기록 크레딧을 올리는 출처: 판 클리어 · 진엔딩 후반부 · 게임오버
func _is_record_source() -> bool:
	return _source in ["clear", "true_clear", "gameover"]


## 판 기록 크레딧 줄 (판 클리어 · 게임오버 출처에서만 쓴다)
func _credits_text() -> String:
	var lines := PackedStringArray()
	lines.append("판 기록")
	lines.append("")
	if _source == "gameover":
		lines.append("%s 게임오버" % DungeonTable.name_for(DungeonManager.flow.dungeon_no))
	else:
		lines.append("%s 클리어" % DungeonTable.name_for(DungeonManager.LAST_DUNGEON))
	lines.append("걸린 시간  %s" % _time_text(EconomyManager.stat("play_ms")))
	lines.append("전투 횟수  %d회" % EconomyManager.stat("battles"))
	lines.append("")
	lines.append("들어온 아이템  %d개" % EconomyManager.stat("intake"))
	lines.append("정리한 아이템  %d개" % EconomyManager.stat("stored"))
	lines.append("상인에게 판매  %d개" % EconomyManager.stat("sold"))
	lines.append("증강 선택  %d개" % EconomyManager.bought_count())
	lines.append("주문서 사용  %d회" % EconomyManager.stat("scroll"))
	lines.append("")
	var ok := EconomyManager.stat("quest_success")
	var ng := EconomyManager.stat("quest_failed")
	lines.append("긴급 요청 성공  %d회" % ok)
	lines.append("긴급 요청 실패  %d회" % ng)
	lines.append("긴급 요청 성공률  %s" % ("-" if ok + ng == 0 else "%d%%" % roundi(100.0 * ok / (ok + ng))))
	lines.append("긴급 요청 쓰러짐  %d회" % DungeonManager.failures.count)
	lines.append("")
	# 정산 결과 (SP · 환생 · 보유 · 조각). 정산 없이 연 재생에는 이전 판의 SP 를 보여 주지 않는다
	for s in _settle:
		lines.append(str(s))
	lines.append("")
	lines.append("")
	lines.append("수고했어요, 관리인님!")
	return "\n".join(lines)


## 밀리초를 시:분:초 (1시간 미만이면 분:초) 로
func _time_text(ms: int) -> String:
	var total := ms / 1000
	var h := total / 3600
	var m := (total % 3600) / 60
	var sec := total % 60
	if h > 0:
		return "%d:%02d:%02d" % [h, m, sec]
	return "%02d:%02d" % [m, sec]
