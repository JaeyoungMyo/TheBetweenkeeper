# 배경음 (오토로드). 업로드한 MIDI 를 렌더링한 OGG 를 BGM 버스로 무한 반복한다 (음량은 설정의 버스 음량)
# 긴급 요청이 진행 중이면 긴급 퀘스트 배경음 (urgent_quest.ogg, tools/render_bgm.py 로 MIDI 를 렌더링) 으로 바꾼다 (FADE_SEC 동안 교차)
# 긴급 요청이 진행 중이면 사이렌 (2.9초 주기 × 4 = 11.6초, 이음새 없이 자른 것) 을 배경음 위에 겹쳐 반복한다
extends Node

const STREAM_PATH := "res://audio/bgm/main_theme.ogg"
const SIREN_PATH := "res://audio/bgm/emergency_siren.ogg"
## 긴급 요청 중 배경음 (악기: 피아노 · 오르골 · 첼로 · 스트링 · 퍼커션)
const URGENT_PATH := "res://audio/bgm/urgent_quest.ogg"
## 배경음을 바꿀 때 교차 시간 (초)
const FADE_SEC := 1.0
## 긴급 요청 실패 (용사 쓰러짐, 아이템이 쏟아지는 소리). 한 번만 재생
const FAIL_PATH := "res://audio/sfx/quest_fail_spill.ogg"

var _player: AudioStreamPlayer
var _siren: AudioStreamPlayer
var _urgent: AudioStreamPlayer
## 0 = 평소 배경음, 1 = 긴급 배경음 (교차 진행 정도)
var _mix := 0.0
var _fail: AudioStreamPlayer


func _ready() -> void:
	SettingsService.ensure_buses()
	_player = _make_player(STREAM_PATH, "BGM")
	_player.process_mode = Node.PROCESS_MODE_ALWAYS
	_urgent = _make_player(URGENT_PATH, "BGM")
	_urgent.process_mode = Node.PROCESS_MODE_ALWAYS
	_urgent.volume_db = linear_to_db(0.0)
	# 사이렌은 게임이 멈추면 (메뉴 · 증강 선택) 같이 멈춘다
	_siren = _make_player(SIREN_PATH, "SFX")
	_siren.process_mode = Node.PROCESS_MODE_PAUSABLE
	_fail = AudioStreamPlayer.new()
	_fail.bus = "SFX"
	_fail.stream = load(FAIL_PATH)
	_fail.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_fail)
	var dm := get_node_or_null("/root/DungeonManager")
	if dm != null:
		dm.quest_result.connect(on_quest_result)
	_player.play()


## 나쁜 주문서 효과 경고음 (SCR-16). 쏟아지는 소리를 짧게 재사용한다
func play_warning() -> void:
	if _fail != null:
		_fail.play()


## 긴급 요청이 실패하면 쏟아지는 소리를 낸다 (사이렌은 _process 가 끈다)
func on_quest_result(r: Dictionary) -> void:
	if str(r.get("result", "")) == "failed":
		_fail.play()


func fail_sound_playing() -> bool:
	return _fail != null and _fail.playing


func _make_player(path: String, bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	var stream := load(path) as AudioStreamOggVorbis
	if stream != null:
		stream.loop = true
	p.stream = stream
	add_child(p)
	return p


func _process(delta: float) -> void:
	var want := quest_active()
	if want and not _siren.playing:
		_siren.play()
	elif not want and _siren.playing:
		_siren.stop()
	_update_mix(want, delta)


## 평소 배경음 ↔ 긴급 배경음 교차. 긴급 곡은 요청이 시작될 때 처음부터 틀고, 다 줄어들면 멈춘다
func _update_mix(urgent: bool, delta: float) -> void:
	if _urgent == null or _urgent.stream == null:
		return
	if urgent and not _urgent.playing:
		_urgent.play()
	_mix = move_toward(_mix, 1.0 if urgent else 0.0, delta / FADE_SEC)
	_player.volume_db = linear_to_db(maxf(1.0 - _mix, 0.0001))
	_urgent.volume_db = linear_to_db(maxf(_mix, 0.0001))
	if _mix <= 0.0 and _urgent.playing:
		_urgent.stop()


func urgent_playing() -> bool:
	return _urgent != null and _urgent.playing


## 긴급 배경음 쪽으로 넘어간 정도 (0 ~ 1)
func urgent_mix() -> float:
	return _mix


## 긴급 요청이 진행 중인가 (DungeonManager 의 현재 요청)
func quest_active() -> bool:
	var dm := get_node_or_null("/root/DungeonManager")
	return dm != null and dm.quests != null and dm.quests.is_active()


func is_playing() -> bool:
	return _player != null and _player.playing


func siren_playing() -> bool:
	return _siren != null and _siren.playing

