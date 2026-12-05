# 배경음 (오토로드). 업로드한 MIDI 를 렌더링한 OGG 를 무한 반복한다 (설정의 켜기 · 음량 반영)
extends Node

const STREAM_PATH := "res://audio/bgm/main_theme.ogg"

var _player: AudioStreamPlayer


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.bus = "Master"
	var stream := load(STREAM_PATH) as AudioStreamOggVorbis
	if stream != null:
		stream.loop = true
	_player.stream = stream
	add_child(_player)
	SettingsService.changed.connect(_apply)
	_apply()
	_player.play()


func is_playing() -> bool:
	return _player != null and _player.playing


func _apply() -> void:
	if _player == null:
		return
	_player.volume_db = SettingsService.volume_to_db(SettingsService.bgm_volume)
	_player.stream_paused = not SettingsService.bgm_on
