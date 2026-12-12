# 스킬 트리: 루트 하나 (획득 SP 증가) 에서 모든 스킬이 이어진다. 획득 SP 증가는 판 SP 를 올린다 (2026-12-03)
extends TestBase


func _meta():
	return Engine.get_main_loop().root.get_node("MetaService")


func test_every_skill_connects_to_the_single_root() -> void:
	var m = _meta()
	var ids := {}
	var roots: Array = []
	for s in m.SKILLS:
		ids[str(s["id"])] = s
		if s.get("requires") == null:
			roots.append(str(s["id"]))
	expect(roots == ["sp_gain"], "only sp_gain has no prerequisite (got %s)" % str(roots))
	for s in m.SKILLS:
		var cur := str(s["id"])
		var steps := 0
		while cur != "sp_gain" and steps < 20:
			var parent = ids[cur].get("requires")
			expect(parent != null and ids.has(str(parent)), "%s has an existing prerequisite" % cur)
			if parent == null:
				break
			cur = str(parent)
			steps += 1
		expect(cur == "sp_gain", "%s reaches sp_gain" % str(s["id"]))


func test_sp_gain_bonus_uses_residual_per_run() -> void:
	var m = _meta()
	m.sp_residual = 0
	m.levels["sp_gain"] = 0
	expect(m.sp_gain_bonus(30) == 0, "no bonus without the skill")
	m.levels["sp_gain"] = 1
	expect(m.sp_gain_bonus(3) == 0, "10%% of 3 = 0.3 goes to residual (preview 0)")
	expect(m.sp_gain_bonus(30) == 3, "10%% of 30 is 3")
	m.levels["sp_gain"] = 3
	expect(m.sp_gain_bonus(30) == 9, "level 3 (30%%) gives 9")
	m.levels["sp_gain"] = 0
	m.reset_all()

