# 상점 규칙 (U4): 판매 가능 품목, 구매 추첨 (BR-U4-03, 07, 10)
class_name VillageRules
extends RefCounted

const PATH := "res://data/village/village.json"


## 던전 번호에 맞는 보관 최소치를 넣어 돌려준다 (10 이후는 마지막 값)
static func load_config(dungeon_no: int = 1) -> Dictionary:
	var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	var rows: Array = cfg["sell_reserve_by_dungeon"]
	cfg["sell_reserve_by_category"] = rows[clampi(dungeon_no, 1, rows.size()) - 1]
	return cfg


## 화면 안내용: 남기는 분류와 개수 ("물약 2개 · 무기 1개 · 방어구 1개 는 남겨요")
static func keep_text(config: Dictionary) -> String:
	var parts := PackedStringArray()
	for cat in config["sell_reserve_by_category"]:
		var n := int(config["sell_reserve_by_category"][cat])
		if n > 0:
			parts.append("%s %d개" % [cat, n])
	return "%s 는 남겨요" % " · ".join(parts) if not parts.is_empty() else "모두 팔아요"


## 보관 최소치 (분류별, 던전마다 다름 = village.json sell_reserve_by_dungeon): 마을에서 그 분류를 이만큼 남긴다. 목록에 없는 분류는 전부 판다
static func reserve_for(config: Dictionary, item: ItemInstance) -> int:
	return int((config["sell_reserve_by_category"] as Dictionary).get(item.data.category, config["sell_reserve_default"]))


## 마을 판매 시간 (초): 그 던전에서 쌓일 아이템 수 (전투 수 x 입고 수 평균) x 아이템 하나당 초. 최소 시간 보장
static func time_limit(config: Dictionary, dungeon_no: int) -> float:
	var d := DungeonTable.get_config(dungeon_no)
	var battles := (float(d["battle_min"]) + float(d["battle_max"])) / 2.0
	var intake := (float(d["intake_min"]) + float(d["intake_max"])) / 2.0
	return maxf(float(config["sell_min_time"]), battles * intake * float(config["sell_sec_per_item"]))
