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


## 진행 바 배경 그림 경로 (던전 10 이후는 10번 그림)
static func bar_background_path(no: int) -> String:
	return "res://art/dungeon_bar/bg_dungeon_%02d.png" % clampi(no, 1, 10)


## 던전 이름 (예: "마을 앞"). 설정의 name 을 쓴다
static func name_for(no: int) -> String:
	return str(get_config(no).get("name", "던전 %d" % no))


## 던전별 입고 아이템 목록 (누적, 앞에서부터 입고 풀). 없으면 빈 배열
static func items_for(no: int) -> Array:
	var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ITEMS_PATH))
	var list: Array = table["dungeons"]
	if list.is_empty():
		return []
	var entry: Dictionary = list[clampi(no - 1, 0, list.size() - 1)]
	return entry["items"]


## BR-U3-18: 퀘스트 총 수량 Q 는 2~10, 줄 수 1~3, 던전 번호에 따라 비감소
static func is_valid(entries: Array) -> bool:
	var prev_q := 0
	for e: Dictionary in entries:
		var q := int(e["quest_quantity"])
		if q < 2 or q > 20 or q < prev_q:
			return false
		if int(e["line_max"]) < 1 or int(e["line_max"]) > 3:
			return false
		prev_q = q
	return true
