# 도감: 얻은 것만 기록되고 (한 번만, 저장 후에도 남는다), 전체 개수는 데이터에서 읽는다
extends TestBase


func _meta():
	return Engine.get_main_loop().root.get_node("MetaService")


func test_codex_records_each_discovery_once_and_persists() -> void:
	_meta().reset_all()
	_meta().record_item("wooden_sword")
	_meta().record_item("wooden_sword")
	_meta().record_augment("speed")
	_meta().record_skill("speed")
	expect(_meta().codex_items == ["wooden_sword"], "same item is recorded once")
	expect(_meta().codex_augments == ["speed"], "augment recorded")
	expect(_meta().codex_skills == ["speed"], "skill recorded")
	_meta().load_meta()
	expect(_meta().codex_items == ["wooden_sword"], "codex survives save and reload")
	_meta().reset_all()
	expect(_meta().codex_items.is_empty(), "reset clears the codex")


func test_codex_totals_come_from_data() -> void:
	var panel = load("res://scripts/ui/codex_panel.gd").new()
	expect(panel._all_items().size() == 46, "item kinds total 46")
	expect(panel._load_augments().size() == 42, "augment total is read from augments_v22.json (V2.2 42)")
	panel.free()


## P14 R03: 프롤로그 (PRO) 와 엔딩 9종 (G00 · N00 · H01~H05 · T00) 그림이 모두 있다
func test_codex_ending_icons_cover_prologue_and_nine_endings() -> void:
	var panel = load("res://scripts/ui/codex_panel.gd").new()
	for key in ["PRO", "G00", "N00", "H01", "H02", "H03", "H04", "H05", "T00"]:
		expect(panel._codex_ending_tex(key) != null, "codex icon exists: %s" % key)
	panel.free()
