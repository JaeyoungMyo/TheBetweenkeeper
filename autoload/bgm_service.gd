# 배경음 (오토로드). 곡은 하나 (MIDI) 이고 상황 (메인 · 던전 · 수면 · 긴급 · 엔딩) 이 바뀌면 악기 구성만 바뀐다.
# tools/render_bgm.py 가 같은 MIDI 를 장면별 악기 배치로 렌더링한 OGG 5개 (길이 같음) 를 동시에 반복 재생하고,
# 지금 장면의 것만 들리게 음량을 FADE_SEC 동안 교차한다 (박자 · 위치가 그대로 이어진다). 음량은 설정의 BGM 버스 음량
# 긴급 요청 알람 (URGENT-SOUND-01): 요청 발생 시 1회, 남은 시간이 최초 제한시간의 20% 이하에 처음 도달하면 1회 더 재생한다.
# 퀘스트당 최대 2회, 반복 없음. 두 번째 재생은 첫 재생이 끝난 뒤에 한다 (중첩 금지). 완료 · 실패 시 즉시 멈춘다
extends Node

## 장면별 악기 구성 (audio/bgm/source/README.md 의 배치 표)
const SCENE_PATHS := {
	"main": "res://audio/bgm/theme_main.ogg",
	"dungeon": "res://audio/bgm/theme_dungeon.ogg",
	"sleep": "res://audio/bgm/theme_sleep.ogg",
	"urgent": "res://audio/bgm/theme_urgent.ogg",
	"ending": "res://audio/bgm/theme_ending.ogg",
}
## 긴급 요청 알람 (URGENT-SOUND-01 신규). 기존 사이렌 (audio/bgm/emergency_siren.ogg) 은 비교용으로 남겨 두고 재생하지 않는다
const EXIT_RELEASE_MS := 100
const ALARM_PATH := "res://audio/alarm/urgent_alarm.ogg"
## 임박 알림을 울리는 남은 시간 비율 (최초 제한시간 대비)
const ALARM_WARN_RATIO := 0.2
const ALARM_MAX_PER_QUEST := 2
## 악기 구성을 바꿀 때 교차 시간 (초)
const FADE_SEC := 1.0
const SILENT := 0.0001
## 긴급 요청 실패 (용사 쓰러짐, 아이템이 쏟아지는 소리). 한 번만 재생
const FAIL_PATH := "res://audio/sfx/quest_fail_spill.ogg"
## 승인 효과음 (TUT-06-S01). 이벤트 이름 → 파일 · 음량 (dB) · 최소 간격 (초) · 동시 음성 수. 잠정값, 실기 후 조정
const SFX_EVENTS := {
	"arrival": {"path": "res://audio/sfx/item_arrival.ogg", "db": 0.0, "gap": 0.15, "voices": 1},
	"pickup": {"path": "res://audio/sfx/item_pickup.ogg", "db": 3.0, "gap": 0.07, "voices": 2},
	"shelve": {"path": "res://audio/sfx/item_shelve.ogg", "db": 2.0, "gap": 0.09, "voices": 2},
	"success": {"path": "res://audio/sfx/action_success.ogg", "db": -2.0, "gap": 0.3, "voices": 1},
	"stamp": {"path": "res://audio/sfx/contract_stamp.ogg", "db": -3.0, "gap": 0.0, "voices": 1},
	"appoint": {"path": "res://audio/sfx/keeper_appointment.ogg", "db": -1.0, "gap": 0.0, "voices": 1},
}
## SOUND-FIX-01-02 (청취용 후보). 실패 플레이어는 나쁜 주문서 경고와 공유한다. 목표 dB 절대값 (중복 가산 없음)
const FAIL_DB := -3.0
const ALARM_DB := -6.0

