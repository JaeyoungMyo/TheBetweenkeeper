# 본 게임 씬: 새 게임 (던전 1 바로 시작) 또는 이어하기 (저장 지점에서 재개)
extends StorageRoom


func _ready() -> void:
	super()
	var ui := find_child("DungeonUi", true, false) as DungeonUi
	if GameSession.continue_requested:
		_continue_game(ui)
	else:
		SaveService.delete_save()
		ui.start_run()
		if GameSession.debug_dungeon:
			_setup_debug_dungeon()
			GameSession.debug_dungeon = false


## 디버그 던전: 테스트용 SP 300, 바닥에 아이템 8개 (정리 · 쓰러짐 · 게임오버 기준 테스트에 바로 쓴다)
func _setup_debug_dungeon() -> void:
	EconomyManager.add_run_sp(300)
	for i in 8:
		var id: String = ITEM_IDS.pick_random()
		add_item(load("res://data/items/%s.tres" % id), player.feet_position())
	show_message("디버그 던전: SP 300, 바닥 아이템 8개 (F1 메뉴에서 테스트 버튼)")


func _continue_game(ui: DungeonUi) -> void:
	var d := SaveService.load_save()
	if d.is_empty():
		# 손상된 저장은 지운다 (지우지 않으면 이어하기가 계속 살아 있다)
		SaveService.delete_save()
		show_message("저장 파일이 손상되어 새 게임으로 시작합니다")
		ui.start_run()
		return
	restore_layout(d["shelves"])
	if d["point"] == "dungeon_clear":
		ui.resume_at_village(d.get("sleep_left"))
	else:
		ui.resume_next_dungeon()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		SaveService.save_v22_sleep()
