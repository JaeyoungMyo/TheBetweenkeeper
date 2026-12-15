# BAL-01-03-R01 테스트 헬퍼: 저장소 선반 상태를 만든다 (화면 전체를 띄우지 않고 StorageRoom 인스턴스의 선반 추가 함수만 쓴다).
# 호출자는 반환된 room 을 free() 하고, 전역 상태 (ItemManager.floor_blocked, EconomyManager.shelves_full) 를 되돌려야 한다.

extends RefCounted


## 빈 StorageRoom 인스턴스. 선반 자식의 _ready (state 준비) 를 위해 루트 트리에 붙인다
static func new_room():
	var room_script = load("res://scripts/storage/storage_room.gd")
	var room = room_script.new()
	Engine.get_main_loop().root.add_child(room)
	return room


## new_room 으로 만든 방을 트리에서 떼고 해제한다
static func free_room(room) -> void:
	Engine.get_main_loop().root.remove_child(room)
	room.free()


## 선반 한 개를 추가한다 (add_shelf 와 같은 경로: 칸 스킬 적용 포함). 반환: 추가된 StorageFacility
static func add_one_shelf(room) -> Node:
	room.add_shelf()
	return room.shelves[room.shelves.size() - 1]


## 전역 상태 스냅샷 (테스트 뒤 복원용)
static func snapshot_globals() -> Dictionary:
	var im = Engine.get_main_loop().root.get_node("ItemManager")
	var em = Engine.get_main_loop().root.get_node("EconomyManager")
	return {"floor_blocked": im.floor_blocked.duplicate(), "shelves_full": em.shelves_full}


static func restore_globals(snap: Dictionary) -> void:
	var im = Engine.get_main_loop().root.get_node("ItemManager")
	var em = Engine.get_main_loop().root.get_node("EconomyManager")
	im.floor_blocked = snap["floor_blocked"]
	em.shelves_full = snap["shelves_full"]
