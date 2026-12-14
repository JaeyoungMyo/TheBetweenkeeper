# 프롤로그 재생기 (P-02): 승인 원화 7장을 타임라인대로 하드컷으로 보여준다.
# 독립 씬으로만 쓴다. 게임 시작 · 씬 이동 · 앱 종료는 하지 않고, 끝나면 finished 신호를 재생당 한 번 보낸다.
extends Control

signal finished(reason: String)

const TIMELINE_PATH := "res://data/prologue/timeline.json"
## 진입 직후 입력 무시 시간 (앞 화면에서 누른 Enter 가 재생 첫 순간에 넘어가지 않게)
const ENTRY_GRACE_SEC := 0.3
const REASON_COMPLETED := "completed"
const REASON_SKIPPED := "skipped"
const REASON_ERROR := "error"

## 자동 재생 (독립 실행용). 상위 호출자는 false 로 두고 start() 를 직접 부른다
@export var autoplay := true

var _entries: Array = []
var _textures: Array = []
var _elapsed := 0.0
var _current := -1
var _grace := 0.0
var _running := false
var _done := false
var _focus_lost := false
var _background: ColorRect
var _image: TextureRect
## 마지막 종료 사유 (completed · skipped · error). 아직 끝나지 않았으면 빈 문자열
var last_reason := ""


static func load_timeline(path: String = TIMELINE_PATH) -> Array:
	if not FileAccess.file_exists(path):
		return []
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if typeof(parsed) == TYPE_ARRAY else []


## 순수 함수: 경과 시간이 속한 컷 번호 (범위 밖이면 -1)
static func cut_index_at(entries: Array, t: float) -> int:
	for i in entries.size():
		var e: Dictionary = entries[i]
		if t >= float(e["start"]) and t < float(e["end"]):
			return i
	return -1


static func total_sec(entries: Array) -> float:
	return float(entries[-1]["end"]) if not entries.is_empty() else 0.0


## 타임라인 검증: 0초부터 빈틈 없이 이어져야 한다. 문제가 없으면 빈 문자열
static func validate(entries: Array) -> String:
	if entries.is_empty():
		return "타임라인이 비어 있다"
	var expect_start := 0.0
	for i in entries.size():
		var e = entries[i]
		if typeof(e) != TYPE_DICTIONARY or not e.has("file") or not e.has("start") or not e.has("end"):
			return "컷 %d 형식 오류" % i
		if not is_equal_approx(float(e["start"]), expect_start) or float(e["end"]) <= float(e["start"]):
			return "컷 %d 시간 불연속" % i
		expect_start = float(e["end"])
	return ""


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_background = ColorRect.new()
	_background.color = Color.BLACK
	_background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_background)
	_image = TextureRect.new()
	_image.set_anchors_preset(Control.PRESET_FULL_RECT)
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	# 비율 유지 · 중앙 정렬: 원본을 늘리거나 잘라 채우지 않는다
	_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(_image)
	if autoplay:
		finished.connect(func(reason: String) -> void: print("PROLOGUE_END reason=%s" % reason))
		start(load_timeline())


## 재생 시작. 타임라인과 원화를 모두 먼저 확인하고, 하나라도 틀리면 화면을 띄우지 않고 error 로 끝낸다
func start(entries: Array) -> void:
	if _running or _done:
		return
	var err := validate(entries)
	if err == "":
		for e in entries:
			if not ResourceLoader.exists(e["file"]):
				err = "원화 없음: %s" % e["file"]
				break
	var textures: Array = []
	if err == "":
		for e in entries:
			var tex := load(e["file"]) as Texture2D
			if tex == null:
				err = "원화 로드 실패: %s" % e["file"]
				break
			textures.append(tex)
	if err != "":
		_finish(REASON_ERROR, err)
		return
	_entries = entries
	_textures = textures
	_elapsed = 0.0
	_current = -1
	_grace = ENTRY_GRACE_SEC
	_running = true
	_show_cut(0)
	set_process(true)
	set_process_unhandled_input(true)


## 경과 시간을 delta 만큼 진행한다. 컷은 누적 시간으로 정하므로 프레임 지연이 전체 길이를 밀지 않는다
func advance(delta: float) -> void:
	if not _running or _focus_lost:
		return
	_grace = maxf(0.0, _grace - delta)
	_elapsed += delta
	if _elapsed >= total_sec(_entries):
		_finish(REASON_COMPLETED)
		return
	_show_cut(cut_index_at(_entries, _elapsed))


func _process(delta: float) -> void:
	advance(delta)


func _unhandled_input(event: InputEvent) -> void:
	if not _running:
		return
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if event.keycode != KEY_ESCAPE and event.keycode != KEY_ENTER and event.keycode != KEY_KP_ENTER:
		return
	var vp := get_viewport()
	if vp != null:
		vp.set_input_as_handled()
	if _grace > 0.0:
		return
	_finish(REASON_SKIPPED)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_focus_lost = true
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_focus_lost = false


func is_running() -> bool:
	return _running


func current_cut() -> int:
	return _current


func elapsed() -> float:
	return _elapsed


func _show_cut(i: int) -> void:
	if i < 0 or i == _current or _image == null:
		return
	_current = i
	_image.texture = _textures[i]


func _finish(reason: String, message := "") -> void:
	if _done:
		return
	_done = true
	_running = false
	last_reason = reason
	set_process(false)
	set_process_unhandled_input(false)
	if _image != null:
		_image.texture = null
	_textures.clear()
	if message != "":
		push_warning("프롤로그: " + message)
	finished.emit(reason)
