# 프롤로그 호스트 (P-04): 재생기를 띄우고 종료 신호 1회를 받아 튜토리얼로 한 번만 넘긴다.
# 완료 · 스킵은 시청 표시를 남기고, 오류는 표시를 남기지 않고 기록만 한다. 오류여도 튜토리얼로 간다.
extends Node

const PLAYER_SCENE := "res://scenes/prologue/prologue.tscn"
const TIMELINE_SCRIPT := "res://scripts/prologue/prologue_player.gd"
const ERROR_LOG := "user://prologue_log.txt"

var _handled := false


## 종료 사유별 처리 (순수 함수)
static func next_action(reason: String) -> Dictionary:
	if reason == "completed" or reason == "skipped":
		return {"mark_seen": true, "log": ""}
	return {"mark_seen": false, "log": "프롤로그 오류: %s" % reason}


func _ready() -> void:
	BgmService.set_suspended(true)
	var player = load(PLAYER_SCENE).instantiate()
	player.autoplay = false
	add_child(player)
	player.finished.connect(_on_finished)
	player.start(load(TIMELINE_SCRIPT).load_timeline())


func _on_finished(reason: String) -> void:
	if _handled:
		return
	_handled = true
	var act := next_action(reason)
	if act["mark_seen"] and not SaveService.mark_prologue_seen():
		_log("프롤로그 시청 표시 저장 실패 (다음 새 게임에서 다시 재생될 수 있음)")
	if act["log"] != "":
		_log(act["log"])
	BgmService.set_suspended(false)
	get_tree().change_scene_to_file("res://scenes/storage/tutorial_storage.tscn")


static func _log(line: String) -> void:
	push_warning(line)
	var path := ERROR_LOG
	var f := FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if f != null:
		f.seek_end()
		f.store_line(line)
		f.close()