## 장면 → 플레이어. 모두 같이 재생하고 음량만 바꾼다
var _players := {}
## 장면 → 지금 음량 (0 ~ 1)
var _levels := {}
var _scene := "main"
var _alarm: AudioStreamPlayer
## 알람 상태 (퀘스트 객체 단위로 초기화된다). 재생 횟수 · 임박 알림 대기 · 지금 추적 중인 퀘스트
var _alarm_quest: Quest = null
var _alarm_count := 0
var _alarm_warned := false
var _fail: AudioStreamPlayer
## 승인 효과음: 이벤트 → 음성 풀 · 마지막 재생 시각 (ms)
var _sfx_pool := {}
var _sfx_last := {}
## 재생 소유 토큰 발급 카운터 (stop_sfx_token 용)
var _sfx_serial := 0


func _ready() -> void:
	SettingsService.ensure_buses()
	for key in SCENE_PATHS:
		var p := _make_player(SCENE_PATHS[key], "BGM")
		p.process_mode = Node.PROCESS_MODE_ALWAYS  # 메뉴 · 증강 창에서도 곡은 이어진다
		_players[key] = p
		_levels[key] = 1.0 if key == _scene else 0.0
		p.volume_db = linear_to_db(maxf(_levels[key], SILENT))
	# 알람은 게임이 멈추면 (메뉴 · 증강 선택) 같이 멈춘다. 반복하지 않는다 (loop 끔)
	_alarm = AudioStreamPlayer.new()
	_alarm.bus = "SFX"
	_alarm.volume_db = ALARM_DB
	_alarm.stream = load(ALARM_PATH) as AudioStream
	_alarm.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_alarm)
	_fail = AudioStreamPlayer.new()
	_fail.bus = "SFX"
	_fail.volume_db = FAIL_DB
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


## 긴급 요청이 끝나면 알람을 즉시 멈추고, 실패면 쏟아지는 소리를 낸다
func on_quest_result(r: Dictionary) -> void:
	stop_alarm()
	if str(r.get("result", "")) == "failed":
		_fail.play()
	elif str(r.get("result", "")) == "success":
		play_sfx("success")


## 승인 효과음 한 번 재생. 간격 안의 중복 호출 · 동시 음성 초과는 버린다. 성공 여부를 돌려준다
func play_sfx(event: String) -> bool:
	return play_sfx_token(event) != 0


## 승인 효과음 재생 후 소유 토큰 (0 = 재생 안 함). 같은 음성 인스턴스가 재사용되어도 토큰은 매번 새로 나오므로
## stop_sfx_token 은 자기가 시작한 재생만 정지한다
func play_sfx_token(event: String) -> int:
	if not SFX_EVENTS.has(event):
		return 0
	var spec: Dictionary = SFX_EVENTS[event]
	var now := Time.get_ticks_msec()
	if now - int(_sfx_last.get(event, -1000000)) < int(float(spec["gap"]) * 1000.0):
		return 0
	var pool: Array = _sfx_pool.get(event, [])
	var target: AudioStreamPlayer = null
	for p: AudioStreamPlayer in pool:
		if not p.playing:
			target = p
			break
	if target == null:
		if pool.size() >= int(spec["voices"]):
			return 0
		target = AudioStreamPlayer.new()
		target.bus = "SFX"
		target.volume_db = float(spec["db"])
		target.stream = load(str(spec["path"])) as AudioStream
		add_child(target)
		pool.append(target)
		_sfx_pool[event] = pool
	_sfx_last[event] = now
	_sfx_serial += 1
	target.set_meta("sfx_token", _sfx_serial)
	target.play()
	return _sfx_serial


## 토큰으로 시작한 재생만 정지한다 (전역 풀 전체 정지 아님). 이미 끝났거나 다른 재생으로 재사용된 인스턴스는 건드리지 않는다
func stop_sfx_token(token: int) -> void:
	if token == 0:
		return
	for event in _sfx_pool:
		for p: AudioStreamPlayer in _sfx_pool[event]:
			if p.has_meta("sfx_token") and int(p.get_meta("sfx_token")) == token and p.playing:
				p.stop()
				return


