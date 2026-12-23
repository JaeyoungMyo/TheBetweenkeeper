# 러너의 오류 검출 확인용: 테스트 사이 (앞 테스트의 정리) 에 난 스크립트 오류는 바로 다음 테스트의 FAIL 로 적힌다.
# TEST_FILES 에 넣지 않는다 (tools/tests/runner_error_test.sh 가 RUNNER_SELFCHECK=between 으로만 돌린다)
extends TestBase


class BreaksOnExit extends Node:
	func _exit_tree() -> void:
		var d := {}
		print(d["missing"].size())


func test_a_passes_then_cleanup_breaks() -> void:
	(Engine.get_main_loop() as SceneTree).root.add_child(BreaksOnExit.new())
	expect(true, "ok")


func test_b_reports_the_error() -> void:
	expect(true, "ok")


func test_c_passes() -> void:
	expect(true, "ok")
