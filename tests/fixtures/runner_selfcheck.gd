# 러너의 오류 검출 확인용. 일부러 실패하는 파일이라 TEST_FILES 에 넣지 않는다 (tools/tests/runner_error_test.sh 가 RUNNER_SELFCHECK=1 로만 돌린다)
extends TestBase


func test_a_passes() -> void:
	expect(true, "ok")


func test_b_script_error_stops_before_expect() -> void:
	var node: Object = RefCounted.new()
	node.set_meta("x", 1)
	print(node.no_such_property)
	expect(false, "not reached")


func test_c_script_error_inside_a_called_function() -> void:
	_broken()
	expect(true, "the caller goes on")


func test_d_plain_failure() -> void:
	expect(false, "expected failure")


func test_e_passes_after_errors() -> void:
	expect(true, "earlier errors do not leak here")


func _broken() -> void:
	var d := {}
	print(d["missing"].size())
