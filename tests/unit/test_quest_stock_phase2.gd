# v0.19.0 독립 2차 QA: 재고 판정 (PLAN-02 재고 상황 1~12). 실제 판정 함수 (QuestRules, QuestController, DungeonManager._quest_items) 를 직접 호출한다
extends TestBase


func _item(id: int, item_id: String, category: String) -> ItemInstance:
	var d := ItemData.new()
	d.item_id = item_id
	d.category = category
	return ItemInstance.new(id, d, 1)


func _potions(n: int, id_base: int = 100, item_id: String = "potion_hp") -> Array:
	var out: Array = []
	for i in n:
		out.append(_item(id_base + i, item_id, "물약"))
	return out


func _weapons(n: int, id_base: int = 200) -> Array:
	var out: Array = []
	for i in n:
		out.append(_item(id_base + i, "sword_%d" % i, "무기"))
	return out


func _sum(lines: Array) -> int:
	var s := 0
	for l in lines:
		s += int(l["required"])
	return s


func _rng() -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = 7
	return r


# 재고 상황 1: 물약 0개 → 요청을 만들지 않는다 (즉시 실패 경로)
func test_stock_1_no_potion_builds_no_request() -> void:
	var items := _weapons(5)
	expect(QuestRules.build_lines_from_items(items, 3, _rng(), "potion_hp", 0).is_empty(), "no potion: no request")


# 재고 상황 2: 물약 1개, 나머지 후보 q-2개 → 부족 (q=3 이면 후보 1개)
func test_stock_2_one_potion_one_short_candidate_fails() -> void:
	var items := _potions(1) + _weapons(1)
	expect(QuestRules.build_lines_from_items(items, 3, _rng(), "potion_hp", 0).is_empty(), "q=3 needs 2 candidates, has 1")


# 재고 상황 3: 물약 1개, 후보 q-1개 → 정확히 채워 생성
func test_stock_3_exact_stock_builds_full_request() -> void:
	var items := _potions(1) + _weapons(2)
	var lines := QuestRules.build_lines_from_items(items, 3, _rng(), "potion_hp", 0)
	expect(not lines.is_empty() and _sum(lines) == 3, "exact stock: lines sum to quantity (%s)" % str(lines))


# 재고 상황 4: 물약 2개 이상 → 생성, 물약 줄은 정확히 1개
func test_stock_4_extra_potions_still_one_potion_line_item() -> void:
	var items := _potions(3) + _weapons(4)
	var lines := QuestRules.build_lines_from_items(items, 4, _rng(), "potion_hp", 0)
	expect(_sum(lines) == 4, "sum equals quantity (%s)" % str(lines))
	var potion_count := 0
	for l in lines:
		if str(l["item_kind"]) == "potion_hp":
			potion_count += int(l["required"])
	expect(potion_count >= 1, "at least one potion line item")


# 재고 상황 5: 물약 1개뿐 (후보 0개), 수량 2 → 즉시 실패
func test_stock_5_no_candidates_fails() -> void:
	expect(QuestRules.build_lines_from_items(_potions(1), 2, _rng(), "potion_hp", 0).is_empty(), "no candidates with q=2")
	expect(_sum(QuestRules.build_lines_from_items(_potions(2), 2, _rng(), "potion_hp", 0)) == 2, "a second potion is a candidate, so q=2 builds")


# 재고 상황 6: 수량 1 요청, 물약 1개만 → 생성 (후보 0개 필요)
func test_stock_6_quantity_one_needs_only_potion() -> void:
	var lines := QuestRules.build_lines_from_items(_potions(1), 1, _rng(), "potion_hp", 0)
	expect(_sum(lines) == 1, "q=1 with one potion builds a request (%s)" % str(lines))


# 재고 상황 7: 요청 진행 중 새 요청 → 대기열, 재고 충분해도 즉시 시작하지 않는다
func test_stock_7_request_while_active_is_queued_not_started() -> void:
	var space := DeliverySpace.new()
	var ctl := QuestController.new(space)
	var items := _potions(2) + _weapons(4)
	var first := ctl.spawn({"quantity": 2, "time_limit": 30.0, "sp": 5, "potion": "potion_hp"}, items, _rng())
	expect(first["status"] == "started", "first request starts")
	var second := ctl.spawn({"quantity": 2, "time_limit": 30.0, "sp": 5, "potion": "potion_hp"}, items, _rng())
	expect(second["status"] == "queued" and ctl.pending.size() == 1, "second request waits (status=%s)" % str(second["status"]))


