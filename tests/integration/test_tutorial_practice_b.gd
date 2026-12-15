# 튜토리얼 V2 단계 B (TUT-04 P5 · 표시): 상단 목표 문구, 5초 · 10초 무진행 힌트, 일시정지 중 정지, 던전 0 표시 명칭 (내부 번호 1).
# 시간은 _update_goal_and_idle(delta) 에 직접 넘긴다 (모의 시간). 진행 판정은 실제 상태 (_state) 를 쓴다.
extends TestBase

var tree: SceneTree


func _room():
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	tree.root.add_child(room)
	return room


func test_goal_banner_shows_current_step_goal() -> void:
	SaveService.delete_save()
	var room = _room()
	await tree.process_frame
	room._guide_running = true
	room._steps = room._build_steps()
	room._step = 0
	room._update_goal_and_idle(0.0)
	expect(room._goal_label.text.begins_with("목표: "), "goal banner shows the current goal")
	expect(not ("[b]" in room._goal_label.text), "goal banner has no markup")
	expect(room._goal_label.mouse_filter == Control.MOUSE_FILTER_IGNORE, "goal banner does not block input")
	room.free()


func test_idle_pulse_at_5s_and_hint_at_10s_then_reset_on_progress() -> void:
	SaveService.delete_save()
	var room = _room()
	await tree.process_frame
	room._guide_running = true
	room._steps = room._build_steps()
	room._step = 0
	room._update_goal_and_idle(0.0)
	room._update_goal_and_idle(4.0)
	expect(not room._idle_pulsed, "no pulse before 5 seconds")
	room._update_goal_and_idle(1.5)
	expect(room._idle_pulsed, "pulse after 5 seconds without progress")
	expect(not ("힌트" in room._goal_label.text), "no hint before 10 seconds")
	room._update_goal_and_idle(5.0)
	expect(room._hint_shown and "힌트" in room._goal_label.text, "hint after 10 seconds without progress")
	room._step = 1  # 진행 (단계 전환)
	room._update_goal_and_idle(0.0)
	expect(room._idle == 0.0 and not room._hint_shown and not room._idle_pulsed, "progress resets the idle timers")
	room.free()


func test_idle_does_not_count_while_paused() -> void:
	SaveService.delete_save()
	var room = _room()
	await tree.process_frame
	room._guide_running = true
	room._steps = room._build_steps()
	room._step = 0
	room._update_goal_and_idle(0.0)
	tree.paused = true
	room._update_goal_and_idle(30.0)
	tree.paused = false
	expect(room._idle == 0.0 and not room._hint_shown, "paused time is not counted as idle")
	room.free()


func test_tutorial_shows_dungeon_zero_name_but_keeps_number_one() -> void:
	SaveService.delete_save()
	var room = _room()
	await tree.process_frame
	var ui = room.find_child("DungeonUi", true, false)
	expect(ui.tutorial_mode, "tutorial mode is on")
	expect(DungeonManager.flow.dungeon_no == 1, "internal dungeon number stays 1")
	expect(ui.TUTORIAL_TITLE.begins_with("0. "), "tutorial title shows dungeon 0")
	room.free()


func test_bread_normal_request_uses_existing_quest_path() -> void:
	# 일반 요청 (빵 1개): 기존 quest_spec 경로, 고정 줄은 빵 1개, 물품은 새로 만들지 않는다 (있으면)
	SaveService.delete_save()
	var room = _room()
	await tree.process_frame
	var im = room.get_node("/root/ItemManager")
	room._ensure_exists("bread")
	var bread_before := 0
	for id in im.items:
		if im.items[id].data.item_id == "bread":
			bread_before += 1
	room._spawn_bread_quest()
	expect(room._quest_kind == "bread", "bread request is the tutorial's current request kind")
	expect(DungeonManager.quests.quest != null, "bread request started through the existing quest path")
	var bread_after := 0
	for id in im.items:
		if im.items[id].data.item_id == "bread":
			bread_after += 1
	expect(bread_after == bread_before, "no extra bread created for the request (before %d after %d)" % [bread_before, bread_after])
	room.free()
