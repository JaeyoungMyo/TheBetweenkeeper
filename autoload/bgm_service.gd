# 배경음 (오토로드). 곡은 하나 (MIDI) 이고 상황 (메인 · 던전 · 수면 · 긴급 · 엔딩) 이 바뀌면 악기 구성만 바뀐다.
# tools/render_bgm.py 가 같은 MIDI 를 장면별 악기 배치로 렌더링한 OGG 5개 (길이 같음) 를 동시에 반복 재생하고,
# 지금 장면의 것만 들리게 음량을 FADE_SEC 동안 교차한다 (박자 · 위치가 그대로 이어진다). 음량은 설정의 BGM 버스 음량
# 긴급 요청이 진행 중이면 사이렌 (2.9초 주기 × 4 = 11.6초, 이음새 없이 자른 것) 을 배경음 위에 겹쳐 반복한다
extends Node

## 장면별 악기 구성 (audio/bgm/source/README.md 의 배치 표)
const SCENE_PATHS := {
	"main": "res://audio/bgm/theme_main.ogg",
	"dungeon": "res://audio/bgm/theme_dungeon.ogg",
	"sleep": "res://audio/bgm/theme_sleep.ogg",
	"urgent": "res://audio/bgm/theme_urgent.ogg",
	"ending": "res://audio/bgm/theme_ending.ogg",
}
const SIREN_PATH := "res://audio/bgm/emergency_siren.ogg"
## 악기 구성을 바꿀 때 교차 시간 (초)
const FADE_SEC := 1.0
const SILENT := 0.0001
## 긴급 요청 실패 (용사 쓰러짐, 아이템이 쏟아지는 소리). 한 번만 재생
const FAIL_PATH := "res://audio/sfx/quest_fail_spill.ogg"

## 장면 → 플레이어. 모두 같이 재생하고 음량만 바꾼다
var _players := {}
## 장면 → 지금 음량 (0 ~ 1)
var _levels := {}
var _scene := "main"
var _siren: AudioStreamPlayer
var _fail: AudioStreamPlayer


func _ready() -> void:
	SettingsService.ensure_buses()
	for key in SCENE_PATHS:
		var p := _make_player(SCENE_PATHS[key], "BGM")
		p.process_mode = Node.PROCESS_MODE_ALWAYS  # 메뉴 · 증강 창에서도 곡은 이어진다
		_players[key] = p
		_levels[key] = 1.0 if key == _scene else 0.0
		p.volume_db = linear_to_db(maxf(_levels[key], SILENT))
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
	for key in _players:
		_players[key].play()  # 같은 순간에 시작해 길이가 같으므로 박자가 맞는다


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
	set_scene(_detect_scene(want))
	_update_mix(delta)


## 지금 상황에 맞는 악기 구성. 엔딩 화면 > 게임 밖 (메인 메뉴 등) > 긴급 요청 > 수면 > 던전 (마을 포함)
static func pick_scene(ending: bool, in_game: bool, urgent: bool, sleeping: bool) -> String:
	if ending:
		return "ending"
	if not in_game:
		return "main"
	if urgent:
		return "urgent"
	if sleeping:
		return "sleep"
	return "dungeon"


func _detect_scene(urgent: bool) -> String:
	var cs := get_tree().current_scene
	var ending := cs != null and cs.scene_file_path.contains("ending")
	var in_game := cs is StorageRoom
	var dm := get_node_or_null("/root/DungeonManager")
	var sleeping: bool = dm != null and dm.flow != null and dm.flow.state == DungeonFlow.State.SLEEP
	return pick_scene(ending, in_game, urgent, sleeping)


func set_scene(key: String) -> void:
	if _players.has(key):
		_scene = key


## 프롤로그처럼 전용 화면에서 메뉴 곡을 잠시 멈춘다 (정지 · 재개만, 곡 선택은 그대로)
func set_suspended(on: bool) -> void:
	for key in _players:
		_players[key].stream_paused = on
	if _siren != null:
		_siren.stream_paused = on


func current_scene() -> String:
	return _scene


## 지금 장면 쪽으로 음량을 옮긴다 (FADE_SEC 에 0 → 1)
func _update_mix(delta: float) -> void:
	for key in _players:
		_levels[key] = move_toward(_levels[key], 1.0 if key == _scene else 0.0, delta / FADE_SEC)
		_players[key].volume_db = linear_to_db(maxf(_levels[key], SILENT))


func level(key: String) -> float:
	return _levels.get(key, 0.0)


## 장면별 곡의 재생 위치 (초). 모두 같아야 한다
func positions() -> Array:
	return _players.values().map(func(p: AudioStreamPlayer) -> float: return p.get_playback_position())


## 긴급 요청이 진행 중인가 (DungeonManager 의 현재 요청)
func quest_active() -> bool:
	var dm := get_node_or_null("/root/DungeonManager")
	return dm != null and dm.quests != null and dm.quests.is_active()


func is_playing() -> bool:
	return _players.has(_scene) and _players[_scene].playing


func siren_playing() -> bool:
	return _siren != null and _siren.playing

