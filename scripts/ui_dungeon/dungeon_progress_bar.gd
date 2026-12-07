# 던전 진행 바 (방치형 게임 방식): 전투마다 한 칸씩 채워지는 칸 막대 + 지금 상태 글자.
# 칸 색: 끝난 전투 = 금색, 진행 중인 전투 = 현재 단계 색 (채워지는 정도로 남은 시간을 보여 준다), 남은 전투 = 회색
class_name DungeonProgressBar
extends Control

const TRACK := Color(0.12, 0.1, 0.16, 0.9)
const DONE := Color(0.95, 0.78, 0.3)
const TODO := Color(0.42, 0.4, 0.5)  # 남은 칸도 배경과 구분되게
const GAP := 6.0
## 글자와 막대를 올리는 판의 가로 범위 (바 가로의 비율). 던전 1~10 그림의 판을 재 보니 왼쪽 0.26~0.31, 오른쪽 0.72~0.77 이었다.
## 장식이 가장 넓은 그림 (9번) 에 맞춰 안쪽 범위를 쓴다
const PLATE_L := 0.32
const PLATE_R := 0.70
const PAD := 14.0

var _title: Label
var _phase: Label
var _info: Label
var _legend: Label
var _total := 0
var _done := 0
var _active := -1
var _fill := 0.0
var _phase_color := Color(1, 0.5, 0.3)
var _bg: Texture2D = null
var _bg_path := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title = _make_label(Vector2.ZERO, HORIZONTAL_ALIGNMENT_LEFT, 20)
	_phase = _make_label(Vector2.ZERO, HORIZONTAL_ALIGNMENT_CENTER, 20)
	_info = _make_label(Vector2.ZERO, HORIZONTAL_ALIGNMENT_RIGHT, 15)
	_legend = _make_label(Vector2.ZERO, HORIZONTAL_ALIGNMENT_LEFT, 11)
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


## 글자와 막대의 자리: 판 (PLATE_L ~ PLATE_R) 안에 둔다. 세로는 높이 비율
func _plate_left() -> float:
	return size.x * PLATE_L + PAD


func _plate_right() -> float:
	return size.x * PLATE_R - PAD


func _layout() -> void:
	# 줄 1: 제목 (왼쪽) · 쓰러짐과 바닥 (오른쪽), 줄 2: 단계 (가운데), 줄 3: 칸 막대, 줄 4: 설명
	var h := size.y
	var pw := _plate_right() - _plate_left()
	_title.position = Vector2(_plate_left(), h * 0.08)
	_title.size = Vector2(pw, 28)
	_info.position = Vector2(_plate_left(), h * 0.08 + 3)
	_info.size = Vector2(pw, 26)
	_phase.position = Vector2(_plate_left(), h * 0.36)
	_phase.size = Vector2(pw, 26)
	_legend.position = Vector2(_plate_left(), h * 0.80)
	_legend.size = Vector2(pw, 16)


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
	queue_redraw()


## 배경 그림 (던전마다 다름). 같은 경로면 다시 읽지 않는다. 경로가 없으면 기본 어두운 바탕
func set_background(path: String) -> void:
	if path == _bg_path:
		return
	_bg_path = path
	_bg = load(path) as Texture2D if ResourceLoader.exists(path) else null
	queue_redraw()


func _draw() -> void:
	if _bg != null:
		draw_texture_rect(_bg, Rect2(Vector2.ZERO, size), false)
	else:
		draw_rect(Rect2(Vector2.ZERO, size), TRACK)
	if _total <= 0:
		return
	var x0 := _plate_left()
	var width := _plate_right() - x0
	var bar_top := size.y * 0.58
	var bar_h := size.y * 0.15
	var seg := (width - GAP * (_total - 1)) / _total
	for i in _total:
		var rect := Rect2(x0 + i * (seg + GAP), bar_top, seg, bar_h)
		draw_rect(rect, DONE if i < _done else TODO)
		if i == _active:
			draw_rect(Rect2(rect.position, Vector2(rect.size.x * _fill, rect.size.y)), _phase_color)
