# 러너의 늦은 오류 검출 확인용 2: 마지막 테스트가 예약한 호출이 테스트가 끝난 뒤에 스크립트 오류를 낸다.
# TEST_FILES 에 넣지 않는다 (tools/tests/runner_error_test.sh 가 RUNNER_SELFCHECK=deferred 로만 돌린다)
extends TestBase


func test_a_passes() -> void:
	expect(true, "ok")


func test_b_passes_then_deferred_call_breaks() -> void:
	var later := func() -> void:
		var d := {}
		print(d["missing"].size())
	later.call_deferred()
	(Engine.get_main_loop() as SceneTree).set_meta("runner_selfcheck_later", later)  # 호출될 때까지 살려 둔다
	expect(true, "ok")
