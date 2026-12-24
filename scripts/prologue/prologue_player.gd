# 프롤로그 재생기 (P-03): 승인 원화 7장 + 로고 · 암전을 타임라인대로 보여 준다.
# 자막 · 게시문 · 계약서 · 흰 전환 · 흔들림 · 음향(전용 채널)은 모두 경과 시간의 함수로 그린다.
# 독립 씬으로만 쓴다. 게임 시작 · 씬 이동 · 앱 종료는 하지 않고, 끝나면 finished 신호를 재생당 한 번 보낸다.
extends Control

signal finished(reason: String)

const TIMELINE_PATH := "res://data/prologue/timeline.json"
## 진입 직후 입력 무시 시간 (앞 화면에서 누른 Enter 가 재생 첫 순간에 넘어가지 않게)
const ENTRY_GRACE_SEC := 0.3
const REASON_COMPLETED := "completed"
const REASON_SKIPPED := "skipped"
const REASON_ERROR := "error"
const BGM_PATH := "res://assets/audio/bgm/theme_main.ogg"
const SFX_DROP_PATH := "res://assets/audio/sfx/quest_fail_spill.ogg"
const FADE_IN_SEC := 0.6
const FLASH_SEC := 0.3
const SHAKE_SEC := 0.6
const SHAKE_AMP := 8.0
const SUBTITLE_SIZE := 30
const SUBTITLE_BOTTOM_MARGIN := 36.0
const BOARD_MAIN_SIZE := 26
const BOARD_SMALL_SIZE := 18
const CONTRACT_SIZE := 40
## 계약서 글자 기울기 (도). 음수 = 오른쪽이 위로 올라감
const CONTRACT_TILT_DEG := -3.0
const BIG_SIZE := 56

## 자동 재생 (독립 실행용). 상위 호출자는 false 로 두고 start() 를 직접 부른다
@export var autoplay := true

var _entries: Array = []
var _textures: Dictionary = {}
var _elapsed := 0.0
var _current := -1
var _grace := 0.0
var _running := false
var _done := false
var _focus_lost := false
var _events: Array = []
var _image_rect := Rect2()
var _stage: Control
var _image: TextureRect
var _fade: ColorRect
var _flash: ColorRect
var _subtitle: Label
var _big: Label
var _board_panel: ColorRect
var _board_main: Label
var _board_small: Label
var _contract_panel: ColorRect
var _contract_a: Label
var _contract_b: Label
var _bgm: AudioStreamPlayer
var _sfx: AudioStreamPlayer
## 프롤로그가 시작한 도장음 재생의 소유 토큰 (0 = 없음). 종료 시 이 재생만 정지한다 (F02)
var _stamp_token := 0
## 마지막 종료 사유 (completed · skipped · error). 아직 끝나지 않았으면 빈 문자열
var last_reason := ""


static func load_timeline(path: String = TIMELINE_PATH) -> Array:
	if not FileAccess.file_exists(path):
		return []
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if typeof(parsed) == TYPE_ARRAY else []


## 순수 함수: 경과 시간이 속한 구간 번호 (범위 밖이면 -1)
static func cut_index_at(entries: Array, t: float) -> int:
	for i in entries.size():
		var e: Dictionary = entries[i]
		if t >= float(e["start"]) and t < float(e["end"]):
			return i
	return -1


static func total_sec(entries: Array) -> float:
	return float(entries[-1]["end"]) if not entries.is_empty() else 0.0


## 타임라인 검증: 0초부터 빈틈 없이 이어져야 한다. 원화 구간 (cut) 은 file 이 필요하다. 문제가 없으면 빈 문자열
static func validate(entries: Array) -> String:
	if entries.is_empty():
		return "타임라인이 비어 있다"
	var expect_start := 0.0
	for i in entries.size():
		var e = entries[i]
		if typeof(e) != TYPE_DICTIONARY or not e.has("start") or not e.has("end"):
			return "구간 %d 형식 오류" % i
		if not is_equal_approx(float(e["start"]), expect_start) or float(e["end"]) <= float(e["start"]):
			return "구간 %d 시간 불연속" % i
		if str(e.get("kind", "cut")) == "cut" and not e.has("file"):
			return "구간 %d 원화 경로 없음" % i
		expect_start = float(e["end"])
	return ""


