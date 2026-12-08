# 던전 진행 바 (방치형 게임 방식): 전투마다 한 칸씩 채워지는 칸 막대 + 지금 상태 글자.
# 칸 색: 끝난 전투 = 금색, 진행 중인 전투 = 현재 단계 색 (채워지는 정도로 남은 시간을 보여 준다), 남은 전투 = 회색
class_name DungeonProgressBar
extends Control

const TRACK := Color(0.12, 0.1, 0.16, 0.9)
const DONE := Color(0.95, 0.78, 0.3)
const TODO := Color(0.42, 0.4, 0.5)  # 남은 칸도 배경과 구분되게
const GAP := 6.0
const BAR_TOP := 32.0
const BAR_H := 15.0
## 던전 테마 틀 그림 (던전 1 ~ 10). 틀 가운데 어두운 판 안에 글자와 칸 막대를 그린다
const THEME_PATH := "res://art/ui/dungeon_bar/bar_%02d.png"
## 그림마다 가운데 어두운 판의 자리 (그림 픽셀 좌표, art/ui/dungeon_bar 에서 잰 값)
const THEME_INNER := {
	1: Rect2(182, 31, 616, 59), 2: Rect2(184, 26, 617, 65), 3: Rect2(181, 36, 631, 65),
	4: Rect2(193, 31, 618, 60), 5: Rect2(219, 31, 581, 61), 6: Rect2(226, 35, 555, 58),
	7: Rect2(205, 30, 594, 64), 8: Rect2(212, 34, 604, 60), 9: Rect2(203, 35, 604, 70),
	10: Rect2(213, 42, 592, 63),
}
const THEME_PAD := Vector2(10, 4)
const THEME_BAR_H := 11.0

var _title: Label
var _phase: Label
var _info: Label
var _legend: Label
var _total := 0
var _done := 0
var _active := -1
var _fill := 0.0
var _phase_color := Color(1, 0.5, 0.3)
var _theme_no := 0
var _theme: Texture2D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title = _make_label(Vector2(14, 6), HORIZONTAL_ALIGNMENT_LEFT, 20)
	_phase = _make_label(Vector2(0, 6), HORIZONTAL_ALIGNMENT_CENTER, 20)
	_info = _make_label(Vector2(0, 8), HORIZONTAL_ALIGNMENT_RIGHT, 16)
	_legend = _make_label(Vector2(14, 48), HORIZONTAL_ALIGNMENT_LEFT, 12)
	_legend.text = "칸 1개 = 전투 1회 · 금색 끝남 · 색 진행 · 회색 남음"
	_legend.add_theme_color_override("font_color", Color(0.7, 0.68, 0.78))
	resized.connect(_layout)
	_layout()


func _make_label(pos: Vector2, align: HorizontalAlignment, font_size: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", font_size)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func _layout() -> void:
	_legend.visible = _theme == null
	if _theme != null:
		var r := inner_rect()
		for l in [_title, _phase, _info]:
			l.add_theme_font_size_override("font_size", 15 if l != _info else 13)
			l.position = Vector2(r.position.x, r.position.y)
			l.size = Vector2(r.size.x, 20)
		_info.position.y += 2
		return
	_title.add_theme_font_size_override("font_size", 20)
	_phase.add_theme_font_size_override("font_size", 20)
	_info.add_theme_font_size_override("font_size", 16)
	_title.position = Vector2(14, 6)
	_title.size = Vector2(size.x - 14, 26)
	_phase.size = Vector2(size.x, 26)
	_phase.position = Vector2(0, 6)
	_info.size = Vector2(size.x - 14, 22)
	_info.position = Vector2(0, 8)


## 던전 번호에 맞는 테마 틀을 쓴다. 1 ~ 10 밖 (0 = 시작 전) 은 던전 1 틀, 그림이 없으면 예전 단색 막대
func set_dungeon(no: int) -> void:
	var n := clampi(no, 1, 10)
	if n == _theme_no:
		return
	_theme_no = n
	var path := THEME_PATH % n
	_theme = load(path) if ResourceLoader.exists(path) else null
	_layout()
	queue_redraw()


func theme_no() -> int:
	return _theme_no if _theme != null else 0


## 틀 그림을 비율 그대로 이 컨트롤 안 가운데에 그린 자리
func theme_rect() -> Rect2:
	if _theme == null:
		return Rect2(Vector2.ZERO, size)
	var ts := _theme.get_size()
	var k := minf(size.x / ts.x, size.y / ts.y)
	var ds := ts * k
	return Rect2((size - ds) / 2.0, ds)


## 글자와 칸 막대를 놓는 자리 (틀 가운데 판 안, 여백을 뺀 것)
func inner_rect() -> Rect2:
	if _theme == null:
		return Rect2(Vector2.ZERO, size)
	var d := theme_rect()
	var k := d.size.x / _theme.get_size().x
	var r: Rect2 = THEME_INNER.get(_theme_no, Rect2(Vector2.ZERO, _theme.get_size()))
	return Rect2(d.position + r.position * k + THEME_PAD, r.size * k - THEME_PAD * 2)


## view: title (왼쪽 글자), phase (가운데 글자), info (오른쪽 글자), total (전투 수), done (끝난 전투 수),
## active (진행 중인 칸 번호, -1 이면 없음), fill (진행 중인 칸이 찬 비율 0~1), color (진행 중인 칸 색)
func set_view(title: String, phase: String, info: String, total: int, done: int, active: int, fill: float, color: Color) -> void:
	_title.text = title
	_phase.text = phase
	_phase.add_theme_color_override("font_color", color)
	_info.text = info
	_total = total
	_done = done
	_active = active
	_fill = clampf(fill, 0.0, 1.0)
	_phase_color = color
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if _theme != null:
		# 틀 안은 좁으므로 단계 글자는 가운데가 아니라 제목 바로 뒤에 둔다 (오른쪽 정보와 겹치지 않게)
		var r := inner_rect()
		var tw := _title.get_minimum_size().x
		_phase.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_phase.position = Vector2(r.position.x + tw + 14, r.position.y)
		_phase.size = Vector2(maxf(0.0, r.size.x - tw - 14), 20)
	else:
		_phase.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	queue_redraw()


func _draw() -> void:
	var x0 := 14.0
	var width := size.x - 28.0
	var top := BAR_TOP
	var h := BAR_H
	var gap := GAP
	if _theme != null:
		draw_texture_rect(_theme, theme_rect(), false)
		var r := inner_rect()
		x0 = r.position.x
		width = r.size.x
		h = THEME_BAR_H
		top = r.end.y - h - 2
		gap = 4.0
	else:
		draw_rect(Rect2(Vector2.ZERO, size), TRACK)
	if _total <= 0:
		return
	var seg := (width - gap * (_total - 1)) / _total
	for i in _total:
		var rect := Rect2(x0 + i * (seg + gap), top, seg, h)
		draw_rect(rect, DONE if i < _done else TODO)
		if i == _active:
			draw_rect(Rect2(rect.position, Vector2(rect.size.x * _fill, rect.size.y)), _phase_color)
