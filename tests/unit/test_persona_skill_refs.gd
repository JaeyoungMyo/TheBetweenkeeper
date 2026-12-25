# 페르소나 선호 스킬 참조 무결성 (SKILL-TREE-01-PERSONA-01): 모든 선호 id 는 실제 스킬이고, 각 선호 스킬은 V4 선행 사슬로 루트에 닿는다
extends TestBase

const IDS := ["beginner", "regular", "master"]


func _personas() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://tools/balance/personas.json"))


func test_every_persona_preference_is_a_real_skill_with_a_chain_to_root() -> void:
	var meta = Engine.get_main_loop().root.get_node("MetaService")
	var known := {}
	for s in meta.SKILLS:
		known[str(s["id"])] = s
	var p := _personas()
	var bad: Array = []
	for pid in IDS:
		for id in p[pid]["skills"]:
			var cur := str(id)
			var steps := 0
			if not known.has(cur):
				bad.append("%s: unknown %s" % [pid, cur])
				continue
			while known[cur].get("requires") != null and steps < 10:
				cur = str(known[cur]["requires"])
				steps += 1
			if cur != "sp_gain":
				bad.append("%s: %s does not reach sp_gain" % [pid, id])
	expect(bad.is_empty(), "persona preferences reference valid V4 skills: %s" % str(bad))