## 종료 때 승인 효과음 음성을 모두 멈추고 해제한다. 재생 중인 비루프 효과음 스트림이 남아 있으면
## 엔진 종료 때 ObjectDB 누수 · "resources still in use" 경고가 난다 (검증: 재생 후 해제 전 종료 시 재현)
## BGM 루프 곡도 같은 이유로 남는다 (검증: 재생 중 종료 + 오디오 서버 사이클 없음 → 누수, lock/unlock 한 번 → 해제).
## 그래서 모든 플레이어를 멈추고 해제한 뒤 오디오 서버 사이클을 한 번 돌려 재생 객체 참조를 놓게 한다.
func _exit_tree() -> void:
	var all: Array = []
	for event in _sfx_pool:
		all.append_array(_sfx_pool[event])
	all.append_array(_players.values())
	if _alarm != null:
		all.append(_alarm)
	if _fail != null:
		all.append(_fail)
	for p: AudioStreamPlayer in all:
		if is_instance_valid(p):
			p.stop()
			p.stream = null
			p.free()
	_sfx_pool.clear()
	_players.clear()
	AudioServer.lock()
	AudioServer.unlock()
	# 오디오 서버가 재생 객체 참조를 놓을 시간 (실측: 0ms 누수 7/10, 25ms 4/10, 50ms 2/10, 100ms 0/10).
	# 종료 때 한 번만 대기하며 상한은 100ms (R02 승인). 플레이 중에는 호출되지 않는다
	OS.delay_msec(EXIT_RELEASE_MS)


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
	_update_alarm()
	set_scene(_detect_scene(want))
	_update_mix(delta)


## 알람 규칙 (URGENT-SOUND-01). 요청 발생 시 1회, 20% 임박 시 1회, 퀘스트당 최대 2회, 중첩 금지, 종료 시 중단
func _update_alarm() -> void:
	var q := _current_alarm_quest()
	if q == null:
		stop_alarm()
		_alarm_quest = null
		return
	if q != _alarm_quest:
		# 새 긴급 요청: 상태를 초기화하고 최초 알림을 울린다 (이전 요청의 알람은 위에서 이미 멈췄다)
		stop_alarm()
		_alarm_quest = q
		_alarm_count = 0
		_alarm_warned = false
		_play_alarm()
	# 임박 알림: 남은 시간이 20% 이하에 처음 도달한 순간 1회만 판단한다 (remaining 은 줄어들기만 한다)
	# 첫 알림이 아직 울리는 중이면 뒤에 온 임박 알림은 취소한다 (중첩 금지, 기다렸다 울리지 않는다)
	if not _alarm_warned and q.time_limit > 0.0 and q.remaining <= q.time_limit * ALARM_WARN_RATIO:
		_alarm_warned = true
		if not _alarm.playing and _alarm_count < ALARM_MAX_PER_QUEST:
			_play_alarm()


func _play_alarm() -> void:
	_alarm_count += 1
	_alarm.play()


## 재생 중인 알람을 즉시 멈추고 임박 대기도 지운다 (완료 · 실패 · 요청 종료)
func stop_alarm() -> void:
	if _alarm != null:
		_alarm.stop()


## 알람 대상 진행 중 요청 (없으면 null)
func _current_alarm_quest() -> Quest:
	if not quest_active():
		return null
	return get_node("/root/DungeonManager").quests.quest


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
	if _alarm != null:
		_alarm.stream_paused = on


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
## 경보 (사이렌 · 긴급 BGM) 대상 요청인가. 튜토리얼 일반 빵 요청은 alarm = false 라 제외된다
func quest_active() -> bool:
	var dm := get_node_or_null("/root/DungeonManager")
	return dm != null and dm.quests != null and dm.quests.alarm_active()


func is_playing() -> bool:
	return _players.has(_scene) and _players[_scene].playing


func alarm_playing() -> bool:
	return _alarm != null and _alarm.playing


## 지금 퀘스트에서 알람을 울린 횟수 (테스트 · 검증용)
func alarm_count() -> int:
	return _alarm_count

