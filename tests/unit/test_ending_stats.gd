# 멀티 엔딩 1단계: 판 안 통계 (EndingStats) 집계 규칙 (END-TEST)
extends TestBase


func test_first_store_counted_once_per_uid() -> void:
	var s := EndingStats.new()
	expect(s.record_store(7, "manual"), "first store recorded")
	expect(not s.record_store(7, "auto"), "same uid again ignored (take out and re-store does not recount)")
	expect(s.manual_first == 1 and s.auto_first == 0, "manual first kept, auto not added")


func test_auto_then_manual_later_is_auto() -> void:
	var s := EndingStats.new()
	s.record_store(3, "auto")
	s.record_store(3, "manual")
	expect(s.auto_first == 1 and s.manual_first == 0, "first source decides")


func test_different_uids_same_kind_counted_separately() -> void:
	var s := EndingStats.new()
	s.record_store(10, "auto")
	s.record_store(11, "auto")
	expect(s.auto_first == 2, "two distinct instances are two counts")


func test_perfect_requires_all_zero_and_once_per_dungeon() -> void:
	var s := EndingStats.new()
	expect(not s.record_perfect(2, 1, 0, 0), "floor item blocks perfect")
	expect(not s.record_perfect(2, 0, 1, 0), "bag item blocks perfect")
	expect(not s.record_perfect(2, 0, 0, 1), "temp storage bypass blocked")
	expect(s.record_perfect(2, 0, 0, 0), "clean state counts")
	expect(not s.record_perfect(2, 0, 0, 0), "same dungeon only once")
	expect(s.perfect_count() == 1, "one perfect so far")


func test_checkpoint_and_families() -> void:
	var s := EndingStats.new()
	s.record_family("carry")
	s.record_family("carry")
	s.record_family("")
	s.record_family("sort")
	expect(s.families.size() == 2, "families unique and non-empty")
	s.checkpoint(4, 2, 1, 0)
	expect(s.checkpoints["4"]["ok"] == 2 and s.checkpoints["4"]["ng"] == 1, "checkpoint stores quest counts")


func test_final_tail_overwrites() -> void:
	var s := EndingStats.new()
	s.record_final_tail(9, 4, 2)
	s.record_final_tail(3, 1, 0)
	expect(int(s.final_tail["floor"]) == 3 and int(s.final_tail["temp"]) == 0, "last battle value kept")


func test_roundtrip_and_empty_dict() -> void:
	var s := EndingStats.new()
	s.record_store(5, "auto")
	s.record_perfect(2, 0, 0, 0)
	s.record_family("magic")
	s.checkpoint(6, 1, 0, 3)
	s.record_final_tail(2, 0, 0)
	var back := EndingStats.from_dict(s.to_dict())
	expect(back.auto_first == 1 and back.perfect_count() == 1, "round trip keeps counts")
	expect(back.checkpoints["6"]["scroll"] == 3 and back.final_tail["floor"] == 2, "round trip keeps nested data")
	var empty := EndingStats.from_dict({})
	expect(empty.auto_first == 0 and empty.first_store.is_empty() and not empty.incomplete, "empty dict gives fresh stats")
	expect(EndingStats.from_dict("bad").perfect_count() == 0, "bad type gives fresh stats")


func test_store_source_follows_action_and_override() -> void:
	EconomyManager.ending = EndingStats.new()
	ItemManager.action_source = "direct"
	EconomyManager.ending_on_store(101)
	ItemManager.action_source = "auto"
	EconomyManager.ending_on_store(102)
	ItemManager.action_source = "augment"
	EconomyManager.ending_on_store(103)
	ItemManager.action_source = "direct"
	EconomyManager.ending_source_override = "auto"  # 주문서 정리 경로
	EconomyManager.ending_on_store(104)
	EconomyManager.ending_source_override = ""
	expect(EconomyManager.ending.manual_first == 1, "direct -> manual")
	expect(EconomyManager.ending.auto_first == 3, "auto, augment, override -> auto")
	ItemManager.action_source = "direct"


func test_save_roundtrip_keeps_ending_stats() -> void:
	EconomyManager.reset_run()
	EconomyManager.ending.record_perfect(2, 0, 0, 0)
	EconomyManager.ending.record_store(9, "auto")
	var d := SaveCodec.decode(SaveCodec.encode(SaveData.capture([], "dungeon_clear", true, 0)))
	EconomyManager.reset_run()
	SaveData.restore(d)
	expect(EconomyManager.ending.perfect_count() == 1, "perfect kept after save/load")
	expect(EconomyManager.ending.auto_first == 1, "first store kept after save/load")
	expect(not EconomyManager.ending.incomplete, "new save is complete")


func test_old_save_without_ending_key_is_incomplete() -> void:
	EconomyManager.reset_run()
	var d := SaveCodec.decode(SaveCodec.encode(SaveData.capture([], "dungeon_clear", true, 0)))
	d.erase("ending")
	SaveData.restore(d)
	expect(EconomyManager.ending.incomplete, "old save marked incomplete (no fragment/H03/H04 grant)")
	expect(EconomyManager.ending.perfect_count() == 0, "no fabricated perfect count")
