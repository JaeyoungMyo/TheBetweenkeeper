# 자동 보관 (레벨 x 2개) 과 요청 물건 표시 스킬 (2026-12-01)
extends TestBase


func _meta():
	return Engine.get_main_loop().root.get_node("MetaService")


func test_auto_store_count_follows_level() -> void:
	var m = _meta()
	m.reset_all()
	expect(m.auto_store_count() == 0, "no auto store before buying")
	m.bank(200, randi() + 1)
	m.upgrade("auto_store")
	expect(m.auto_store_count() == 2, "level 1 stores 2")
	m.upgrade("auto_store")
	m.upgrade("auto_store")
	expect(m.auto_store_count() == 6, "level 3 stores 6")
	m.reset_all()


func test_quest_mark_turns_on_after_buying() -> void:
	var m = _meta()
	m.reset_all()
	expect(not m.quest_mark_on(), "off before buying")
	m.bank(50, randi() + 1)
	m.upgrade("quest_mark")
	expect(m.quest_mark_on(), "on after buying")
	m.reset_all()
