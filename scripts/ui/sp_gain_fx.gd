## SP 획득 연출 공통 노드 (UI-FEEDBACK-01-STEP-04, B안 별빛형).
## 실제 지급이 일어난 자리에서 owner (창고 방) 가 grant() 를 부른다. 지급 로직은 건드리지 않고 표시만 한다.
## 0.3초 이내 연속 획득은 한 번에 합산해 실제 지급량의 합으로 표시한다 (슬라이딩 창: 마지막 획득 뒤 0.3초).
class_name SpGainFx
extends Node2D

const MERGE_SEC := 0.3  # 연속 획득 합산 창
const NUMBER_SEC := 0.8  # 숫자 지속
const STAR_SEC := 0.65  # 별빛 지속
const RISE := 20.0  # 숫자 상승 거리 (대표 승인 최종 수치 20px, R02)
const MAX_LIVE := 2  # 동시에 떠 있는 연출 수 (무분별한 중첩 방지)
const TEXT_COLOR := Color("#FFDA69")
const OUTLINE_COLOR := Color("#4A2C12")
const OUTLINE_SIZE := 5  # 기존 연출 외곽선 두께를 따른다
const FONT_SIZE := 24
const VIEW := Vector2(1280, 720)
## 좌우 여백: 별빛 최외곽 (중심 기준 약 ±75px, 확대 1.12 포함) 이 화면 안에 남도록 잡는다
const EDGE_MARGIN := 90.0
const TOP_MARGIN := 40.0  # 상단 HUD 아래 여유 (이보다 위면 캐릭터 아래로 내린다)

## 마지막 합산 결과 (테스트 · 디버그 확인용)
var last_batch := 0
## 상승 거리 (px). 제품은 RISE 기본값을 쓴다. 비교 검수 임시 환경에서만 바꾼다
var rise := RISE
var _pending := 0
var _pending_pos := Vector2.ZERO
var _pending_off := Vector2.ZERO  # STEP-05-R02: 추적 대상 기준 오프셋 (절대 좌표 누적 없이 매 프레임 계산)
var _pending_target: Node2D = null
var _merge_left := 0.0
var _live: Array[Node2D] = []
## STEP-05-R02: 추적 중인 연출 상태. 상승은 경과 시간으로 따로 계산해 캐릭터 이동과 독립시킨다
var _tracks: Array[Dictionary] = []


func _ready() -> void:
	# 캐릭터 이동(플레이어 _process) 이 끝난 뒤 위치를 맞춰 떨림 · 1프레임 지연을 막는다
	process_priority = 1000


func _process(delta: float) -> void:
	_update_tracks(delta)
	if _pending <= 0:
		return
	_merge_left -= delta
	if _merge_left <= 0.0:
		_flush()


## 추적 연출의 위치를 대상(뚱냥이) 기준으로 매 프레임 다시 계산한다. 누적 이동 없이 대상 좌표 + 기준 오프셋 + 경과 상승량
func _update_tracks(delta: float) -> void:
	var done: Array[Dictionary] = []
	for tr in _tracks:
		var root: Node2D = tr["root"]
		if not is_instance_valid(root):
			done.append(tr)
			continue
		tr["t"] = float(tr["t"]) + delta
		var t := clampf(float(tr["t"]) / NUMBER_SEC, 0.0, 1.0)
		var target: Node2D = tr["target"]
		var head: Vector2 = (target.position if is_instance_valid(target) else Vector2(tr["last"])) + tr["off"]
		tr["last"] = head
		var x := clampf(head.x, EDGE_MARGIN, VIEW.x - EDGE_MARGIN)
		root.position = Vector2(x, head.y - rise * t)
		if t >= 1.0:
			done.append(tr)
	for tr in done:
		_tracks.erase(tr)
		_finish(tr["root"])


## 획득 1회. n 이 0 이하면 아무것도 하지 않는다. pos 는 뚱냥이 머리 위 기준 점 (이 노드의 좌표계).
## follow 가 있으면 그 노드를 매 프레임 추적한다 (STEP-05-R02). 없으면 기준 점에 고정한다 (A안, 이전 방식)
func grant(n: int, pos: Vector2, follow: Node2D = null) -> void:
	if n <= 0:
		return
	_pending += n
	_pending_pos = pos
	_pending_target = follow
	_pending_off = pos - follow.position if follow != null else Vector2.ZERO
	_merge_left = MERGE_SEC


## 합산 대기 중인 연출을 버린다 (보자기 개방 등). 이미 재생 중인 연출은 끝까지 재생한다
func discard_pending() -> void:
	_pending = 0
	_merge_left = 0.0


## 화면 전환 · 노드 해제 시: 대기 중인 합산과 떠 있는 연출을 모두 정리한다
func clear() -> void:
	discard_pending()
	for node in _live:
		if is_instance_valid(node):
			node.queue_free()
	_live.clear()
	_tracks.clear()


