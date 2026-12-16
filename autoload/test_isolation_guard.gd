# 테스트 안전장치 (첫 번째 autoload, DEF-05-01-B-R01). 다른 autoload 가 user:// 를 읽기 전에 _init 에서 확인한다.
# 테스트 스크립트 (res://tests/ · res://tools/ 의 .gd) 로 실행된 경우에만 동작한다. 정상 게임 실행에서는 아무것도 하지 않는다.
# 조건: BK_TEST_ROOT (격리 루트) · BK_TEST_TOKEN (소유 토큰) 이 있고, 사용자 폴더가 그 루트 안에 있고,
#       루트의 owner.token 이 토큰과 같아야 한다. 하나라도 어긋나면 아무 파일도 읽거나 쓰지 않고 프로세스를 끝낸다 (fail closed).
# 한계: GDScript 는 심볼릭 링크 · junction 을 판별하지 못한다. 그 검사는 래퍼 (tools/isolation_lib.sh, tools/isolated_run.cmd) 가 한다.
extends Node

const ROOT_ENV := "BK_TEST_ROOT"
const TOKEN_ENV := "BK_TEST_TOKEN"
const TOKEN_FILE := "owner.token"
## 사용자 폴더 표식: 루트 검사를 통과한 뒤에만 만들거나 읽는다
const MARK := "user://.bk_test_owner"


func _init() -> void:
	if not _is_test_run():
		return
	if not _verify():
		printerr("ISOLATION_FAIL: 테스트 격리 확인 실패. 실행을 중단한다 (사용자 데이터 접근 없음).")
		OS.kill(OS.get_process_id())


## 테스트 진입 판정: .gd 인자가 tests/ 또는 tools/ 폴더를 거치면 테스트로 본다.
## res://tests/x.gd · ./tests/x.gd · tests/x.gd · /abs/repo/tests/x.gd · C:\repo\tests\x.gd 모두 해당.
func _is_test_run() -> bool:
	for a in OS.get_cmdline_args():
		var s := String(a).replace("\\", "/")
		if not s.ends_with(".gd"):
			continue
		if s.begins_with("tests/") or s.begins_with("tools/") or s.contains("/tests/") or s.contains("/tools/"):
			return true
	return false


func _norm(p: String) -> String:
	var s := p.replace("\\", "/").simplify_path().rstrip("/")
	if OS.get_name() == "Windows":
		s = s.to_lower()  # Windows 경로는 대소문자를 구분하지 않는다 (비교용)
	return s


func _verify() -> bool:
	var root := _norm(OS.get_environment(ROOT_ENV))
	var token := OS.get_environment(TOKEN_ENV).strip_edges()
	if root.is_empty() or not root.is_absolute_path() or token.length() < 32:
		return false
	# 사용자 폴더가 이 실행의 루트 안에 있어야 한다 (경계: 루트 + "/")
	var user_dir := _norm(ProjectSettings.globalize_path("user://"))
	if user_dir.is_empty() or not user_dir.begins_with(root + "/"):
		return false
	# 루트 소유 표식: 래퍼가 쓴 토큰과 같아야 한다 (다른 실행 · 임의 경로 거부)
	if FileAccess.get_file_as_string(root + "/" + TOKEN_FILE).strip_edges() != token:
		return false
	# 사용자 폴더 표식: 없으면 이 실행이 만든다 (루트 검사 뒤), 있으면 같아야 한다
	if FileAccess.file_exists(MARK):
		return FileAccess.get_file_as_string(MARK).strip_edges() == token
	var f := FileAccess.open(MARK, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(token)
	f.close()
	return true
