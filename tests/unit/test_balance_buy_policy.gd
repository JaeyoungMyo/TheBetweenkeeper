# SKILL-BALANCE-01-PERSONA-01: 밸런스 시뮬레이터의 페르소나 구매 정책 검증.
# 여러 판의 적립을 흉내 내며 구매 함수만 부른다 (전투는 돌리지 않는다). 메타는 테스트 파일을 쓴다.
extends TestBase

const IDS := ["beginner", "regular", "master"]


func _personas() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://tools/balance/personas.json"))


func _sim(pid: String) -> Node:
	var sim: Node = load("res://tools/balance/balance_sim.gd").new()
	sim.P = _personas()[pid]
	return sim


func _fresh() -> void:
	MetaService.path = "user://meta_test.cfg"
	MetaService.reset_all()


## 시드의 수입 순서대로 판을 흉내 낸다. 구매를 되짚어 규칙을 검사하고 기록을 돌려준다
func _play(pid: String, seed_value: int, runs: int) -> Dictionary:
	_fresh()
	var sim := _sim(pid)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var pref: Array = sim.P["skills"]
	var log: Array = []
	var saves: Array = []
	var bad: Array = []
	var shadow := {}
	var wallet := 0
	for r in runs:
		var income := rng.randi_range(5, 180)
		MetaService.points += income
		wallet += income
		sim._income.append(float(income))
		sim._buy_skills(pref)
		for b: Array in sim.last_buy["bought"]:
			var id: String = b[0]
			var sk: Dictionary = MetaService.skill(id)
			var costs: Array = sk["costs"]
			var lv: int = int(shadow.get(id, 0)) + 1
			if lv > costs.size() or int(b[1]) != lv or int(b[2]) != int(costs[lv - 1]):
				bad.append("%s level/cost %s" % [id, b])
			if sk.get("requires") != null and int(shadow.get(str(sk["requires"]), 0)) < 1:
				bad.append("%s before %s" % [id, sk["requires"]])
			wallet -= int(b[2])
			if wallet < 0:
				bad.append("overspend at %s" % [b])
			shadow[id] = lv
			log.append("%s:%d" % [id, lv])
		if wallet != MetaService.points:
			bad.append("points %d != %d" % [MetaService.points, wallet])
		var left: Array = sim._candidates().filter(func(i: String) -> bool: return MetaService.next_cost(i) <= MetaService.points)
		var saved: Dictionary = sim.last_buy["saved"]
		if not saved.is_empty():
			saves.append(saved)
		elif not left.is_empty():
			bad.append("affordable candidates left without a save reason: %s" % [left])
	sim.free()
	return {"log": log, "saves": saves, "bad": bad}


func test_rules_hold_for_every_policy() -> void:
	for pid in IDS:
		for seed_value in range(1, 13):
			var res := _play(pid, seed_value, 30)
			expect(res["bad"].is_empty(), "%s seed %d: %s" % [pid, seed_value, str(res["bad"].slice(0, 3))])
			if pid != "master":
				expect(res["saves"].is_empty(), "%s never saves on purpose" % pid)
	MetaService.reset_all()


func test_same_state_gives_same_purchases_and_personas_differ() -> void:
	var logs := {}
	for pid in IDS:
		var a := _play(pid, 7, 15)
		var b := _play(pid, 7, 15)
		expect(a["log"] == b["log"] and a["saves"].size() == b["saves"].size(), "%s is reproducible" % pid)
		logs[pid] = a["log"]
	expect(logs["beginner"] != logs["regular"] and logs["regular"] != logs["master"] and logs["beginner"] != logs["master"], "three policies buy differently")
	MetaService.reset_all()


func test_beginner_takes_cheapest_first() -> void:
	_fresh()
	var sim := _sim("beginner")
	MetaService.points = 6
	sim._buy_skills(sim.P["skills"])
	var costs: Array = sim.last_buy["bought"].map(func(b: Array) -> int: return int(b[2]))
	expect(costs[0] == 1, "sp_gain level 1 first (got %s)" % str(sim.last_buy["bought"]))
	for i in range(1, costs.size()):
		expect(costs[i] >= 4, "then the next cheapest (got %s)" % str(costs))
	sim.free()
	MetaService.reset_all()


func test_master_saving_is_bounded_and_explained() -> void:
	var total := 0
	for seed_value in range(1, 41):
		var res := _play("master", seed_value, 30)
		var per_target := {}
		for s: Dictionary in res["saves"]:
			total += 1
			var key := "%s:%d" % [s["target"], s["level"]]
			per_target[key] = int(per_target.get(key, 0)) + 1
			expect(float(s["ratio"]) >= 1.25 and int(s["cost"]) > int(s["points"]) and float(s["cost"]) <= float(s["points"]) + float(s["expected"]), "save reason holds: %s" % str(s))
		for key in per_target:
			expect(per_target[key] <= 2, "%s saved for at most twice (%d)" % [key, per_target[key]])
	print("MASTER_SAVES %d" % total)
	MetaService.reset_all()
