# 엔딩: 4컷이 연달아 나온 뒤 판 통계 크레딧이 올라간다. Enter · Esc 로 건너뛴다. 크레딧이 끝나고 Enter · Esc 를 누르면 메인 메뉴로 간다
extends Control

const MENU_SCENE := "res://scenes/main_menu.tscn"
const CUT_HOLD_SEC := 2.8
const CUT_FADE_SEC := 0.5
const CREDITS_SEC := 14.0
const CUTS := [
	{"img": "res://art/ending/cut_1.png", "text": "용사는 아공간에서 낡은 양피지 편지를 꺼냈다."},
	{"img": "res://art/ending/cut_2.png", "text": "꼬부랑 글씨를 읽던 용사의 얼굴이 굳는다... 사직서?!"},
	{"img": "res://art/ending/cut_3.png", "text": "편지를 구기며 버럭! \"정리는 나 혼자 하라고?!\""},
	{"img": "res://art/ending/cut_4.png", "text": "그 시각, 가이드는 해변 선베드에 누워 휴식 중이었다."},
]

var _cut_view: TextureRect
var _caption: Label
var _credits: Label
var _hint: Label
var _tween: Tween
var _in_credits := false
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
	_caption.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_caption.offset_top = -120
	_caption.offset_bottom = -40
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.add_theme_font_size_override("font_size", 30)
	_caption.add_theme_color_override("font_outline_color", Color.BLACK)
	_caption.add_theme_constant_override("outline_size", 6)
	_caption.modulate.a = 0.0
	add_child(_caption)
	_credits = Label.new()
	_credits.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_credits.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_credits.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_credits.add_theme_font_size_override("font_size", 28)
	_credits.position = Vector2(0, 720)
	_credits.visible = false
	add_child(_credits)
	_hint = Label.new()
	_hint.text = "Enter · Esc: 메인 메뉴로"
	_hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint.offset_left = -360
	_hint.offset_top = -48
	_hint.visible = false
	add_child(_hint)
	_credits.text = _credits_text()
	_play_cuts()


func _credits_text() -> String:
	var lines := PackedStringArray()
	lines.append("판 기록")
	lines.append("")
	lines.append("던전 %d 클리어" % DungeonManager.LAST_DUNGEON)
	lines.append("")
	lines.append("들어온 아이템  %d개" % EconomyManager.stat("intake"))
	lines.append("정리한 아이템  %d번" % EconomyManager.stat("stored"))
	lines.append("마을에서 판매  %d개" % EconomyManager.stat("sold"))
	lines.append("")
	lines.append("긴급 요청 성공  %d회" % EconomyManager.stat("quest_success"))
	lines.append("긴급 요청 실패  %d회" % EconomyManager.stat("quest_failed"))
	lines.append("쓰러짐  %d회" % DungeonManager.failures.count)
	lines.append("")
	lines.append("")
	lines.append("수고했어요, 용사님!")
	return "\n".join(lines)


func _play_cuts() -> void:
	_tween = create_tween()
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
	_tween.tween_callback(_start_credits)


func _start_credits() -> void:
	_in_credits = true
	_cut_view.texture = null
	_caption.text = ""
	_credits.visible = true
	var end_y := -_credits.size.y - 40.0
	if _credits.size.y <= 0.0:
		end_y = -720.0
	_tween = create_tween()
	_tween.tween_property(_credits, "position:y", end_y, CREDITS_SEC).from(720.0)
	_tween.tween_callback(_finish)


## 크레딧이 끝나면 힌트를 보여 준다 (다시 누르면 메인 메뉴)
func _finish() -> void:
	_hint.visible = true
	_done = true


## 컷 재생 중 Enter · Esc 는 크레딧으로 건너뛴다. 끝난 뒤에는 메인 메뉴로 간다
func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode != KEY_ENTER and event.keycode != KEY_KP_ENTER and event.keycode != KEY_ESCAPE:
		return
	get_viewport().set_input_as_handled()
	if _done:
		get_tree().change_scene_to_file(MENU_SCENE)
	elif not _in_credits:
		if _tween != null:
			_tween.kill()
		_start_credits()
