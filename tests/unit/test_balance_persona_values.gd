# BAL-01-03-R01 승인값 단위 검증: 밸런스 시뮬레이터 행동 값 (personas.json) 과 환생 감소 계산.
# 순수 계산만 한다 (저장 · 메타 변경 없음). 시뮬레이터 인스턴스는 판을 돌리지 않고 계산 함수만 부른다.
extends TestBase


func _personas() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://tools/balance/personas.json"))


func _sim(persona_id: String, k: int) -> Node:
	var sim: Node = load("res://tools/balance/balance_sim.gd").new()
	sim.P = _personas()[persona_id]
	sim.k = k
	return sim


func test_regular_approved_values_in_json() -> void:
	var r: Dictionary = _personas()["regular"]
	expect(is_equal_approx(float(r["multi_per"]), 0.6), "multi_per 0.6")
	expect(is_equal_approx(float(r["find"]), 0.8), "find 80%")
	expect(is_equal_approx(float(r["confuse"]), 0.05), "confuse 5%")
	expect(is_equal_approx(float(r["mistake"]), 0.03), "mistake 3%")
	expect(is_equal_approx(float(r["mistake_cost"]), 2.0), "mistake_cost 2 s")
	var p: Dictionary = r["prof"]
	expect(is_equal_approx(float(p["time_rate"]), 0.015) and is_equal_approx(float(p["time_min"]), 0.8), "time 0.015 / 0.8")
	expect(is_equal_approx(float(p["find_rate"]), 0.015) and is_equal_approx(float(p["find_max"]), 0.95), "find 0.015 / 0.95")
	expect(is_equal_approx(float(p["mistake_rate"]), 0.015), "mistake decay 1.5%p")
	expect(int(p["slot_per"]) == 6 and int(p["slot_max"]) == 2, "slot 6 per / max 2")


func test_beginner_values_unchanged() -> void:
	var b: Dictionary = _personas()["beginner"]
	expect(is_equal_approx(float(b["mistake"]), 0.05) and is_equal_approx(float(b["confuse"]), 0.10), "beginner mistake 5% / confuse 10%")
	expect(is_equal_approx(float(b["prof"]["mistake_rate"]), 0.05), "beginner mistake decay 5%p")
	expect(is_equal_approx(float(b["prof"]["find_max"]), 0.9) and int(b["prof"]["slot_max"]) == 4, "beginner find max 90%, slot max 4 kept")


func test_confuse_has_no_rebirth_decay() -> void:
	for pid in ["beginner", "regular"]:
		var sim := _sim(pid, 0)
		var base: float = float(sim.P["confuse"])
		sim.k = 5
		expect(is_equal_approx(sim._p_confuse(), base), "%s confuse constant over rebirths" % pid)
		sim.free()


func test_mistake_decay_floors_at_zero() -> void:
	var b := _sim("beginner", 1)
	expect(is_equal_approx(b._p_mistake(), 0.0), "beginner mistake 0 after 1 rebirth")
	b.k = 9
	expect(is_equal_approx(b._p_mistake(), 0.0), "beginner mistake stays 0 (floor)")
	b.free()
	var r := _sim("regular", 1)
	expect(is_equal_approx(r._p_mistake(), 0.015), "regular mistake 3% - 1.5% = 1.5% after 1 rebirth")
	r.k = 4
	expect(is_equal_approx(r._p_mistake(), 0.0), "regular mistake floors at 0")
	r.free()


func test_regular_time_and_find_bounds() -> void:
	var r := _sim("regular", 0)
	expect(is_equal_approx(r._mul(), 1.0), "time multiplier 1.0 at 0 rebirths")
	r.k = 10
	expect(is_equal_approx(r._mul(), 0.85), "time multiplier 0.85 at 10 rebirths")
	r.k = 50
	expect(is_equal_approx(r._mul(), 0.8), "time multiplier floors at 0.8")
	expect(is_equal_approx(r._p_find(), 0.95), "find capped at 95%")
	r.k = 0
	expect(is_equal_approx(r._p_find(), 0.8), "find starts at 80%")
	r.free()