## 원본 비율을 지키며 박스 안에 중앙 정렬했을 때의 표시 영역
static func fit_rect(img: Vector2, box: Vector2) -> Rect2:
	if img.x <= 0.0 or img.y <= 0.0 or box.x <= 0.0 or box.y <= 0.0:
		return Rect2(Vector2.ZERO, box)
	var s := minf(box.x / img.x, box.y / img.y)
	var size := img * s
	return Rect2((box - size) * 0.5, size)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	load("res://autoload/settings_service.gd").ensure_buses()
	_build_nodes()
	resized.connect(_layout)
	if autoplay:
		finished.connect(func(reason: String) -> void: print("PROLOGUE_END reason=%s" % reason))
		start(load_timeline())


func _build_nodes() -> void:
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_stage = Control.new()
	_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_stage)
	_image = TextureRect.new()
	_image.set_anchors_preset(Control.PRESET_FULL_RECT)
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	# 비율 유지 · 중앙 정렬: 원본을 늘리거나 잘라 채우지 않는다 (미세 검은 여백 허용)
	_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_stage.add_child(_image)
	_flash = ColorRect.new()
	_flash.color = Color.WHITE
	_flash.modulate.a = 0.0
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.add_child(_flash)
	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.add_child(_fade)
	# 게시문 뒤 어두운 판은 두지 않는다 (글자가 양피지 위에 바로 올라간다). 노드는 표시 상태 확인용으로 남긴다
	_board_panel = _panel(Color(0.08, 0.06, 0.04, 0.0))
	_board_main = _label(BOARD_MAIN_SIZE, HORIZONTAL_ALIGNMENT_CENTER, VERTICAL_ALIGNMENT_TOP)
	_board_small = _label(BOARD_SMALL_SIZE, HORIZONTAL_ALIGNMENT_LEFT, VERTICAL_ALIGNMENT_TOP)
	_contract_panel = _panel(Color(0, 0, 0, 0.0))
	_contract_a = _label(CONTRACT_SIZE, HORIZONTAL_ALIGNMENT_CENTER, VERTICAL_ALIGNMENT_CENTER)
	_contract_b = _label(CONTRACT_SIZE, HORIZONTAL_ALIGNMENT_CENTER, VERTICAL_ALIGNMENT_CENTER)
	_contract_b.add_theme_color_override("font_color", Color(0.9, 0.12, 0.1))
	_subtitle = _label(SUBTITLE_SIZE, HORIZONTAL_ALIGNMENT_CENTER, VERTICAL_ALIGNMENT_BOTTOM)
	_big = _label(BIG_SIZE, HORIZONTAL_ALIGNMENT_CENTER, VERTICAL_ALIGNMENT_CENTER)
	_bgm = AudioStreamPlayer.new()
	_bgm.bus = "BGM"
	add_child(_bgm)
	_sfx = AudioStreamPlayer.new()
	_sfx.bus = "SFX"
	add_child(_sfx)


func _panel(c: Color) -> ColorRect:
	var p := ColorRect.new()
	p.color = c
	p.visible = false
	_stage.add_child(p)
	return p


