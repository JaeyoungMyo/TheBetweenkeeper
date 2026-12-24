# 줍기 · 적재 · 드롭 규칙 (StorageService). FD-U1-4, FD-U1-5, FD-U1-6
class_name StorageService
extends RefCounted

const PICKUP_RANGE := 24.0

## 줍기 범위 = 기본 x (1 + 스킬 비율 + 줍기 범위 증강 비율). 스킬 최대 +100%, 증강 노말 +50% · 레어 +100% (각 한 번씩)
## 스킬 + 증강 합산부의 줍기 범위 배율 상한 (기본값 대비 3.3배, 명세 3). 현행 기본은 24px 이라 상한은 79.2px
const PICKUP_MAX_MUL := 3.3


## 스킬 + 증강 배율 (상한 적용 전). 상한 판정과 증강 검사가 같이 쓴다
static func pickup_multiplier() -> float:
	return 1.0 + MetaService.pickup_bonus() + EconomyManager.augment_bonus("pickup_range") + EconomyManager.augment_bonus("pickup_range_rare") + EconomyManager.v22_pickup_bonus()


## 모든 증가분은 기본 1배에 더한다 (곱하지 않는다). 3.3배 상한은 스킬 + 증강 합산부에만 걸리고 주문서 · A03 · C04 는 그 위에 더한다
## item_mul: 이 물건에만 걸리는 배율 (C04, 없으면 1)
static func pickup_range(item_mul: float = 1.0) -> float:
	return PICKUP_RANGE * (minf(pickup_multiplier(), PICKUP_MAX_MUL) + (MagicService.pickup_mul() - 1.0) + (EconomyManager.v22_pickup_mul() - 1.0) + (item_mul - 1.0))


const HOVER_RANGE := 64.0
const SHELF_RANGE := 48.0


## item_mul: 호출 쪽이 이미 정한 이 물건의 줍기 배율 (M06 처럼 행동 맥락이 바뀌는 곳). 0 이하면 현재 action_source 로 정한다
static func can_pick_up(item: ItemInstance, player_pos: Vector2, has_room: bool, item_mul: float = 0.0) -> bool:
	if not has_room:
		return false
	if item.state != ItemInstance.State.INCOMING:
		return false
	var kind_mul := item_mul
	if kind_mul <= 0.0:
		kind_mul = EconomyManager.v22_item_pick_mul(item) if ItemManager.action_source == "direct" else 1.0
	return item.world_position.distance_to(player_pos) <= pickup_range(kind_mul)


## 선반 테두리까지의 거리로 "선반 앞" 을 판정
static func near_rect(pos: Vector2, rect: Rect2, mul: float = 1.0) -> bool:
	return pos.distance_to(pos.clamp(rect.position, rect.end)) <= SHELF_RANGE * mul


static func can_hover(item: ItemInstance, player_pos: Vector2) -> bool:
	return item.state == ItemInstance.State.INCOMING and item.world_position.distance_to(player_pos) <= HOVER_RANGE


static func pick_up(item: ItemInstance, player_pos: Vector2, has_room: bool, item_mul: float = 0.0) -> bool:
	if not can_pick_up(item, player_pos, has_room, item_mul):
		return false
	item.state = ItemInstance.State.CARRIED
	return true


## 맵 드롭은 플레이어 발 아래에 놓는다 (FD-U1-6 X, BR-U1-05). 상태는 incoming.
static func drop_at_feet(item: ItemInstance, feet_pos: Vector2) -> void:
	item.state = ItemInstance.State.INCOMING
	item.world_position = feet_pos
	item.facility_id = ""
	item.slot_index = -1


## 적재 성공 시 {"ok": true}. 실패 시 들고 있는 상태를 유지하고 {"ok": false, "reason": ...} 반환.
static func place_into_facility(item: ItemInstance, facility: FacilityState, slot: int) -> Dictionary:
	if item.state != ItemInstance.State.CARRIED:
		return {"ok": false, "reason": "not_carried"}
	var result := facility.store(slot, item)
	if not result["ok"]:
		return result
	item.state = ItemInstance.State.STORED
	EconomyManager.stat_add("stored")
	EconomyManager.ending_on_store(item.instance_id)
	item.facility_id = facility.facility_id
	item.slot_index = slot
	return {"ok": true, "reason": ""}


## 선반에서 꺼내기 → carried (BR-U1-13)
## 자동 판매 준비: 선반에 있는 아이템은 칸에서 먼저 빼야 유령 id 가 칸 자리를 차지하지 않는다
static func prepare_for_sale(item: ItemInstance, facility: FacilityState) -> bool:
	if item.state == ItemInstance.State.STORED:
		return take_out(item, facility)
	return true


static func take_out(item: ItemInstance, facility: FacilityState) -> bool:
	if item.state != ItemInstance.State.STORED:
		return false
	if not facility.remove(item):
		return false
	item.state = ItemInstance.State.CARRIED
	item.facility_id = ""
	item.slot_index = -1
	return true