func pending_amount() -> int:
	return _pending


func _flush() -> void:
	var total := _pending
	_pending = 0
	_merge_left = 0.0
	last_batch = total
	if is_inside_tree():
		if _pending_target != null and is_instance_valid(_pending_target):
			var head := _pending_target.position + _pending_off
			var placed := _place(head)
			_spawn(total, placed, _pending_target, placed - _pending_target.position)
		else:
			_spawn(total, _place(_pending_pos), null, Vector2.ZERO)
	_pending_target = null


## 머리 위 중앙. 위쪽 공간이 부족하면 캐릭터 아래, 좌우는 화면 안으로 클램프한다
func _place(head: Vector2) -> Vector2:
	var x := clampf(head.x, EDGE_MARGIN, VIEW.x - EDGE_MARGIN)
	var y := head.y
	if y < TOP_MARGIN + 30.0:
		y = head.y + 110.0
	return Vector2(x, y)


func _spawn(n: int, at: Vector2, target: Node2D, off: Vector2) -> void:
	while _live.size() >= MAX_LIVE:
		var old: Node2D = _live.pop_front()
		_drop_track(old)
		if is_instance_valid(old):
			old.queue_free()
	var root := Node2D.new()
	root.position = at
	root.z_index = 22
	add_child(root)
	_live.append(root)
	if target != null:
		_tracks.append({"root": root, "target": target, "off": off, "last": at, "t": 0.0})

	var label := Label.new()
	label.text = "+%d SP" % n
	label.position = Vector2(-60, -18)
	label.size = Vector2(120, 36)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	if FontService.bold != null:
		label.add_theme_font_override("font", FontService.bold)
	label.add_theme_color_override("font_color", TEXT_COLOR)
	label.add_theme_color_override("font_outline_color", OUTLINE_COLOR)
	label.add_theme_constant_override("outline_size", OUTLINE_SIZE)
	root.add_child(label)

	# 별빛 3개 (코드 도형)
	var stars: Array[Polygon2D] = []
	var star_spec := [[Vector2(-56, -20), 9.0, TEXT_COLOR], [Vector2(56, -14), 7.0, Color("#FFF6C8")], [Vector2(0, -36), 6.0, TEXT_COLOR]]
	for spec in star_spec:
		var star := _sparkle(spec[2], spec[1])
		star.position = spec[0]
		star.scale = Vector2.ZERO
		root.add_child(star)
		stars.append(star)

	# 숫자: 살짝 확대 → 상승 + 페이드아웃, 0.8초
	root.scale = Vector2(0.6, 0.6)
	# 숫자: 모든 축을 같은 시작 시각에 병렬로 건다 (전체 0.8초)
	var scale_tw := root.create_tween()
	scale_tw.tween_property(root, "scale", Vector2(1.12, 1.12), 0.12).set_trans(Tween.TRANS_BACK)
	scale_tw.tween_property(root, "scale", Vector2.ONE, 0.08)
	if target == null:
		# 고정 기준 (A안 방식): 상승 Tween 후 해제
		var move_tw := root.create_tween()
		move_tw.tween_property(root, "position:y", at.y - rise, NUMBER_SEC)
		move_tw.tween_callback(_finish.bind(root))
	# 추적 연출은 _update_tracks 가 위치 · 상승 · 해제를 맡는다 (STEP-05-R02)
	var fade_tw := root.create_tween()
	fade_tw.tween_property(root, "modulate:a", 0.0, 0.35).set_delay(NUMBER_SEC - 0.35)

	# 별빛: 0.65초 동안 커졌다가 사라지고 회전 (반복 없음)
	for star in stars:
		var st := star.create_tween()
		st.tween_property(star, "scale", Vector2.ONE, STAR_SEC * 0.3)
		st.tween_property(star, "scale", Vector2.ZERO, STAR_SEC * 0.7)
		st.tween_callback(star.queue_free)  # 별빛 노드는 0.65초에 바로 해제 (숫자보다 먼저 사라져도 된다)
		var rot := star.create_tween()
		rot.tween_property(star, "rotation", TAU, STAR_SEC)


func _drop_track(root: Node2D) -> void:
	for tr in _tracks:
		if tr["root"] == root:
			_tracks.erase(tr)
			return


func _finish(root: Node2D) -> void:
	_drop_track(root)
	_live.erase(root)
	if is_instance_valid(root):
		root.queue_free()


## 4점 별 모양 (반짝이)
func _sparkle(color: Color, radius: float) -> Polygon2D:
	var poly := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 8:
		var a := TAU * i / 8.0
		var rr := radius if i % 2 == 0 else radius * 0.3
		pts.append(Vector2(cos(a), sin(a)) * rr)
	poly.polygon = pts
	poly.color = color
	return poly
