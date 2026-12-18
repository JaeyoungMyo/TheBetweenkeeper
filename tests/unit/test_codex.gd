# 도감: 얻은 것만 기록되고 (한 번만, 저장 후에도 남는다), 전체 개수는 데이터에서 읽는다
extends TestBase


func _meta():
	return Engine.get_main_loop().root.get_node("MetaService")


func test_codex_records_each_discovery_once_and_persists() -> void:
	_meta().reset_all()
	_meta().record_item("sword")
	_meta().record_item("sword")
	_meta().record_augment("speed")
	_meta().record_skill("speed")
	expect(_meta().codex_items == ["sword"], "same item is recorded once")
	expect(_meta().codex_augments == ["speed"], "augment recorded")
	expect(_meta().codex_skills == ["speed"], "skill recorded")
	_meta().load_meta()
	expect(_meta().codex_items == ["sword"], "codex survives save and reload")
	_meta().reset_all()
	expect(_meta().codex_items.is_empty(), "reset clears the codex")


func test_codex_totals_come_from_data() -> void:
	var panel = load("res://scripts/ui/codex_panel.gd").new()
	expect(panel._all_items().size() == 77, "item kinds total 77")
	expect(panel._load_augments().size() == 42, "augment total is read from augments_v22.json (V2.2 42)")
	panel.free()


## P14 R03: 프롤로그 (PRO) 와 승인된 엔딩 그림 7종 (G00 · N00 · H01~H05) 이 있고, T00 은 승인 전이라 그림이 없다
func test_codex_ending_icons_map_approved_set_only() -> void:
	var panel = load("res://scripts/ui/codex_panel.gd").new()
	for key in ["PRO", "G00", "N00", "H01", "H02", "H03", "H04", "H05"]:
		expect(panel._codex_ending_tex(key) != null, "codex icon exists: %s" % key)
	expect(panel._codex_ending_tex("T00") == null, "T00 has no codex icon until approved")
	panel.free()
