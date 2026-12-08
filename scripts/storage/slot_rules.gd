# 칸 · 시설 적재 규칙 (순수 로직). 무게는 없다: 칸마다 아이템 종류와 상관없이 6개까지 (INV-30)
class_name SlotRules
extends RefCounted

const SLOT_ITEM_LIMIT := 6


## 칸 적재 결과: {"ok": bool, "reason": String}. slot_items 는 그 칸의 아이템 id 목록
static func check_slot(slot_items: Array, limit: int = SLOT_ITEM_LIMIT) -> Dictionary:
	if slot_items.size() >= limit:
		return {"ok": false, "reason": "slot_full"}
	return {"ok": true, "reason": ""}


static func facility_max(slot_count: int, slot_limit: int = SLOT_ITEM_LIMIT) -> int:
	return slot_count * slot_limit