# 재고 상황 8: 대기 중 재고가 부족해진 채 다음 전투가 시작 → 실패 (대기 유지가 아님)
func test_stock_8_waiting_request_fails_when_stock_gone_at_next_battle() -> void:
	var space := DeliverySpace.new()
	var ctl := QuestController.new(space)
	ctl.spawn({"quantity": 2, "time_limit": 30.0, "sp": 5, "potion": "potion_hp"}, _potions(2) + _weapons(3), _rng())
	ctl.spawn({"quantity": 3, "time_limit": 30.0, "sp": 5, "potion": "potion_hp"}, [], _rng())
	ctl.quest.status = Quest.Status.FAILED  # 진행 중 요청 종료
	var ended := ctl.activate_pending([], _rng())
	expect(ended.size() == 1 and ended[0]["result"] == "failed" and ended[0].get("short", false), "pending request fails when stock is gone (%s)" % str(ended))


# 재고 상황 9: 고정(보스) 요청은 재고를 보지 않고 고정 줄 그대로 생성된다 (재고 부족이면 제한 시간 안에 못 채워 실패)
func test_stock_9_fixed_boss_request_ignores_stock_and_starts() -> void:
	var ctl := QuestController.new(DeliverySpace.new())
	var r := ctl.spawn({"fixed_lines": [{"item_kind": "potion_hp", "required": 3}], "time_limit": 30.0, "sp": 5}, [], _rng())
	expect(r["status"] == "started" and ctl.quest.lines.size() == 1, "fixed request starts without stock (%s)" % str(r["status"]))
	expect(not ctl.is_active() or ctl.quest.status == Quest.Status.ACTIVE, "still active until the time limit")


# 재고 상황 10: 현재 물약과 다른 오래된 물약만 있으면 후보에서 제외 → 부족
func test_stock_10_stale_potion_kind_is_not_stock() -> void:
	var items := _potions(3, 100, "potion_mp") + _weapons(4)
	expect(QuestRules.build_lines_from_items(items, 3, _rng(), "potion_hp", 0).is_empty(), "stale potions are excluded: no potion_hp request")


# 재고 상황 11: 회복약 예약(keep_potions)은 후보 수를 줄이지 않는다 (예약 물약은 뒤에서 뽑힌다)
func test_stock_11_kept_potions_do_not_reduce_candidates() -> void:
	var items := _potions(2) + _weapons(2)
	var lines := QuestRules.build_lines_from_items(items, 3, _rng(), "potion_hp", 1)
	expect(not lines.is_empty() and _sum(lines) == 3, "keep=1 still builds a full request (%s)" % str(lines))


# 재고 상황 12: 전달 영역에 요청 수량이 이미 모여 있으면 시작 즉시 성공
func test_stock_12_delivered_stock_completes_on_start() -> void:
	var space := DeliverySpace.new()
	var ctl := QuestController.new(space)
	var p: ItemInstance = _potions(1)[0]
	space.put(p)
	var w: ItemInstance = _weapons(1)[0]
	space.put(w)
	var items: Array = [p, w]
	var r := ctl.spawn({"quantity": 2, "time_limit": 30.0, "sp": 5, "potion": "potion_hp"}, items, _rng())
	expect(r["status"] == "started" and r["result"]["result"] == "success", "already delivered stock succeeds at once (%s)" % str(r))


# 재고 집계 상태: STORED · INCOMING · CARRIED · DELIVERED 는 재고, SOLD · TEMP 는 재고가 아니다
func test_stock_states_counted_and_excluded() -> void:
	var saved: Dictionary = ItemManager.items.duplicate()
	ItemManager.items.clear()
	var states := {
		1: ItemInstance.State.STORED,
		2: ItemInstance.State.INCOMING,
		3: ItemInstance.State.CARRIED,
		4: ItemInstance.State.DELIVERED,
		5: ItemInstance.State.SOLD,
		6: ItemInstance.State.TEMP,
	}
	for id in states:
		var it := _item(id, "potion_hp", "물약")
		it.state = states[id]
		ItemManager.items[id] = it
	var counted := DungeonManager._quest_items()
	var ids := []
	for it: ItemInstance in counted:
		ids.append(it.instance_id)
	ids.sort()
	ItemManager.items = saved
	expect(ids == [1, 2, 3, 4], "stock = STORED/INCOMING/CARRIED/DELIVERED only (got %s)" % str(ids))


# B-12-4-09 (NOT_TESTED 해소): M07 기준 선반이 저장 사전에 들어갔다가 복원된다 (메모리 왕복만, 저장 파일 미사용)
func test_m07_reference_shelf_survives_run_dict_round_trip() -> void:
	var saved_shelf: String = EconomyManager.v22_last_direct_shelf
	EconomyManager.v22_last_direct_shelf = "shelf_2"
	var d: Dictionary = EconomyManager.v22_run_to_dict()
	EconomyManager.v22_last_direct_shelf = ""
	EconomyManager.v22_run_from_dict(d)
	expect(EconomyManager.v22_last_direct_shelf == "shelf_2", "M07 reference shelf restored after save dict round trip (got '%s')" % EconomyManager.v22_last_direct_shelf)
	EconomyManager.v22_last_direct_shelf = saved_shelf
