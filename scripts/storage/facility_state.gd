# 선반 상태 (칸별 적재 목록). 적재 규칙은 SlotRules 에 위임. 무게는 없고 칸마다 개수로 센다 (INV-30)
class_name FacilityState
extends RefCounted

var facility_id: String
var slot_count: int
var slot_limit: int
# 칸마다 아이템 instance_id 목록
var slot_items: Array = []
# 칸마다 잠긴 칸에 깔릴 잡동사니 오버레이 번호 (0~5, 완전 랜덤). 판이 열려 있는 동안 고정, 저장하지 않는다
var clutter_pick: Array[int] = []


func _init(id: String, count: int, limit: int = SlotRules.SLOT_ITEM_LIMIT) -> void:
	facility_id = id
	slot_count = count
	slot_limit = limit
	for i in count:
		slot_items.append([])
		clutter_pick.append(randi() % 6)


func add_slot() -> void:
	slot_count += 1
	slot_items.append([])
	clutter_pick.append(randi() % 6)


## 칸 k 의 잠긴 칸 오버레이 번호 (없으면 그 자리에서 랜덤으로 정해 둔다)
func clutter_of(slot: int) -> int:
	while clutter_pick.size() <= slot:
		clutter_pick.append(randi() % 6)
	return clutter_pick[slot]


func total_items() -> int:
	var sum := 0
	for ids in slot_items:
		sum += ids.size()
	return sum


func max_items() -> int:
	return SlotRules.facility_max(slot_count, slot_limit)


## 칸에 적재. 성공 시 {"ok": true}, 실패 시 사유 반환 (slot_full 등)
func store(slot_index: int, item: ItemInstance) -> Dictionary:
	if slot_index < 0 or slot_index >= slot_count:
		return {"ok": false, "reason": "invalid_slot"}
	if item.state == ItemInstance.State.STORED:
		return {"ok": false, "reason": "already_stored"}
	var check := SlotRules.check_slot(slot_items[slot_index], slot_limit)
	if not check["ok"]:
		return check
	slot_items[slot_index].append(item.instance_id)
	return {"ok": true, "reason": ""}


## 꺼내기 (BR-U1-13)
func remove(item: ItemInstance) -> bool:
	if item.facility_id != facility_id or item.slot_index < 0:
		return false
	var idx := item.slot_index
	var pos: int = slot_items[idx].find(item.instance_id)
	if pos < 0:
		return false
	slot_items[idx].remove_at(pos)
	return true
