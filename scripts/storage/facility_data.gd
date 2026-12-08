# 시설 정의 (FacilityData). 칸당 아이템 6개 (INV-30, 무게 없음)
class_name FacilityData
extends Resource

@export var facility_id: String = ""
@export var display_name: String = ""
@export var slot_count: int = 3
@export var slot_item_limit: int = SlotRules.SLOT_ITEM_LIMIT


func max_items() -> int:
	return SlotRules.facility_max(slot_count, slot_item_limit)
