# 커버리지 진입점 공용 내보내기 (TEST-RENEW-STEP02). 직접 실행하지 않는다.
extends RefCounted

const LCOV_PATH := "res://coverage-run.lcov"


static func export_lcov() -> void:
	if not Engine.has_singleton("GdUnit4Coverage"):
		print("COVERAGE_ERROR 커버리지 확장이 로드되지 않음")
		return
	var coverage := Engine.get_singleton("GdUnit4Coverage")
	if not coverage.call("is_armed"):
		print("COVERAGE_ERROR 줄 추적이 켜지지 않음 (gdcov 실행기 · -d · --gdunit4-coverage 필요)")
		return
	var error: int = coverage.call("export_lcov", LCOV_PATH)
	print("COVERAGE_EXPORT error=%d" % error)
