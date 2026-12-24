# 중앙 마법진 점등 재발 방지 (SKILL-TREE-01-CODEX-QA-01-R01 ST-QA-01): 중앙 (sp_gain) 최대 레벨이면 중앙 띠만 켜진다
extends TestBase


func _panel():
	var panel = load("res://scripts/ui/skill_panel.gd").new()
	Engine.get_main_loop().root.add_child(panel)
	return panel


func _meta():
	return Engine.get_main_loop().root.get_node("MetaService")


func test_center_ring_lights_alone_at_max_level() -> void:
	var m = _meta()
	var saved: Dictionary = m.levels.duplicate(true)
	var panel = _panel()
	m.levels = {"sp_gain": 2}
	panel.refresh()
	expect(not panel._band_on[0], "center ring stays dark at sp_gain Lv.2")
	m.levels = {"sp_gain": 3}
	panel.refresh()
	expect(panel._band_on[0] and not panel._band_on[1] and not panel._band_on[2] and not panel._band_on[3], "sp_gain Lv.3 lights only the center ring: %s" % str(panel._band_on))
	m.levels = {}
	panel.refresh()
	expect(panel._band_on == [false, false, false, false], "reset clears every ring")
	panel.free()
	m.levels = saved
