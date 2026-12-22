# BAL-01-05 종결 게이트: 충분한 SP 를 준 격리 시험에서 영구 스킬 24종이 모두 해금되고 최대 레벨까지 구매 가능한지 확인 (2026-12-16)
extends TestBase


func _meta():
	return Engine.get_main_loop().root.get_node("MetaService")


func test_all_27_skills_unlock_and_max_with_topological_order() -> void:
	var m = _meta()
	m.reset_all()
	m.points = 10000000
	var pending: Array = []
	for s in m.SKILLS:
		pending.append(str(s["id"]))
	expect(pending.size() == 24, "24 skills defined (got %d)" % pending.size())
	var guard := 0
	# 선행 스킬이 1레벨 이상이면 해금. 선행이 해금된 스킬부터 최대 레벨까지 구매
	while not pending.is_empty() and guard < 200:
		guard += 1
		var progressed := false
		for id in pending.duplicate():
			if not m.requirement_met(id):
				continue
			var max_lv: int = (m.skill(id)["costs"] as Array).size()
			while m.level(id) < max_lv:
				expect(m.upgrade(id), "%s buys level %d" % [id, m.level(id) + 1])
				if m.level(id) < 1:
					break
			pending.erase(id)
			progressed = true
		expect(progressed, "purchase order is not stuck (remaining %s)" % str(pending))
		if not progressed:
			break
	expect(pending.is_empty(), "all skills unlocked")
	var unlocked := 0
	var maxed := 0
	for s in m.SKILLS:
		var id := str(s["id"])
		if m.level(id) >= 1:
			unlocked += 1
		if m.level(id) >= (s["costs"] as Array).size():
			maxed += 1
	expect(unlocked == 24, "full unlock 24 (got %d)" % unlocked)
	expect(maxed == 24, "max level 24 (got %d)" % maxed)
	m.reset_all()
