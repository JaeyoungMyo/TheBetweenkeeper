# 상점 규칙 (U4): 판매 가능 품목, 구매 추첨 (BR-U4-03, 07, 10)
class_name VillageRules
extends RefCounted

const PATH := "res://data/village/village.json"


static func load_config() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(PATH))


## 보관 최소치 (분류별): 마을에서 그 분류를 이만큼 남긴다 (물약 2 · 무기 1 · 방어구 1). 목록에 없는 분류는 전부 판다
static func reserve_for(config: Dictionary, item: ItemInstance) -> int:
	return int((config["sell_reserve_by_category"] as Dictionary).get(item.data.category, config["sell_reserve_default"]))


## 마을 판매 시간 (초): 그 던전에서 쌓일 아이템 수 (전투 수 x 입고 수 평균) x 아이템 하나당 초. 최소 시간 보장
static func time_limit(config: Dictionary, dungeon_no: int) -> float:
	var d := DungeonTable.get_config(dungeon_no)
	var battles := (float(d["battle_min"]) + float(d["battle_max"])) / 2.0
	var intake := (float(d["intake_min"]) + float(d["intake_max"])) / 2.0
	return maxf(float(config["sell_min_time"]), battles * intake * float(config["sell_sec_per_item"]))
