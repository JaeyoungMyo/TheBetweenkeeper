# 테스트 실행 중 난 스크립트 오류 (SCRIPT ERROR) 를 모은다. 오류가 나면 테스트 함수가 중간에 끊겨
# expect() 실패 없이 통과로 보이므로, 러너가 이 목록을 보고 FAIL 로 적는다 (ITEM-ASSET-01-STEP06 6.1).
extends Logger

var _errors: Array[String] = []
var _mutex := Mutex.new()


func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
	if error_type != ERROR_TYPE_SCRIPT:
		return
	_mutex.lock()
	_errors.append("%s (%s:%d %s)" % [rationale if rationale != "" else code, file.get_file(), line, function])
	_mutex.unlock()


## 지금까지 모은 오류를 돌려주고 비운다
func take() -> Array[String]:
	_mutex.lock()
	var out := _errors.duplicate()
	_errors.clear()
	_mutex.unlock()
	return out
