# 배경음 (오토로드). 업로드한 MIDI 를 렌더링한 OGG 를 무한 반복한다 (설정의 켜기 · 음량 반영)
# 긴급 요청이 진행 중이면 사이렌 (2.9초 주기 × 4 = 11.6초, 이음새 없이 자른 것) 을 배경음 위에 겹쳐 반복한다
extends Node

const STREAM_PATH := "res://audio/bgm/main_theme.ogg"
const SIREN_PATH := "res://audio/bgm/emergency_siren.ogg"

var _player: AudioStreamPlayer
var _siren: AudioStreamPlayer


func _ready() -> void:
	_player = _make_player(STREAM_PATH)
	_player.process_mode = Node.PROCESS_MODE_ALWAYS
	# 사이렌은 게임이 멈추면 (메뉴 · 증강 선택) 같이 멈춘다
	_siren = _make_player(SIREN_PATH)
	_siren.process_mode = Node.PROCESS_MODE_PAUSABLE
	SettingsService.changed.connect(_apply)
	_apply()
	_player.play()


func _make_player(path: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = "Master"
	var stream := load(path) as AudioStreamOggVorbis
	if stream != null:
		stream.loop = true
	p.stream = stream
	add_child(p)
	return p


func _process(_delta: float) -> void:
	var want := quest_active()
	if want and not _siren.playing:
		_siren.play()
	elif not want and _siren.playing:
		_siren.stop()


## 긴급 요청이 진행 중인가 (DungeonManager 의 현재 요청)
func quest_active() -> bool:
	var dm := get_node_or_null("/root/DungeonManager")
	return dm != null and dm.quests != null and dm.quests.is_active()


func is_playing() -> bool:
	return _player != null and _player.playing


func siren_playing() -> bool:
	return _siren != null and _siren.playing


func _apply() -> void:
	if _player == null:
		return
	var db := SettingsService.volume_to_db(SettingsService.bgm_volume)
	_player.volume_db = db
	_player.stream_paused = not SettingsService.bgm_on
	_siren.volume_db = db
	_siren.stream_paused = not SettingsService.bgm_on
