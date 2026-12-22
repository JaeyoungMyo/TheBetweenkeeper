# 커버리지 측정 진입점 (TEST-RENEW-STEP01-R01). 공식 실행기를 그대로 상속한다.
# 테스트 목록 · 준비 절차 · 집계 · 종료 코드는 모두 tests/run_tests.gd 의 것이며, 여기서는 종료 직전에 LCOV 만 내보낸다.
# 직접 실행하지 않는다: tools/coverage.py (gdcov 실행기 · 격리 · 측정 설정을 준비한다) 를 쓴다.
extends "res://tests/run_tests.gd"

const LCOV_PATH := "res://coverage-run.lcov"


func _finalize() -> void:
	if not Engine.has_singleton("GdUnit4Coverage"):
		print("COVERAGE_ERROR 커버리지 확장이 로드되지 않음")
		return
	var coverage := Engine.get_singleton("GdUnit4Coverage")
	if not coverage.call("is_armed"):
		print("COVERAGE_ERROR 줄 추적이 켜지지 않음 (gdcov 실행기 · -d · --gdunit4-coverage 필요)")
		return
	var error: int = coverage.call("export_lcov", LCOV_PATH)
	print("COVERAGE_EXPORT error=%d" % error)
