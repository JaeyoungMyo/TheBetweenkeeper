# 엔딩: 4컷이 연달아 나오는 동안 판 기록 크레딧이 오른쪽에서 위로 올라간다. 컷이 끝나면 크레딧도 끝난다.
# Enter · Esc: 처음에는 바로 끝까지 넘어가고, 끝난 뒤에는 메인 메뉴로 간다
extends Control

const MENU_SCENE := "res://scenes/main_menu.tscn"
const CUT_HOLD_SEC := 2.8
const CUT_FADE_SEC := 0.5
const CUTS := [
	{"img": "res://art/ending/cut_1.png", "text": "용사는 아공간에서 낡은 양피지 편지를 꺼냈다."},
	{"img": "res://art/ending/cut_2.png", "text": "꼬부랑 글씨를 읽던 용사의 얼굴이 굳는다... 사직서?!"},
	{"img": "res://art/ending/cut_3.png", "text": "편지를 구기며 버럭! \"정리는 나 혼자 하라고?!\""},
	{"img": "res://art/ending/cut_4.png", "text": "그 시각, 가이드는 해변 선베드에 누워 휴식 중이었다."},
]
## 크레딧 패널 (오른쪽 세로 띠)
const PANEL_X := 880.0
const PANEL_W := 360.0

var _cut_view: TextureRect
var _caption: Label
var _panel: ColorRect
var _clip: Control
var _credits: Label
var _hint: Label
var _tween: Tween
var _scroll: Tween
var _done := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_cut_view = TextureRect.new()
	_cut_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cut_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cut_view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_cut_view.modulate.a = 0.0
	add_child(_cut_view)
	_caption = Label.new()
	_caption.position = Vector2(40, 580)
	_caption.size = Vector2(PANEL_X - 80, 100)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.add_theme_font_size_override("font_size", 28)
	_caption.add_theme_color_override("font_outline_color", Color.BLACK)
	_caption.add_theme_constant_override("outline_size", 6)
	_caption.modulate.a = 0.0
	add_child(_caption)
	# 크레딧 패널: 오른쪽 세로 띠. 안쪽 글은 패널 밖으로 나가지 않게 잘라낸다
	_panel = ColorRect.new()
	_panel.color = Color(0, 0, 0, 0.6)
	_panel.position = Vector2(PANEL_X, 0)
	_panel.size = Vector2(PANEL_W, 720)
	add_child(_panel)
	_clip = Control.new()
	_clip.clip_contents = true
	_clip.position = Vector2(PANEL_X, 0)
	_clip.size = Vector2(PANEL_W, 720)
	add_child(_clip)
	_credits = Label.new()
	_credits.position = Vector2(16, 720)
	_credits.size = Vector2(PANEL_W - 32, 0)
	_credits.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_credits.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_credits.add_theme_font_size_override("font_size", 24)
	_credits.text = _credits_text()
	_clip.add_child(_credits)
	_hint = Label.new()
	_hint.text = "Enter · Esc: 메인 메뉴로"
	_hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint.offset_left = -360
	_hint.offset_top = -48
	_hint.visible = false
	add_child(_hint)
	_play()


## 크레딧 줄: 판 기록 (걸린 시간, 전투, 아이템, 판매, 증강, 긴급 요청, 쓰러짐, 적립 SP)
func _credits_text() -> String:
	var lines := PackedStringArray()
	lines.append("판 기록")
	lines.append("")
	lines.append("던전 %d 클리어" % DungeonManager.LAST_DUNGEON)
	lines.append("걸린 시간  %s" % _time_text(EconomyManager.stat("play_ms")))
	lines.append("전투 횟수  %d회" % EconomyManager.stat("battles"))
	lines.append("")
	lines.append("들어온 아이템  %d개" % EconomyManager.stat("intake"))
	lines.append("정리한 아이템  %d개" % EconomyManager.stat("stored"))
	lines.append("마을에서 판매  %d개" % EconomyManager.stat("sold"))
	lines.append("증강 선택  %d개" % EconomyManager.bought_count())
	lines.append("")
	var ok := EconomyManager.stat("quest_success")
	var ng := EconomyManager.stat("quest_failed")
	lines.append("긴급 요청 성공  %d회" % ok)
	lines.append("긴급 요청 실패  %d회" % ng)
	lines.append("긴급 요청 성공률  %s" % ("-" if ok + ng == 0 else "%d%%" % roundi(100.0 * ok / (ok + ng))))
	lines.append("쓰러짐  %d회" % DungeonManager.failures.count)
	lines.append("")
	lines.append("이번 판 적립 SP  %d" % EconomyManager.stat("earned_sp"))
	lines.append("")
	lines.append("")
	lines.append("수고했어요, 용사님!")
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


func _cut_total_sec() -> float:
	return CUTS.size() * (CUT_FADE_SEC * 2.0 + CUT_HOLD_SEC)


## 컷과 크레딧을 같은 시간에 돌린다. 크레딧은 컷이 모두 끝날 때 함께 끝난다
func _play() -> void:
	_tween = create_tween()
	_tween.set_parallel(false)
	_credits.position.y = 720.0
	_scroll = create_tween()
	_scroll.tween_property(_credits, "position:y", -_credits.size.y - 40.0, _cut_total_sec()).from(720.0)
	for cut: Dictionary in CUTS:
		var tex := load(str(cut["img"])) as Texture2D
		_tween.tween_callback(func() -> void:
			_cut_view.texture = tex
			_caption.text = str(cut["text"]))
		_tween.tween_property(_cut_view, "modulate:a", 1.0, CUT_FADE_SEC)
		_tween.parallel().tween_property(_caption, "modulate:a", 1.0, CUT_FADE_SEC)
		_tween.tween_interval(CUT_HOLD_SEC)
		_tween.tween_property(_cut_view, "modulate:a", 0.0, CUT_FADE_SEC)
		_tween.parallel().tween_property(_caption, "modulate:a", 0.0, CUT_FADE_SEC)
	_tween.tween_callback(_finish)


## 컷과 크레딧이 끝났다: 힌트를 보여 주고, 이제 키를 누르면 메인 메뉴로 간다
func _finish() -> void:
	_done = true
	_cut_view.texture = null
	_caption.text = ""
	_credits.position.y = -_credits.size.y - 40.0
	_hint.visible = true


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode != KEY_ENTER and event.keycode != KEY_KP_ENTER and event.keycode != KEY_ESCAPE:
		return
	get_viewport().set_input_as_handled()
	if _done:
		get_tree().change_scene_to_file(MENU_SCENE)
	else:
		# 건너뛰기: 컷과 크레딧을 바로 끝낸다
		if _tween != null:
			_tween.kill()
		if _scroll != null:
			_scroll.kill()
		_finish()
