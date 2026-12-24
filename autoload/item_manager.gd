# ItemManager (오토로드, U1 소유). 아이템 개체 생성과 들고 있는 아이템 관리 (BR-U1-06)
extends Node

signal item_state_changed(item_id: int, state: int)
signal item_dropped(item_id: int, position: Vector2)
signal store_rejected(facility_id: String, message: String)
signal item_stored(item: ItemInstance)
signal capacity_changed(capacity: int)

const REJECT_MESSAGE := "칸이 가득 찼어요"

var items: Dictionary = {}
var carried_ids: Array[int] = []
## 지금 처리 중인 행동의 출처: "direct" (플레이어 직접) 또는 "auto" (자동 줍기 · 자동 정리). V2.2 직접 행동 집계에 쓴다
var action_source := "direct"
var bag_size: int = CarryRules.BASE_BAG
var _next_id: int = 1
const ITEM_HALF := 10.0  # 맵 아이템 반지름 (ItemView 20px)
## 외곽선 (ItemView 선택 표시 grow 2px) 여유: 자동 낙하 영역에서 본체와 함께 본다 (ITEM-DROP-AREA-01)
const ITEM_OUTLINE_PAD := 2.0
var floor_bounds := Rect2()
## 자동 낙하 전용 영역 (WorldView.auto_drop_zone). 비어 있으면 자동 낙하도 기존 floor_position 을 쓴다
var auto_drop_bounds := Rect2()
var floor_blocked: Array = []


func create_item(data: ItemData, stage_id: int) -> ItemInstance:
	var item := ItemInstance.new(_next_id, data, stage_id)
	items[_next_id] = item
	_next_id += 1
	return item


## 새 게임: 아이템과 가방 상태를 처음으로 되돌린다
func reset_run() -> void:
	MagicService.clear()  # 새 판에 이전 지속 효과를 넘기지 않는다 (QA M-1)
	bag_trim_pending = false
	items.clear()
	carried_ids.clear()
	bag_size = CarryRules.BASE_BAG + 2 * MetaService.level("bag_skill")
	_next_id = 1
	floor_blocked = []


func capacity() -> int:
	return CarryRules.capacity(bag_size) + MagicService.bag_bonus()


## 가방 확장 증강: 손에 드는 개수를 amount 만큼 늘린다 (최대 CarryRules.MAX_BAG = 15). 늘었으면 true
func upgrade_bag(amount: int = 1) -> bool:
	if bag_size >= CarryRules.MAX_BAG:
		return false
	bag_size = mini(bag_size + amount, CarryRules.MAX_BAG)
	capacity_changed.emit(capacity())
	return true


## 바닥 칸 한도 (10개) 를 지키는 낙하 위치
func floor_position(pos: Vector2) -> Vector2:
	var counts := _floor_stack_counts()
	# 아이템 그림(지름 ITEM_SIZE)이 벽 안쪽을 넘지 않도록 가장자리에서 반지름만큼 안으로 민다
	var clamped := pos
	if floor_bounds.has_area():
		var half := Vector2(ITEM_HALF, ITEM_HALF)
		clamped = pos.clamp(floor_bounds.position + half, floor_bounds.end - half)
	return FloorRules.resolve(clamped, counts, floor_bounds, floor_blocked)


## 자동 낙하 (입고 · 쓰러짐 흩기 · 상점 구매품 등) 의 위치: 자동 낙하 전용 영역 안쪽으로 맞춘다 (ITEM-DROP-AREA-01)
## 영역 정보가 없으면 floor_position 과 같다. 수동 내려놓기 (drop_carried_at · drop_stored 의 기본) 에는 쓰지 않는다
func auto_drop_position(pos: Vector2) -> Vector2:
	if not auto_drop_bounds.has_area():
		return floor_position(pos)
	var counts := _floor_stack_counts()
	var clamped := pos.clamp(auto_drop_bounds.position, auto_drop_bounds.end)
	return FloorRules.resolve(clamped, counts, auto_drop_bounds, floor_blocked)


func _floor_stack_counts() -> Dictionary:
	var counts := {}
	for it: ItemInstance in items.values():
		if it.state == ItemInstance.State.INCOMING:
			var cell := FloorRules.cell_of(it.world_position)
			counts[cell] = counts.get(cell, 0) + 1
	return counts


