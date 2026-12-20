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
	expect(room._goal_label.text == "아이템 가까이 이동하기", "goal banner shows the confirmed S00 goal")
	expect(room._guide_label.text.length() > 0, "guide dialogue carries the step text")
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
	room._update_goal_and_idle(2.9)
	expect(room._hint_stage == 0, "no hint before 3 seconds")
	room._update_goal_and_idle(0.2)
	expect(room._hint_stage == 1, "stage 1 (guide pulse) after 3 seconds without progress")
	room._update_goal_and_idle(3.0)
	expect(room._hint_stage == 2, "stage 2 (target ring) after 6 seconds without progress")
	room._update_goal_and_idle(3.0)
	expect(room._hint_stage == 3, "stage 3 (solution arrow) after 9 seconds without progress")
	room._step = 1  # 진행 (단계 전환)
	room._update_goal_and_idle(0.0)
	expect(room._idle == 0.0 and room._hint_stage == 0, "progress resets the hint stage")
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
	expect(room._idle == 0.0 and room._hint_stage == 0, "paused time is not counted as idle")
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
