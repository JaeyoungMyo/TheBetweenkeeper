# 상점 규칙 (U4): 판매 가능 품목, 구매 추첨 (BR-U4-03, 07, 10)
class_name VillageRules
extends RefCounted

const PATH := "res://data/village/village.json"


static func load_config() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(PATH))


## 판매 가능한 아이템인지: 이 종류가 아직 남은 개수가 보관 최소치(reserve)보다 많을 때만 판다
## 최소치는 분류별 (물약 · 주문서 2개, 나머지 1개). 긴급 요청에 쓸 아이템이 항상 남게 한다
static func reserve_for(config: Dictionary, item: ItemInstance) -> int:
	return int((config["sell_reserve_by_category"] as Dictionary).get(item.data.category, config["sell_reserve_default"]))


## 마을 판매 시간 (초): 그 던전에서 쌓일 아이템 수 (전투 수 x 입고 수 평균) x 아이템 하나당 초. 최소 시간 보장
static func time_limit(config: Dictionary, dungeon_no: int) -> float:
	var d := DungeonTable.get_config(dungeon_no)
	var battles := (float(d["battle_min"]) + float(d["battle_max"])) / 2.0
	var intake := (float(d["intake_min"]) + float(d["intake_max"])) / 2.0
	return maxf(float(config["sell_min_time"]), battles * intake * float(config["sell_sec_per_item"]))
