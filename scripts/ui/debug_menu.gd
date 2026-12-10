# F1 디버그 메뉴. 디버그 빌드에서만 동작 (배포 빌드에서는 생성하지 않음)
class_name DebugMenu
extends CanvasLayer

var room: StorageRoom
## 메인 메뉴에서 열면 true (room 이 없다)
var menu_mode := false
var panel := PanelContainer.new()
var _box := VBoxContainer.new()


func _ready() -> void:
	layer = 3
	panel.position = Vector2(230, 70)
	panel.add_child(_box)
	panel.hide()
	add_child(panel)
	if menu_mode:
		# 메인 메뉴에서 연 것: 방 (창고) 이 없으므로 판을 시작하거나 초기화하는 것만 쓴다
		_add("디버그 던전 시작 (새 판)", start_debug_dungeon)
		_add("스킬 포인트 +100 (영구)", func() -> void: get_tree().root.get_node("MetaService").bank(100, randi() + 1))
		_add("완전 초기화 (메인 메뉴로)", full_reset)
	else:
		_build_room_actions()


## 창고 (방) 안에서 쓰는 테스트 버튼
func _build_room_actions() -> void:
		_add("SP +20", func() -> void: EconomyManager.add_run_sp(20))
		_add("스킬 포인트 +100 (영구)", func() -> void: get_tree().root.get_node("MetaService").bank(100, randi() + 1))
		_add("가방 +1", func() -> void: ItemManager.upgrade_bag())
		_add("아이템 1개 생성", func() -> void: spawn(1))
		_add("아이템 10개 생성", func() -> void: spawn(10))
		_add("퀘스트 발생", func() -> void: DungeonManager.debug_spawn_quest())
		_add("바닥 아이템 모두 제거", clear_floor)
		# 디버그 던전 (새 판): SP 300, 바닥 아이템 8개로 시작한다
		_add("디버그 던전 시작 (새 판)", start_debug_dungeon)
		# 테스트 버튼 (현재 판에서)
		_add("쓰러짐 발생 (낙하 테스트)", func() -> void: DungeonManager.hero_collapsed.emit(DungeonManager.failures.count + 1))
		_add("바닥 기준 직전까지 채우기", fill_floor_to_limit)
		_add("마을 방문 열기", func() -> void: room.find_child("DungeonUi", true, false)._on_village_visit())
		# 완전 초기화: 스킬 · 환생 · 도감 · 저장 · 튜토리얼 표시를 모두 처음으로 (메인 메뉴로 돌아간다)
		_add("완전 초기화 (메인 메뉴로)", full_reset)


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("debug_menu"):
		panel.visible = not panel.visible


func _add(text: String, action: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.pressed.connect(func() -> void:
		action.call()
		if room != null:
			room.refresh())
	_box.add_child(b)


func spawn(count: int) -> void:
	for i in count:
		var id: String = room.ITEM_IDS.pick_random()
		room.add_item(load("res://data/items/%s.tres" % id), room.player.feet_position())


func clear_floor() -> void:
	for item: ItemInstance in ItemManager.items.values():
		if item.state == ItemInstance.State.INCOMING:
			ItemManager.mark_sold(item)


## 완전 초기화: 영구 진행 (포인트 · 스킬 · 환생 · 도감 · 적립), 저장, 튜토리얼 완료 표시를 모두 지우고 메인 메뉴로 간다
func full_reset() -> void:
	MetaService.reset_all()
	SaveService.delete_save()
	SaveService.clear_tutorial_done()
	DungeonManager.reset_run()
	ItemManager.reset_run()
	EconomyManager.reset_run()
	GameSession.continue_requested = false
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


## 디버그 던전: 새 판을 시작한다 (세이브를 지우고 진행 값을 처음으로)
func start_debug_dungeon() -> void:
	SaveService.delete_save()
	DungeonManager.reset_run()
	ItemManager.reset_run()
	EconomyManager.reset_run()
	GameSession.continue_requested = false
	GameSession.debug_dungeon = true
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/game/game.tscn")


## 바닥 아이템을 기준 (40 + 증강 + 스킬) 바로 아래까지 채운다 (한 개 더 생기면 게임오버)
func fill_floor_to_limit() -> void:
	var need := DungeonManager.floor_limit() - 1 - DungeonManager.floor_count()
	for i in maxi(0, need):
		var id: String = room.ITEM_IDS.pick_random()
		var item = room.add_item(load("res://data/items/%s.tres" % id), room.player.feet_position())
		item.state = ItemInstance.State.INCOMING

