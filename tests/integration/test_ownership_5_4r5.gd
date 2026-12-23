# 멀티 엔딩 5-4-R5 단계 2 QA-01: 재시작 후 소속 (가방 · 전달 공간 · 바닥) 보존과 UID 소속 유일성 (격리 경로, 실사용 저장 미접근).
extends TestBase


func _item(id: int, kind: String, state: int) -> ItemInstance:
	var d: ItemData = load("res://data/items/%s.tres" % kind)
	var it := ItemInstance.new(id, d, 0)
	it.state = state
	return it


func _owners(ids_bag: Array, ids_portal: Array, ids_floor: Array) -> Array:
	var all: Array = []
	all.append_array(ids_bag)
	all.append_array(ids_portal)
	all.append_array(ids_floor)
	return all


func test_carried_and_delivered_states_survive_restart_with_unique_owner() -> void:
	var keep_eligible: bool = EconomyManager.true_eligible
	EconomyManager.true_eligible = true  # 진엔딩 판: 전달 공간 소속 유지
	var keep_items: Dictionary = ItemManager.items.duplicate()
	var keep_carried: Array = ItemManager.carried_ids.duplicate()
	var keep_portal: Array = DungeonManager.delivery.items.duplicate()
	ItemManager.items.clear()
	ItemManager.carried_ids.clear()
	DungeonManager.delivery.items.clear()

	var bag := _item(11, "herb", ItemInstance.State.CARRIED)
	var portal := _item(12, "leather_armor", ItemInstance.State.DELIVERED)
	var floor_it := _item(13, "wolf_fang", ItemInstance.State.INCOMING)
	ItemManager.items[11] = bag
	ItemManager.items[12] = portal
	ItemManager.items[13] = floor_it
	ItemManager.carried_ids.append(11)
	DungeonManager.delivery.items.append(portal)

	var d := SaveData.capture([], "dungeon_clear", true, 0)
	d = SaveCodec.decode(SaveCodec.encode(d))  # 실제 저장 왕복
	ItemManager.items.clear()
	ItemManager.carried_ids.clear()
	DungeonManager.delivery.items.clear()
	SaveData.restore(d)

	expect(ItemManager.items.has(11) and ItemManager.items[11].state == ItemInstance.State.CARRIED, "carried item keeps CARRIED state after restart (got %s)" % str(ItemManager.items.get(11).state if ItemManager.items.has(11) else -1))
	expect(ItemManager.carried_ids == [11], "bag membership kept (got %s)" % str(ItemManager.carried_ids))
	expect(ItemManager.items.has(12) and ItemManager.items[12].state == ItemInstance.State.DELIVERED, "portal item keeps DELIVERED state after restart")
	expect(DungeonManager.delivery.items.size() == 1 and DungeonManager.delivery.items[0].instance_id == 12, "portal list keeps the delivered item")
	expect(ItemManager.items.has(13) and ItemManager.items[13].state == ItemInstance.State.INCOMING, "floor item stays INCOMING")

	# UID 소속 유일성: 가방 · 전달 공간 · 바닥에 같은 UID 가 두 번 나오면 안 된다
	var owners := _owners(ItemManager.carried_ids, _portal_ids(), _floor_ids())
	var seen := {}
	var dup := false
	for id in owners:
		if seen.has(id):
			dup = true
		seen[id] = true
	expect(not dup, "no UID is owned by two places after restart (owners %s)" % str(owners))

	ItemManager.items = keep_items
	ItemManager.carried_ids.clear()
	for id in keep_carried:
		ItemManager.carried_ids.append(id)
	DungeonManager.delivery.items.clear()
	for it in keep_portal:
		DungeonManager.delivery.items.append(it)
	EconomyManager.true_eligible = keep_eligible


func test_general_run_delivered_returns_to_floor_after_restart() -> void:
	var keep_items: Dictionary = ItemManager.items.duplicate()
	var keep_carried: Array = ItemManager.carried_ids.duplicate()
	var keep_portal: Array = DungeonManager.delivery.items.duplicate()
	var keep_eligible: bool = EconomyManager.true_eligible
	EconomyManager.true_eligible = false  # 일반 판: 전달품은 바닥으로 회수 (기존 정책)
	ItemManager.items.clear()
	ItemManager.carried_ids.clear()
	DungeonManager.delivery.items.clear()
	var portal := _item(21, "leather_armor", ItemInstance.State.DELIVERED)
	ItemManager.items[21] = portal
	DungeonManager.delivery.items.append(portal)
	var d := SaveData.capture([], "dungeon_clear", true, 0)
	d = SaveCodec.decode(SaveCodec.encode(d))
	ItemManager.items.clear()
	DungeonManager.delivery.items.clear()
	SaveData.restore(d)
	expect(ItemManager.items.has(21) and ItemManager.items[21].state == ItemInstance.State.INCOMING, "general run: delivered item returns to floor (INCOMING)")
	expect(DungeonManager.delivery.items.is_empty(), "general run: portal list stays empty")
	ItemManager.items = keep_items
	ItemManager.carried_ids.clear()
	for id in keep_carried:
		ItemManager.carried_ids.append(id)
	DungeonManager.delivery.items.clear()
	for it in keep_portal:
		DungeonManager.delivery.items.append(it)
	EconomyManager.true_eligible = keep_eligible


func _portal_ids() -> Array:
	var out: Array = []
	for it in DungeonManager.delivery.items:
		out.append(it.instance_id)
	return out


func _floor_ids() -> Array:
	var out: Array = []
	for it: ItemInstance in ItemManager.items.values():
		if it.state == ItemInstance.State.INCOMING:
			out.append(it.instance_id)
	return out
