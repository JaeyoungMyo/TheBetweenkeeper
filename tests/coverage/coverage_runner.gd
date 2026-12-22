# 커버리지 측정 진입점: 일반 자동 테스트. 공식 러너를 그대로 상속한다.
# 실행 내용 · 집계 · 종료 코드는 공식 러너의 것이며, 여기서는 종료 직전에 LCOV 만 내보낸다.
# 직접 실행하지 않는다: tools/coverage.py 를 쓴다.
extends "res://tests/run_tests.gd"


func _finalize() -> void:
	preload("res://tests/coverage/export.gd").export_lcov()
