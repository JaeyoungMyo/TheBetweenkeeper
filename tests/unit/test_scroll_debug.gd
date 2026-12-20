# F1 주문서 디버그 (DEBUG-DUNGEON-01-R01 D04): 8종 모두 지정 적용 가능, 지속 효과만 해제, 즉시 효과는 해제 대상이 아님.
extends TestBase


func test_all_eight_effects_apply_by_id() -> void:
	var ms = Engine.get_main_loop().root.get_node("MagicService")
	ms.clear()
	var rng := RandomNumberGenerator.new()
	expect(ScrollEffects.EFFECTS.size() == 8, "scroll table has 8 effects")
	for e: Dictionary in ScrollEffects.EFFECTS:
		var got: Dictionary = ms.cast(rng, str(e["id"]))
		expect(str(got["id"]) == str(e["id"]), "forced cast applies %s" % e["id"])
	ms.clear()


func test_timed_effect_removes_and_instant_does_not() -> void:
	var ms = Engine.get_main_loop().root.get_node("MagicService")
	ms.clear()
	var rng := RandomNumberGenerator.new()
	ms.cast(rng, "speed_x2")
	expect(ms.is_active_effect("speed_x2"), "timed effect is active after cast")
	expect(ms.remove_effect("speed_x2"), "timed effect removed")
	expect(not ms.is_active_effect("speed_x2"), "removed timed effect is gone")
	ms.cast(rng, "sp_gain")
	expect(not ms.remove_effect("sp_gain"), "instant effect is not a removal target")
	ms.clear()
