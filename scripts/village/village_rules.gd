# 상점 규칙 (U4): 판매 가능 품목, 구매 추첨 (BR-U4-03, 07, 10)
class_name VillageRules
extends RefCounted

const PATH := "res://data/village/village.json"


## 던전 번호 (방금 끝낸 던전) 에 맞는 보관 최소치를 넣어 돌려준다 (10 이후는 마지막 값).
## 회복약은 방금 끝낸 던전의 회복약만 남긴다. 회복약 단계가 바뀌는 마을 (던전 3 · 6 뒤) 에서는 그 회복약도 남기지 않고 모두 판다 (0.12.3)
static func load_config(dungeon_no: int = 1) -> Dictionary:
	var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	var rows: Array = cfg["sell_reserve_by_dungeon"]
	cfg["sell_reserve_by_category"] = rows[clampi(dungeon_no, 1, rows.size()) - 1]
	cfg["potion"] = DungeonRules.potion_for(dungeon_no)
	cfg["potion_changes"] = DungeonRules.potion_for(dungeon_no + 1) != cfg["potion"]
	return cfg


## 판매 목록의 묶음 이름: 회복약은 단계마다 아이템 이름 ("회복약 (소)" · "(중)" · "(대)") 으로 따로 (0.12.3), 나머지는 분류
static func sell_key(_config: Dictionary, item: ItemInstance) -> String:
	if item.data.category == "물약":
		return item.data.display_name
	return item.data.category


## 화면 안내용: 남기는 것과 개수 ("회복약 (소) 2개 · 무기 1개 · 방어구 1개 는 남겨요")
static func keep_text(config: Dictionary) -> String:
	var parts := PackedStringArray()
	for cat in config["sell_reserve_by_category"]:
		var n := int(config["sell_reserve_by_category"][cat])
		if cat == "물약" and config.get("potion_changes", false):
			continue
		if n > 0:
			var label: String = cat
			if cat == "물약":
				label = (load("res://data/items/%s.tres" % str(config["potion"])) as ItemData).display_name
			parts.append("%s %d개" % [label, n])
	return "%s 는 남겨요" % " · ".join(parts) if not parts.is_empty() else "모두 팔아요"


## 보관 최소치 (분류별, 던전마다 다름 = village.json sell_reserve_by_dungeon): 마을에서 그 분류를 이만큼 남긴다. 목록에 없는 분류는 전부 판다
static func reserve_for(config: Dictionary, item: ItemInstance) -> int:
	if item.data.category == "물약" and (config.get("potion_changes", false) or String(item.data.item_id) != str(config["potion"])):
		return 0  # 지난 단계 회복약, 그리고 단계가 바뀌는 마을에서는 모든 회복약을 남기지 않는다
	return int((config["sell_reserve_by_category"] as Dictionary).get(item.data.category, config["sell_reserve_default"]))


## 마을 판매 시간 (초): 그 던전에서 쌓일 아이템 수 (전투 수 x 입고 수 평균) x 아이템 하나당 초. 최소 시간 보장
static func time_limit(config: Dictionary, dungeon_no: int) -> float:
	var d := DungeonTable.get_config(dungeon_no)
	var battles := (float(d["battle_min"]) + float(d["battle_max"])) / 2.0
	var intake := (float(d["intake_min"]) + float(d["intake_max"])) / 2.0
	return maxf(float(config["sell_min_time"]), battles * intake * float(config["sell_sec_per_item"]))
