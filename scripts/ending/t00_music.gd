class_name T00Music
extends RefCounted
## T00 음악 (END-01-05-05-IMPL-03). 전반 28초 (비반복) → 창고 중간 16초 (반복) → 후반 52초 (비반복). 곡 길이는 파일 그대로다.
## 재생 중에는 BgmService 의 장면 곡을 멈추고, 여기서 한 곡만 튼다. 다시 켜기는 release 또는 stop(true) 가 맡는다.
## 음원이 없어도 흐름은 막지 않는다 (load 결과가 없으면 조용히 넘어간다).

const INTRO := "res://assets/audio/bgm/t00/t00_intro.ogg"
const WAIT := "res://assets/audio/bgm/t00/t00_wait_loop.ogg"
const FINALE := "res://assets/audio/bgm/t00/t00_finale_v3.ogg"

static var _player: AudioStreamPlayer = null
static var _host: Node = null
static var _suspended_by_us := false


static func start_for_part(host: Node, part: String) -> void:
	if part == "a":
		_play(host, INTRO, false)
	elif part == "b":
		_play(host, FINALE, false)


static func play_wait(host: Node) -> void:
	_play(host, WAIT, true)


## 포탈 진입: 반복이 끝나기를 기다리지 않는다. BgmService 는 다음 곡 (후반) 이 시작될 때까지 멈춘 채 둔다
static func stop_for_portal() -> void:
	_stop_player()


## 이 씬이 소유한 음악만 정리한다. resume 이 true 이면 BgmService 를 다시 켠다
static func release(host: Node, resume: bool) -> void:
	if _host != host:
		return
	_stop_player()
	if resume:
		_set_bgm_suspended(false)


static func _play(host: Node, path: String, loop: bool) -> void:
	_stop_player()
	_host = host
	var stream := load(path) as AudioStream
	if stream == null:
		return  # 음원 누락: 진행은 막지 않는다
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = loop
	_set_bgm_suspended(true)
	_player = AudioStreamPlayer.new()
	_player.bus = "BGM"
	_player.stream = stream
	_player.process_mode = Node.PROCESS_MODE_ALWAYS
	host.add_child(_player)
	_player.play()


static func _stop_player() -> void:
	if _player != null and is_instance_valid(_player):
		_player.stop()
		_player.queue_free()
	_player = null


static func _set_bgm_suspended(on: bool) -> void:
	var loop := Engine.get_main_loop()
	if not (loop is SceneTree):
		return
	var bgm = (loop as SceneTree).root.get_node_or_null("BgmService")
	if bgm == null:
		return
	bgm.set_suspended(on)
	_suspended_by_us = on
