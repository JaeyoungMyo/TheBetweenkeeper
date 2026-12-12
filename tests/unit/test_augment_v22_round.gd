# 증강 V2.2 회차 상태: 대기 → 제시 → 리롤(2회 제한, 3 → 6 SP) → 선택 완료, 저장 복원 시 후보 유지, 같은 시드 재현
extends TestBase


func _round_at(dungeon_no: int) -> AugmentV22Round:
	var r := AugmentV22Round.new()
	r.mark_pending(dungeon_no)
	return r


func test_open_draws_three_and_restores_same_ids_without_redraw() -> void:
	var r := _round_at(2)
	var first := r.open(2, 777, [])
	expect(first.size() == 3, "three offers")
	var ids_first := []
	for c: Dictionary in first:
		ids_first.append(c["id"])
	# 저장 후 복원: 같은 ID 그대로 (다시 뽑지 않는다)
	var restored := AugmentV22Round.from_dict(r.to_dict())
	var again := restored.open(2, 999999, [])
	var ids_again := []
	for c: Dictionary in again:
		ids_again.append(c["id"])
	expect(ids_again == ids_first, "restored offers identical")


func test_same_seed_reproduces_offers() -> void:
	var a := _round_at(5)
	var b := _round_at(5)
	var ia := AugmentV22Round._ids_of(a.open(5, 4242, []))
	var ib := AugmentV22Round._ids_of(b.open(5, 4242, []))
	expect(ia == ib, "same run seed + dungeon -> same offers")


func test_rarity_follows_dungeon_table() -> void:
	# D4 · D8 은 에픽 100%, D2 · D5 는 노말 100%, D1 · D7 은 레어 100%
	expect(AugmentV22Round.new().rarity == "", "fresh round has no rarity")
	var cases := {4: "epic", 8: "epic", 2: "normal", 5: "normal", 1: "rare", 7: "rare"}
	for no in cases:
		var r := _round_at(no)
		r.open(no, 31, [])
		expect(r.rarity == cases[no], "D%d rarity %s" % [no, cases[no]])


func test_reroll_limit_two_per_round() -> void:
	var r := _round_at(3)
	r.open(3, 5, [])
	var got := 0
	for i in 3:
		var res := r.reroll(5, [])
		if res["ok"]:
			r.commit_reroll(int(res["next_index"]), res["new_ids"], true)
			got += 1
	expect(got == 2, "only two rerolls per round (got %d)" % got)


func test_paid_price_steps_three_then_six() -> void:
	var r := _round_at(3)
	r.open(3, 8, [])
	expect(r.next_paid_price() == 3, "first paid price 3")
	var res := r.reroll(8, [])
	r.commit_reroll(int(res["next_index"]), res["new_ids"], true)
	expect(r.next_paid_price() == 6, "second paid price 6")


func test_free_reroll_does_not_raise_price() -> void:
	var r := _round_at(3)
	r.open(3, 8, [])
	var res := r.reroll(8, [])
	r.commit_reroll(int(res["next_index"]), res["new_ids"], false)
	expect(r.next_paid_price() == 3, "free reroll keeps price at 3")


func test_pick_or_skip_ends_round_and_offers_nothing_on_reopen() -> void:
	var r := _round_at(1)
	r.open(1, 12, [])
	r.pick_done()
	expect(r.stage == "done", "done after pick")
	expect(r.open(1, 12, []).is_empty(), "no offers after done (saved finished choice)")


func test_pending_state_survives_save_and_opens_offers() -> void:
	# 클리어 저장 직후(후보 미생성) 복원하면 같은 시드로 후보를 연다
	var before := _round_at(4)
	var restored := AugmentV22Round.from_dict(before.to_dict())
	var offers := restored.open(4, 61, [])
	expect(offers.size() == 3 and restored.stage == "offered", "pending restores into offered")
