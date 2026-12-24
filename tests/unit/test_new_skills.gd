# 자동 보관 (레벨 x 2개) 과 요청 물건 표시 스킬 (2026-12-01)
extends TestBase


func _meta():
	return Engine.get_main_loop().root.get_node("MetaService")


func test_sell_auto_count_follows_level() -> void:
	var m = _meta()
	m.reset_all()
	expect(m.sell_auto_count() == 0, "no sell auto before buying")
	m.bank(200, randi() + 1)
	for id in ["sp_gain", "auto_pick"]:
		m.levels[id] = 1  # 선행 체인 (V4 트리: 루트 → 자동 줍기 → 판매 자동화)
	m.upgrade("sell_auto")
	expect(m.sell_auto_count() == 3, "level 1 sells 3")
	m.upgrade("sell_auto")
	m.upgrade("sell_auto")
	expect(m.sell_auto_count() == 9, "level 3 sells 9")
	m.reset_all()


func test_quest_mark_turns_on_after_buying() -> void:
	var m = _meta()
	m.reset_all()
	expect(not m.quest_mark_on(), "off before buying")
	m.bank(50, randi() + 1)
	for id in ["sp_gain", "speed", "dash", "find_same"]:
		m.levels[id] = 1  # 선행 체인 (트리 루트부터)
	m.upgrade("quest_mark")
	expect(m.quest_mark_on(), "on after buying")
	m.reset_all()