## 주문서 정리: 바닥(INCOMING) 아이템을 선반 칸에 들어갈 만큼 모두 넣는다. 가방은 건드리지 않는다 (SCR-06 개정)
## 같은 아이템이 이미 있는 칸에 먼저 넣고, 그런 칸이 없거나 가득 차면 앞쪽 선반 · 칸부터 빈 자리에 넣는다 (INV-33)
## facilities: FacilityState 배열. 넣은 개수를 돌려준다. 칸이 모자란 아이템은 바닥에 남는다
func floor_to_shelves(facilities: Array) -> int:
	var moved := 0
	var ids := items.keys()
	ids.sort()
	for id in ids:
		var item: ItemInstance = items[id]
		if item.state != ItemInstance.State.INCOMING:
			continue
		var placed := false
		for pass_same in [true, false]:
			for facility in facilities:
				for slot in facility.slot_count:
					if pass_same and not _slot_has_item_kind(facility, slot, item.data.item_id):
						continue
					item.state = ItemInstance.State.CARRIED  # place_into_facility 는 들고 있는 아이템만 받는다
					var was_full: bool = facility.total_items() >= facility.max_items()
					if StorageService.place_into_facility(item, facility, slot)["ok"]:
						EconomyManager.v22_on_shelf_filled(id, was_full, facility)
						placed = true
						break
					item.state = ItemInstance.State.INCOMING
				if placed:
					break
			if placed:
				break
		if placed:
			item_state_changed.emit(item.instance_id, item.state)
			moved += 1
	return moved


## 자동 정리 (액티브 스킬, 키 3): 보자기 아이템을 적재 가능한 후보 전체에서 아래 우선순위로 넣는다 (PLAY-FIX-01-P18-R01).
##   1 같은 종류 (item_id) 가 들어 있고 자리가 남은 칸
##   2 같은 상위 카테고리 (ItemData.category) 가 들어 있고 자리가 남은 칸
##   3 같은 카테고리 칸과 상하좌우로 인접한 빈칸 (같은 선반 안)
##   4 나머지 빈칸 (빈 선반 포함)
##   5 넣을 곳이 없으면 보자기에 남는다
## 각 단계 안에서는 선반 · 칸 순서 (기존 정책). 줍은 순서도 기존 정책. 기존 적재 아이템은 옮기지 않는다.
## 카테고리 없는 아이템은 카테고리 일치 판정에서만 제외하고 빈칸 적재는 허용한다.
## keep(item) 이 true 인 아이템 (긴급 요청에 필요한 것) 은 남긴다. 넣은 아이템 목록을 돌려준다
func bag_to_shelves(facilities: Array, keep: Callable = Callable()) -> Array:
	var moved: Array = []
	for id in carried_ids.duplicate():
		var item: ItemInstance = items[id]
		if keep.is_valid() and keep.call(item):
			continue
		var target := _sort_target(facilities, item.data)
		if target.is_empty():
			continue
		if place_carried(id, target[0], target[1])["ok"]:
			moved.append(item)
	return moved


## [선반, 칸]: 자리 고르기. 1 · 2 는 같은 종류 → 같은 카테고리 칸 (자리 남은 칸), 3 · 4 는 빈칸 (인접 우선, 그다음 아무 빈칸).
## 없으면 []
func _sort_target(facilities: Array, data: ItemData) -> Array:
	for same_kind in [true, false]:
		for facility: FacilityState in facilities:
			for slot in facility.slot_count:
				if facility.slot_items[slot].size() >= facility.slot_limit:
					continue
				var hit := _slot_has_item_kind(facility, slot, data.item_id) if same_kind else _slot_has_category(facility, slot, data.category)
				if hit:
					return [facility, slot]
	for facility: FacilityState in facilities:
		for slot in facility.slot_count:
			if facility.slot_items[slot].is_empty() and _adjacent_to_category(facility, slot, data.category):
				return [facility, slot]
	for facility: FacilityState in facilities:
		for slot in facility.slot_count:
			if facility.slot_items[slot].is_empty():
				return [facility, slot]
	return []


## 칸 slot 과 같은 선반에서 상하좌우로 맞닿은 칸 중 같은 카테고리 아이템이 있는 칸이 있는지 (카테고리 없으면 false)
func _adjacent_to_category(facility: FacilityState, slot: int, category: String) -> bool:
	for other in facility.slot_count:
		if StorageFacility.slots_adjacent(slot, other) and _slot_has_category(facility, other, category):
			return true
	return false


