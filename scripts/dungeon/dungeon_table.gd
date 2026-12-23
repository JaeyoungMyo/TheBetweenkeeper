# 던전 데이터 (DungeonTable). 값은 data/dungeons/dungeons.json (BR-U3-24). 던전 11 이후는 마지막 값을 반복한다.
class_name DungeonTable
extends RefCounted

const PATH := "res://data/dungeons/dungeons.json"
const ITEMS_PATH := "res://data/dungeons/dungeon_items.json"


static func load_all() -> Array:
	return JSON.parse_string(FileAccess.get_file_as_string(PATH))


static func get_config(no: int) -> Dictionary:
	var all := load_all()
	return all[clampi(no - 1, 0, all.size() - 1)]


## 던전 이름 (예: "마을 앞"). 설정의 name 을 쓴다
static func name_for(no: int) -> String:
	return str(get_config(no).get("name", "던전 %d" % no))


## 던전별 입고 후보 목록 (던전마다 전체 목록, 앞 던전을 누적하지 않는다). 없으면 빈 배열
static func items_for(no: int) -> Array:
	var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ITEMS_PATH))
	var list: Array = table["dungeons"]
	if list.is_empty():
		return []
	var entry: Dictionary = list[clampi(no - 1, 0, list.size() - 1)]
	return entry["items"]


## 그 던전 입고 후보가 가진 분류 목록 (긴급 요청이 없는 분류를 요구하지 않게)
static func categories_for(no: int) -> Array:
	var out: Array = []
	for id: String in items_for(no):
		var c := (load("res://data/items/%s.tres" % id) as ItemData).category
		if not out.has(c):
			out.append(c)
	return out


## BR-U3-18: 퀘스트 총 수량 Q 는 2~20, 던전 번호에 따라 비감소 (줄 수 제한은 0.12.0 에 없앴다)
static func is_valid(entries: Array) -> bool:
	var prev_q := 0
	for e: Dictionary in entries:
		var q := int(e["quest_quantity"])
		if q < 2 or q > 20 or q < prev_q:
			return false
		prev_q = q
	return true
