# 본 게임 씬: 새 게임 (던전 1 바로 시작) 또는 이어하기 (저장 지점에서 재개)
extends StorageRoom


func _ready() -> void:
	super()
	var ui := find_child("DungeonUi", true, false) as DungeonUi
	if GameSession.continue_requested:
		_continue_game(ui)
	else:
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
		# 읽지 못한 저장은 지우거나 새 판으로 덮어쓰지 않는다 (SafeStore 가 원본을 보존). 메인 메뉴로 돌아가 안내한다
		if SaveService.last_status == SafeStore.Status.UNSUPPORTED:
			SaveService.notice = tr("이 버전에서 열 수 없는 저장 파일입니다. 파일은 지우지 않았습니다. 새 게임을 시작하면 원본을 별도로 보존한 뒤 진행합니다")
		else:
			SaveService.notice = tr("저장 파일을 읽을 수 없어 보존했습니다. 이어하기로 복구를 시도하거나 새 게임을 선택하세요")
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
		return
	restore_layout(d["shelves"])
	if d["point"] == "ending_choice":
		# 클리어 뒤 정산 전 저장 (구버전 선택 대기 포함): 전투 · 입고 · 증강을 다시 돌리지 않고 정산부터 잇는다
		ui.resume_ending_choice()
	elif d["point"] == "dungeon_clear":
		ui.resume_at_village(d.get("sleep_left"))
	elif TrueEnding.resume_kind(str(d["point"])) == "intro":
		# 진엔딩 전반부 중 저장: CUT01 부터 다시 재생 (반복 허용, 정산 없음)
		ui.resume_true_intro()
	elif TrueEnding.resume_kind(str(d["point"])) == "confirmed":
		# 확정 저장 뒤 정산 중에 끊김: 같은 고정 계획으로 정산을 이어서 한다 (재계산 · 배달구 재진입 없음)
		ui.resume_true_confirmed()
	elif TrueEnding.resume_kind(str(d["point"])) == "post":
		# END-QA-06: 정산은 끝났고 후반부를 아직 안 봤다: 정산 없이 후반부부터
		ui.resume_true_post()
	elif TrueEnding.resume_kind(str(d["point"])) == "done":
		# 진엔딩 정산이 끝난 판: 이어할 판이 없다. 메인 메뉴로
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	elif TrueEnding.resume_kind(str(d["point"])) == "request":
		# 마지막 요청 중 저장: 판 상태를 그대로 두고 요청 모드로 직접 복귀 (일반 진행 재개 금지)
		ui.resume_true_request()
	else:
		ui.resume_next_dungeon()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		SaveService.save_v22_sleep()
