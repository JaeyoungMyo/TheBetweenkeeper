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
	expect(panel._all_items().size() >= 10, "item total is read from data/items")
	expect(panel._load_augments().size() == 12, "augment total is read from augments.json")
	panel.free()