## 칸에 같은 상위 카테고리 아이템이 있는지. 카테고리가 비어 있으면 항상 false
func _slot_has_category(facility: FacilityState, slot: int, category: String) -> bool:
	if category == "":
		return false
	for other_id in facility.slot_items[slot]:
		if items.has(other_id) and items[other_id].data.category == category:
			return true
	return false


func _slot_has_item_kind(facility: FacilityState, slot: int, item_id: String) -> bool:
	for other_id in facility.slot_items[slot]:
		if items.has(other_id) and items[other_id].data.item_id == item_id:
			return true
	return false


## 주문서는 줍는 즉시 사라진다 (창고 · 가방을 차지하지 않는다)
func consume_scroll(item: ItemInstance) -> void:
	item.state = ItemInstance.State.SOLD
	item.facility_id = ""
	item.slot_index = -1
	item_state_changed.emit(item.instance_id, item.state)


func has_room() -> bool:
	return carried_ids.size() < capacity()


func carried_items() -> Array:
	return carried_ids.map(func(id: int) -> ItemInstance: return items[id])


func try_pick_up(item: ItemInstance, player_pos: Vector2, item_mul: float = 0.0) -> bool:
	if not StorageService.pick_up(item, player_pos, has_room(), item_mul):
		return false
	carried_ids.append(item.instance_id)
	MetaService.record_item(item.data.item_id)
	item_state_changed.emit(item.instance_id, item.state)
	if action_source == "direct":
		_play_sfx("pickup")
		EconomyManager.v22_on_direct_pick(item.instance_id, not has_room())
	else:
		_check_bag_full()
	return true


## 보자기에 1개가 들어온 직후에 부른다 (가득 차 있으면 더 들어올 수 없어 한 번만 걸린다)
func _check_bag_full() -> void:
	if not has_room():
		EconomyManager.v22_on_bag_full()


## 승인 효과음 (BgmService). 자동 처리 경로는 호출하지 않는다
func _play_sfx(event: String) -> void:
	if not is_inside_tree():
		return  # 씬 트리 밖 (단위 테스트의 독립 인스턴스) 에서는 소리를 내지 않는다
	var bgm := get_node_or_null("/root/BgmService")
	if bgm != null:
		bgm.play_sfx(event)


## 가벼운 짐 만료 (DEC-06): 정상 용량을 넘는 아이템을 마지막 획득 순서부터 최대 3개 바닥에 떨어뜨린다. 넘지 않으면 아무 일도 없다
const BAG_OVERFLOW_DROP_MAX := 3


## 불러오기 직후 정상 용량을 넘은 가방을 처리 대기 (플레이어 위치가 정해진 뒤 storage_room 이 처리한다)
var bag_trim_pending := false


## 대기 중인 가방 초과분을 주어진 위치에서 낙하시킨다. 처리했으면 낙하 개수, 대기가 없으면 0
func apply_pending_bag_trim(feet_pos: Vector2) -> int:
	if not bag_trim_pending:
		return 0
	return drop_bag_overflow(feet_pos)  # 대기 상태는 drop_bag_overflow 가 다시 정한다


## 낙하 실패 시 아이템은 가방에 그대로 남고 대기 상태를 유지해 다음 프레임에 다시 시도한다.
## 성공한 낙하마다 가방 목록이 줄어 반복은 유한하며, 실패가 BAG_TRIM_RETRY_MAX 회 이어지면 중단하고 경고한다
const BAG_TRIM_RETRY_MAX := 10
var _bag_trim_fails := 0


func drop_bag_overflow(feet_pos: Vector2) -> int:
	var excess := carried_ids.size() - CarryRules.capacity(bag_size)
	var n := clampi(excess, 0, BAG_OVERFLOW_DROP_MAX)
	var dropped := 0
	var failed := false
	for i in n:
		var id: int = carried_ids.back()
		if not drop_carried_at(id, feet_pos):
			failed = true
			break
		dropped += 1
	if not failed:
		_bag_trim_fails = 0
		bag_trim_pending = false
		return dropped
	_bag_trim_fails += 1
	if _bag_trim_fails >= BAG_TRIM_RETRY_MAX:
		push_warning("가방 초과분 낙하가 %d회 실패했다. 아이템은 가방에 남는다" % _bag_trim_fails)
		_bag_trim_fails = 0
		bag_trim_pending = false
	else:
		bag_trim_pending = true
	return dropped


