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
## 그림 10장은 모두 같은 크기 (THEME_SIZE) 캔버스다: 시트의 같은 좌우 범위로 자르고, 가운데 판의 세로 중심을 맞췄다
const THEME_SIZE := Vector2(1004, 125)
## 글자와 칸 막대를 놓는 자리 (그림 픽셀 좌표). 10장 모두 같은 자리를 써서 바 크기 · 위치가 던전마다 같다.
## 10장의 가운데 판이 모두 겹치는 영역이다 (가장 좁은 판 = 던전 6 얼음의 좌우, 던전 3 숲 덩굴 아래).
## 그림을 바꾸면 이 영역이 모든 판 안에 드는지 다시 잰다
const THEME_INNER := Rect2(227, 50, 555, 53)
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
## 용사 (0.12.6): 칸 막대 위를 걷는다. 그림이 나올 때까지 코드로 그린 임시 모양
const HERO_H := 22.0
const HERO_SPEED := 180.0
const FAINT_SEC := 1.2
## 용사 그림 (샘플, 0.12.7): 걷기 시트 4프레임 (프레임당 64x64) 과 쓰러짐 그림. 없으면 위 코드 모양을 쓴다
const WALK_SHEET_PATH := "res://art/ui/dungeon_bar/hero_walk_sheet.png"
const FAINT_SPRITE_PATH := "res://art/ui/dungeon_bar/hero_faint.png"
const SPRITE_FRAME := 64.0
const SPRITE_DRAW := 32.0  # 칸 막대에 맞춰 화면에 그리는 크기 (그림 원본의 절반)
const WALK_FPS := 8.0
## 3번 던전 틀의 오른쪽 바위 윗면 가운데 (틀 그림 픽셀 좌표). 걷지 않을 때 용사가 여기 선다
const ROCK_THEME := 3
const ROCK_TOP := Vector2(937, 89)
static var _tex_cache := {}
var _walking := false
var _hero_x := -1.0
var _walk_t := 0.0
var _faint_left := 0.0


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
	var r: Rect2 = THEME_INNER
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


## 칸 하나의 가운데 x (용사가 서는 자리). 칸 수와 칸 사이 간격으로 정한다
static func slot_center_x(index: int, total: int, x0: float, width: float, gap: float) -> float:
	var seg := (width - gap * (total - 1)) / total
	return x0 + index * (seg + gap) + seg / 2.0


## 용사 상태: walking 이면 걷고, 아니면 칸 위에 선다. 요청 중이거나 전투가 없으면 걷지 않는다
func set_hero(walking: bool) -> void:
	_walking = walking


## 쓰러짐: 잠깐 누운 모양으로 바뀐다
func faint() -> void:
	_faint_left = FAINT_SEC


func _process(delta: float) -> void:
	_faint_left = maxf(0.0, _faint_left - delta)
	if _walking:
		_walk_t += delta
	var target := _hero_target_x()
	if _hero_x < 0.0:
		_hero_x = target
	_hero_x = move_toward(_hero_x, target, HERO_SPEED * delta)
	queue_redraw()


## 용사가 설 x: 진행 중인 칸의 가운데 (없으면 끝난 칸 끝)
func _hero_target_x() -> float:
	var x0 := 14.0
	var width := size.x - 28.0
	var gap := GAP
	if _theme != null:
		var r := inner_rect()
		x0 = r.position.x
		width = r.size.x
		gap = 4.0
	if _active >= 0 and _active < _total:
		return slot_center_x(_active, _total, x0, width, gap)
	if _done > 0:
		return slot_center_x(mini(_done, _total) - 1, _total, x0, width, gap)
	return x0


## 그림 파일을 한 번만 읽어 쓴다. 파일이 없으면 null (코드 모양으로 그린다)
static func _load_tex(path: String) -> Texture2D:
	if not _tex_cache.has(path):
		var img := Image.load_from_file(path)
		_tex_cache[path] = ImageTexture.create_from_image(img) if img != null and not img.is_empty() else null
	return _tex_cache[path]


func _draw_hero() -> void:
	if _total <= 0 or _hero_x < 0.0:
		return
	var r := inner_rect()
	var base := Vector2(_hero_x, r.end.y - THEME_BAR_H - 4.0 if _theme != null else BAR_TOP - 4.0)
	# 쉬는 동안 (걷지 않을 때) 3번 던전 틀의 오른쪽 바위 위에 올라선다 (그림 좌표 기준 바위 윗면 가운데)
	if _theme != null and _theme_no == ROCK_THEME and not _walking:
		var d := theme_rect()
		base = d.position + ROCK_TOP * (d.size.x / _theme.get_size().x)
	var walk_tex := _load_tex(WALK_SHEET_PATH)
	var faint_tex := _load_tex(FAINT_SPRITE_PATH)
	if walk_tex != null and faint_tex != null:
		var feet := base + Vector2(-SPRITE_DRAW * 0.5, 0)
		if _faint_left > 0.0:
			draw_texture_rect(faint_tex, Rect2(feet + Vector2(-SPRITE_DRAW * 0.5, -SPRITE_DRAW), Vector2(SPRITE_DRAW, SPRITE_DRAW)), false)
		else:
			var frame := int(_walk_t * WALK_FPS) % 4 if _walking else 0
			var src := Rect2(frame * SPRITE_FRAME, 0, SPRITE_FRAME, SPRITE_FRAME)
			draw_texture_rect_region(walk_tex, Rect2(feet + Vector2(0, -SPRITE_DRAW), Vector2(SPRITE_DRAW, SPRITE_DRAW)), src)
		return
	var col := Color(0.97, 0.93, 0.85)
	var line := Color(0.2, 0.12, 0.1)
	if _faint_left > 0.0:
		# 쓰러짐: 옆으로 누운 모양
		draw_circle(base + Vector2(-8, -6), 4.0, col)
		draw_line(base + Vector2(-4, -6), base + Vector2(10, -6), line, 3.0)
		draw_line(base + Vector2(10, -6), base + Vector2(14, -2), line, 2.0)
		return
	var step := sin(_walk_t * TAU * 2.0) if _walking else 0.0
	var bob := absf(step) * -2.0
	var hip := base + Vector2(0, -7 + bob)
	draw_line(base + Vector2(0, -HERO_H + 6 + bob), hip, line, 3.0)  # 몸통
	draw_circle(base + Vector2(0, -HERO_H + 2 + bob), 4.5, col)  # 머리
	draw_line(hip, hip + Vector2(-4 * step, 6), line, 2.5)  # 다리
	draw_line(hip, hip + Vector2(4 * step, 6), line, 2.5)
	draw_line(base + Vector2(0, -HERO_H + 9 + bob), base + Vector2(-4 * step, -HERO_H + 13 + bob), line, 2.0)  # 팔
	draw_line(base + Vector2(0, -HERO_H + 9 + bob), base + Vector2(4 * step, -HERO_H + 13 + bob), line, 2.0)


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
	_draw_hero()
