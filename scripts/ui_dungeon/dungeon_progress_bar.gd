# 던전 진행 바 (방치형 게임 방식): 전투마다 한 칸씩 채워지는 칸 막대 + 지금 상태 글자.
# 칸 색: 끝난 전투 = 금색, 진행 중인 전투 = 현재 단계 색 (채워지는 정도로 남은 시간을 보여 준다), 남은 전투 = 회색
class_name DungeonProgressBar
extends Control

const TRACK := Color(0.12, 0.1, 0.16, 0.9)
const DONE := Color(0.95, 0.78, 0.3)
const TODO := Color(0.42, 0.4, 0.5)  # 남은 칸도 배경과 구분되게
const GAP := 6.0
const LEGEND := "칸 1개 = 전투 1회 · 금색 끝남 · 색 진행 · 회색 남음"
## 글자와 막대를 올리는 판 (바 크기의 비율). 던전 1~10 그림의 안쪽 어두운 판을 재서 모두 들어가는 범위로 잡았다.
## 가로: 왼쪽 0.31, 오른쪽 0.73 (9번 그림이 가장 좁음). 세로: 위 0.27 ~ 아래 0.72 (9번 그림이 가장 낮음)
const PLATE_L := 0.32
const PLATE_R := 0.68
const TEXT_TOP := 0.30  # 글자 줄 (한 줄): 제목 · 단계 · 기록
const TEXT_H := 0.20  # 글자 줄 높이 (바 크기 비율)
const BAR_TOP := 0.60  # 칸 막대 위치 (바 높이의 비율)
const BAR_H := 0.13
const PAD := 8.0
## 그림의 장식 (투명하지 않은 부분) 이 화면에서 차지하는 가로 폭. 던전마다 그림의 여백이 달라서 이 폭에 맞춰 배율을 정한다
const ART_WIDTH := 950.0

var _title: Label
var _phase: Label
var _info: Label
var _total := 0
var _done := 0
var _active := -1
var _fill := 0.0
var _phase_color := Color(1, 0.5, 0.3)
var _bg: Texture2D = null
var _bg_path := ""
var _art_used := Rect2()  # 그림에서 투명하지 않은 부분 (그림 픽셀 좌표)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	tooltip_text = LEGEND
	_title = _make_label(HORIZONTAL_ALIGNMENT_LEFT, 16)
	_phase = _make_label(HORIZONTAL_ALIGNMENT_CENTER, 16)
	_info = _make_label(HORIZONTAL_ALIGNMENT_RIGHT, 14)
	_info.add_theme_color_override("font_color", Color(0.85, 0.83, 0.92))
	resized.connect(_layout)
	_layout()


func _make_label(align: HorizontalAlignment, font_size: int) -> Label:
	var l := Label.new()
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


## 판의 가로 범위 (글자와 막대는 이 안에만 둔다)
func _plate_left() -> float:
	return size.x * PLATE_L + PAD


func _plate_right() -> float:
	return size.x * PLATE_R - PAD


func _layout() -> void:
	# 한 줄: 제목 (왼쪽) · 단계 (가운데) · 쓰러짐과 바닥 (오른쪽), 그 아래: 칸 막대
	var h := size.y
	var x0 := _plate_left()
	var pw := _plate_right() - x0
	var row := Vector2(x0, h * TEXT_TOP)
	var row_size := Vector2(pw, h * TEXT_H)
	_title.position = row
	_title.size = row_size
	_phase.position = row
	_phase.size = row_size
	_info.position = row
	_info.size = row_size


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
	_art_used = Rect2(Vector2.ZERO, _bg.get_size()) if _bg != null else Rect2()
	if _bg != null:
		_art_used = _visible_extent(_bg.get_image())
	queue_redraw()


## 눈에 보이는 장식의 범위 (알파 0.2 이상). 흐릿한 안개 픽셀은 무시해서 그림마다 폭을 같게 잰다
func _visible_extent(img: Image) -> Rect2:
	var w := img.get_width()
	var h := img.get_height()
	var left := w
	var right := -1
	var top := h
	var bottom := -1
	for x in w:
		for y in h:
			if img.get_pixel(x, y).a >= 0.2:
				left = mini(left, x)
				right = maxi(right, x)
				top = mini(top, y)
				bottom = maxi(bottom, y)
	if right < 0:
		return Rect2(Vector2.ZERO, Vector2(w, h))
	return Rect2(Vector2(left, top), Vector2(right - left + 1, bottom - top + 1))


func _draw() -> void:
	if _bg != null:
		# 장식 폭이 ART_WIDTH 가 되도록 배율을 정하고, 장식 가운데를 바 가운데에 맞춘다
		var k := ART_WIDTH / _art_used.size.x
		var origin := size * 0.5 - (_art_used.position + _art_used.size * 0.5) * k
		draw_texture_rect(_bg, Rect2(origin, _bg.get_size() * k), false)
	else:
		draw_rect(Rect2(Vector2.ZERO, size), TRACK)
	if _total <= 0:
		return
	var x0 := _plate_left()
	var width := _plate_right() - x0
	var bar_top := size.y * BAR_TOP
	var bar_h := size.y * BAR_H
	var seg := (width - GAP * (_total - 1)) / _total
	for i in _total:
		var rect := Rect2(x0 + i * (seg + GAP), bar_top, seg, bar_h)
		draw_rect(rect, DONE if i < _done else TODO)
		if i == _active:
			draw_rect(Rect2(rect.position, Vector2(rect.size.x * _fill, rect.size.y)), _phase_color)