func _label(font_size: int, h: int, v: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", Color(1, 0.97, 0.9))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 6)
	l.horizontal_alignment = h
	l.vertical_alignment = v
	l.visible = false
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(l)
	return l


## 원화 표시 영역 기준으로 게시문 · 계약서를 맞춘다 (창 크기가 바뀌어도 같은 자리)
func _layout() -> void:
	if _image == null:
		return
	var img := Vector2(1672, 941)
	if _image.texture != null:
		img = _image.texture.get_size()
	_image_rect = fit_rect(img, size)
	_place(_board_panel, _entry_rect("board"))
	if _board_panel.visible:
		var r := _entry_rect("board")
		_board_main.position = r.position + Vector2(12, 64)
		_board_main.size = Vector2(r.size.x - 24, r.size.y * 0.8 - 46.0)
		_board_small.position = Vector2(r.position.x + 12, r.position.y + r.size.y * 0.9)
		_board_small.size = Vector2(r.size.x - 24, r.size.y * 0.08)
	# 자막 · 암전 글은 앵커 없이 화면 전체 크기로 직접 맞춘다 (창 크기 변화에도 같은 자리)
	_subtitle.position = Vector2.ZERO
	# 폭을 먼저 맞춘다: 줄바꿈 최소 높이는 현재 폭 기준이라, 폭이 1 인 처음 상태에서 높이를 잡으면 한 글자씩 줄바꿈되어 717 로 굳는다
	_subtitle.size.x = size.x
	_subtitle.size.y = size.y - SUBTITLE_BOTTOM_MARGIN
	_big.position = Vector2.ZERO
	_big.size = size
	var c := _entry_rect("contract")
	_place(_contract_panel, c)
	_contract_a.position = c.position
	_contract_a.size = Vector2(c.size.x, c.size.y * 0.5)
	_contract_b.position = c.position + Vector2(0, c.size.y * 0.5)
	_contract_b.size = Vector2(c.size.x, c.size.y * 0.5)
	# 계약서 글자는 살짝 기울여 손으로 쓴 느낌을 준다 (중심 기준 회전, 위치는 그대로)
	for l in [_contract_a, _contract_b]:
		l.pivot_offset = l.size * 0.5
		l.rotation = deg_to_rad(CONTRACT_TILT_DEG)


func _entry_rect(key: String) -> Rect2:
	var seg: Dictionary = _entries[_current] if _current >= 0 and _current < _entries.size() else {}
	var spec = seg.get(key, {})
	var n: Array = spec.get("rect", [0.0, 0.0, 1.0, 1.0]) if typeof(spec) == TYPE_DICTIONARY else [0.0, 0.0, 1.0, 1.0]
	return Rect2(_image_rect.position.x + _image_rect.size.x * float(n[0]),
		_image_rect.position.y + _image_rect.size.y * float(n[1]),
		_image_rect.size.x * float(n[2]), _image_rect.size.y * float(n[3]))


func _place(node: Control, r: Rect2) -> void:
	node.position = r.position
	node.size = r.size


## 재생 시작. 타임라인과 원화를 모두 먼저 확인하고, 하나라도 틀리면 화면을 띄우지 않고 error 로 끝낸다
func start(entries: Array) -> void:
	if _running or _done:
		return
	var err := validate(entries)
	var textures := {}
	if err == "":
		for e in entries:
			if str(e.get("kind", "cut")) != "cut":
				continue
			var path: String = e["file"]
			var tex: Texture2D = null
			if ResourceLoader.exists(path):
				tex = load(path) as Texture2D
			if tex == null:
				err = "원화 로드 실패: %s" % path
				break
			textures[path] = tex
	if err != "":
		_finish(REASON_ERROR, err)
		return
	_entries = entries
	_textures = textures
	_elapsed = 0.0
	_current = -1
	_grace = ENTRY_GRACE_SEC
	_running = true
	_update_segment(0)
	_update_effects(0.0)
	set_process(true)
	set_process_unhandled_input(true)


## 경과 시간을 delta 만큼 진행한다. 구간은 누적 시간으로 정하므로 프레임 지연이 전체 길이를 밀지 않는다
func advance(delta: float) -> void:
	if not _running or _focus_lost:
		return
	_grace = maxf(0.0, _grace - delta)
	_elapsed += delta
	if _elapsed >= total_sec(_entries):
		_finish(REASON_COMPLETED)
		return
	var idx := cut_index_at(_entries, _elapsed)
	_update_segment(idx)
	_update_effects(_elapsed - float(_entries[idx]["start"]))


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
		_set_audio_paused(true)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_focus_lost = false
		_set_audio_paused(false)


func _set_audio_paused(p: bool) -> void:
	if _bgm != null:
		_bgm.stream_paused = p
	if _sfx != null:
		_sfx.stream_paused = p


## 구간이 바뀔 때 한 번만: 화면 내용과 음향 이벤트
func _update_segment(i: int) -> void:
	if i < 0 or i == _current or _stage == null:
		return
	_current = i
	var seg: Dictionary = _entries[i]
	var kind := str(seg.get("kind", "cut"))
	var tex: Texture2D = null
	if kind == "cut":
		tex = _textures.get(seg["file"])
	elif kind == "logo" and seg.has("file") and ResourceLoader.exists(seg["file"]):
		tex = load(seg["file"]) as Texture2D
	_image.texture = tex
	_image.visible = tex != null
	_subtitle.size.x = size.x  # 글을 넣기 전에 폭을 맞춘다 (폭 1 에서 잰 줄바꿈 높이가 남지 않게)
	_subtitle.text = str(seg.get("text", ""))
	_subtitle.visible = _subtitle.text != ""
	var big := str(seg.get("big", ""))
	if big == "" and kind == "logo" and tex == null:
		big = str(seg.get("fallback", ""))
		_events.append("logo:fallback")
	_big.text = big
	_big.visible = big != ""
	var board: Dictionary = seg.get("board", {})
	_board_panel.visible = not board.is_empty()
	_board_main.visible = _board_panel.visible
	_board_small.visible = _board_panel.visible
	_board_main.text = str(board.get("main", ""))
	_board_small.text = str(board.get("small", ""))
	var contract: Dictionary = seg.get("contract", {})
	var lines: Array = contract.get("lines", [])
	_contract_panel.visible = lines.size() == 2
	_contract_a.visible = _contract_panel.visible
	_contract_b.visible = _contract_panel.visible
	if _contract_panel.visible:
		_contract_a.text = str(lines[0])
		_contract_b.text = str(lines[1])
	if seg.has("bgm"):
		_play_bgm(str(seg["bgm"]))
	if seg.has("sfx"):
		_play_sfx(str(seg["sfx"]))
	_layout()


func _play_bgm(action: String) -> void:
	if action == "stop":
		_bgm.stop()
		_events.append("bgm:stop")
		return
	var stream: AudioStream = null
	if ResourceLoader.exists(BGM_PATH):
		stream = load(BGM_PATH) as AudioStream
	if stream == null:
		_events.append("bgm:missing")
		return
	_bgm.stream = stream
	_bgm.play()
	_events.append("bgm:play")


func _play_sfx(name: String) -> void:
	if name == "stamp":
		var bgm := get_node_or_null("/root/BgmService")
		if bgm != null:
			_stamp_token = bgm.play_sfx_token("stamp")
			if _stamp_token != 0:
				_events.append("sfx:stamp")
				return
	if name == "drop" and ResourceLoader.exists(SFX_DROP_PATH):
		_sfx.stream = load(SFX_DROP_PATH) as AudioStream
		_sfx.play()
		_events.append("sfx:drop")
		return
	# 맞는 음원이 저장소에 없는 효과음 (도장 충격음): 이벤트만 남기고 소리는 내지 않는다
	_events.append("sfx:%s:no_audio" % name)


## 구간 안의 시간 (local) 으로 그리는 효과: 페이드 인, 흰 전환, 흔들림
func _update_effects(local: float) -> void:
	if _current < 0 or _stage == null:
		return
	var seg: Dictionary = _entries[_current]
	_fade.modulate.a = clampf(1.0 - local / FADE_IN_SEC, 0.0, 1.0) if seg.get("fade_in", false) else 0.0
	_fade.visible = _fade.modulate.a > 0.0
	_flash.modulate.a = clampf(1.0 - local / FLASH_SEC, 0.0, 1.0) if seg.get("flash", false) else 0.0
	var shake := 0.0
	if seg.get("shake", false) and local < SHAKE_SEC:
		shake = sin(local * 45.0) * SHAKE_AMP * (1.0 - local / SHAKE_SEC)
	_image.position = Vector2(shake, 0.0)


func is_running() -> bool:
	return _running


func current_cut() -> int:
	return _current


func elapsed() -> float:
	return _elapsed


func subtitle_text() -> String:
	return _subtitle.text if _subtitle.visible else ""


func big_text() -> String:
	return _big.text if _big.visible else ""


func board_visible() -> bool:
	return _board_panel.visible


func contract_lines() -> Array:
	return [_contract_a.text, _contract_b.text] if _contract_panel.visible else []


func flash_alpha() -> float:
	return _flash.modulate.a


func events() -> Array:
	return _events.duplicate()


func audio_playing() -> bool:
	return _bgm.playing or _sfx.playing


func _stop_audio() -> void:
	_bgm.stop()
	_sfx.stop()
	_bgm.stream_paused = false
	_sfx.stream_paused = false


## F02: 끝내지 않고 노드가 해제되어도 (씬 전환 · 해제) 이 재생의 도장음은 정지한다
func _exit_tree() -> void:
	var bgm_exit := get_node_or_null("/root/BgmService")
	if bgm_exit != null and _stamp_token != 0:
		bgm_exit.stop_sfx_token(_stamp_token)
	_stamp_token = 0


func _finish(reason: String, message := "") -> void:
	if _done:
		return
	_done = true
	_running = false
	last_reason = reason
	set_process(false)
	set_process_unhandled_input(false)
	_stop_audio()
	# F02: 프롤로그가 시작한 도장음 재생만 정지한다 (다음 씬으로 잔류 방지). 다른 효과음 · 공통 BGM 은 건드리지 않는다
	var bgm_stop := get_node_or_null("/root/BgmService")
	if bgm_stop != null and _stamp_token != 0:
		bgm_stop.stop_sfx_token(_stamp_token)
	_stamp_token = 0
	if _image != null:
		_image.texture = null
	_textures.clear()
	if message != "":
		push_warning("프롤로그: " + message)
	finished.emit(reason)
