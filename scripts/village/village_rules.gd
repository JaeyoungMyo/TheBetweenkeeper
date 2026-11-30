# 상점 규칙 (U4): 판매 가능 품목, 구매 추첨 (BR-U4-03, 07, 10)
class_name VillageRules
extends RefCounted

const PATH := "res://data/village/village.json"


static func load_config() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(PATH))


## 판매 가능한 아이템인지 (제외 카테고리 아님)
static func is_sellable(config: Dictionary, item: ItemInstance) -> bool:
	return not (config["sell_excluded_categories"] as Array).has(item.data.category)


## 마을 판매 시간 (초): 던전이 깊어질수록 줄어든다 (기본 90, 던전마다 -6, 최소 30)
static func time_limit(config: Dictionary, dungeon_no: int) -> float:
	return maxf(float(config["sell_time_min"]), float(config["sell_time_base"]) - float(config["sell_time_step"]) * (dungeon_no - 1))
