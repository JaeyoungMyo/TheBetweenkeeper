# 러너의 늦은 오류 검출 확인용 1: 모든 테스트가 통과한 뒤, 마지막 정리 (남은 노드 해제) 에서 스크립트 오류가 난다.
# TEST_FILES 에 넣지 않는다 (tools/tests/runner_error_test.sh 가 RUNNER_SELFCHECK=late 로만 돌린다)
extends TestBase


class BreaksOnExit extends Node:
	func _exit_tree() -> void:
		var d := {}
		print(d["missing"].size())


func test_a_passes() -> void:
	expect(true, "ok")


func test_b_passes() -> void:
	expect(true, "ok")


func test_c_passes_then_cleanup_breaks() -> void:
	(Engine.get_main_loop() as SceneTree).root.add_child(BreaksOnExit.new())
	expect(true, "ok")