func drop_carried_at(item_id: int, feet_pos: Vector2) -> bool:
	if item_id not in carried_ids:
		return false
	var item: ItemInstance = items[item_id]
	feet_pos = floor_position(feet_pos)
	StorageService.drop_at_feet(item, feet_pos)
	carried_ids.erase(item_id)
	item_dropped.emit(item_id, feet_pos)
	item_state_changed.emit(item_id, item.state)
	return true


func place_carried(item_id: int, facility: FacilityState, slot: int) -> Dictionary:
	if item_id not in carried_ids:
		return {"ok": false, "reason": "not_carried"}
	var item: ItemInstance = items[item_id]
	var was_full: bool = facility != null and facility.total_items() >= facility.max_items()
	var result := StorageService.place_into_facility(item, facility, slot)
	if not result["ok"]:
		if result["reason"] == "slot_full":
			store_rejected.emit(facility.facility_id, REJECT_MESSAGE)
		return result
	carried_ids.erase(item_id)
	EconomyManager.v22_on_shelf_filled(item_id, was_full, facility)  # 직접 적재 집계보다 먼저 (첫 보관 판정)
	item_state_changed.emit(item_id, item.state)
	item_stored.emit(item)
	if action_source == "direct":
		_play_sfx("shelve")
		EconomyManager.v22_on_direct_store(item_id, facility.facility_id)
	return result


## V2.2 보조 배치: 바닥(INCOMING) 아이템을 선반 칸에 넣는다. 신규 집계 · 충전과 무관 (복구 · 직송 · 보조 적재용)
func floor_into(item: ItemInstance, facility: FacilityState, slot: int) -> bool:
	if item.state != ItemInstance.State.INCOMING:
		return false
	item.state = ItemInstance.State.CARRIED
	var was_full: bool = facility.total_items() >= facility.max_items()
	if StorageService.place_into_facility(item, facility, slot)["ok"]:
		EconomyManager.v22_on_shelf_filled(item.instance_id, was_full, facility)
		item_state_changed.emit(item.instance_id, item.state)
		return true
	item.state = ItemInstance.State.INCOMING
	return false


func take_out(item: ItemInstance, facility: FacilityState) -> bool:
	if not has_room() or not StorageService.take_out(item, facility):
		return false
	carried_ids.append(item.instance_id)
	item_state_changed.emit(item.instance_id, item.state)
	_check_bag_full()
	return true


## 같은 선반 안에서 다른 칸으로 옮기기 (INV-21). 칸이 가득 차면 {"ok": false, "reason": "slot_full"}
func move_stored(item: ItemInstance, facility: FacilityState, to_slot: int) -> Dictionary:
	if item.state != ItemInstance.State.STORED or item.facility_id != facility.facility_id:
		return {"ok": false, "reason": "not_stored"}
	if to_slot < 0 or to_slot >= facility.slot_count:
		return {"ok": false, "reason": "invalid_slot"}
	if to_slot == item.slot_index:
		return {"ok": false, "reason": "same_slot"}
	var check := SlotRules.check_slot(facility.slot_items[to_slot], facility.slot_limit)
	if not check["ok"]:
		return check
	facility.remove(item)
	facility.slot_items[to_slot].append(item.instance_id)
	item.slot_index = to_slot
	item_state_changed.emit(item.instance_id, item.state)
	return {"ok": true, "reason": ""}


## 선반에서 바닥으로 바로 떨어뜨리기 (운반 여유 불필요)
func drop_stored(item: ItemInstance, facility: FacilityState, feet_pos: Vector2, auto := false) -> bool:
	if not StorageService.take_out(item, facility):
		return false
	var pos := auto_drop_position(feet_pos) if auto else floor_position(feet_pos)
	StorageService.drop_at_feet(item, pos)
	item_dropped.emit(item.instance_id, pos)
	item_state_changed.emit(item.instance_id, item.state)
	return true


## 판매 처리 (들고 있거나 선반 · 바닥에 있는 아이템)
func mark_sold(item: ItemInstance, facility: FacilityState = null) -> bool:
	if item.state == ItemInstance.State.SOLD:
		return false
	if item.state == ItemInstance.State.STORED and (facility == null or not facility.remove(item)):
		return false
	carried_ids.erase(item.instance_id)
	item.state = ItemInstance.State.SOLD
	item.facility_id = ""
	item.slot_index = -1
	item_state_changed.emit(item.instance_id, item.state)
	return true
