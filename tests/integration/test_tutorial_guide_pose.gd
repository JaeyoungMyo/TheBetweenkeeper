# 튜토리얼 가이드 표정 (TUT-05-11): 8종 로딩, 이벤트 매핑, 긴급 우선순위, 중복 연출 방지, 실패 후 격려, 수면 종료, 종료 정리, 정식 던전 미등장.
extends TestBase

var tree: SceneTree
const REACT_WAIT := 2.6  # 감정 대사 한 줄이 끝나는 시간 (REACT_HOLD_SEC 와 같은 크기)


func _room():
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	tree.root.add_child(room)
	return room


func test_eight_pose_textures_load_at_1408_square() -> void:
	for pose in TutorialGuidePose.PATHS:
		var tex: Texture2D = TutorialGuidePose.texture_for(pose)
		expect(tex != null, "%s loads" % pose)
		if tex != null:
			expect(tex.get_size() == Vector2(1408, 1408), "%s is 1408 square" % pose)
	expect(TutorialGuidePose.PATHS.size() == 8, "eight poses registered")


func test_missing_pose_falls_back_to_g01_without_error() -> void:
	var fallback: Texture2D = TutorialGuidePose.texture_for("G99")
	expect(fallback != null, "missing pose still returns a texture")
	expect(fallback == TutorialGuidePose.texture_for("G01"), "missing pose falls back to G01")


func test_event_to_animation_and_priority_mapping() -> void:
	expect(TutorialGuidePose.anim_of("G05") == "shake", "G05 urgent start shakes")
	expect(TutorialGuidePose.anim_of("G06") == "cry", "G06 urgent failure cries")
	expect(TutorialGuidePose.anim_of("G07") == "sleepy", "G07 sleep is sleepy")
	expect(TutorialGuidePose.priority_of("G05") > TutorialGuidePose.priority_of("G04"), "urgent beats praise")
	expect(TutorialGuidePose.priority_of("G07") < TutorialGuidePose.priority_of("G01"), "sleep is lowest")


func test_urgent_pose_blocks_lower_priority_while_running() -> void:
	var room = _room()
	await tree.process_frame
	room._set_pose("G05")
	await tree.process_frame
	room._set_pose("G02")
	expect(room._pose == "G05", "praise pose does not interrupt the urgent pose")
	room._exit_tree()
	room.free()


func test_repeated_pose_replaces_tween_without_stacking() -> void:
	var room = _room()
	await tree.process_frame
	room._set_pose("G03")
	var first: Tween = room._pose_tween
	await tree.process_frame
	room._set_pose("G03")
	expect(room._pose_tween != first, "new tween for the repeated pose")
	expect(first == null or not first.is_valid(), "old tween was killed (no stacking)")
	room._exit_tree()
	room.free()


func test_failure_cries_then_encourages_with_g01() -> void:
	var room = _room()
	await tree.create_timer(1.0).timeout  # 시작 연출 (G02) · 첫 입고 (G03) 이 끝난 뒤 실패를 낸다
	room._set_pose("G06")
	expect(room._pose == "G06", "failure shows G06 first")
	await tree.create_timer(0.9).timeout
	expect(room._pose == "G01", "after the cry the guide encourages with G01")
	room._exit_tree()
	room.free()


func test_sleep_pose_stops_when_sleep_ends() -> void:
	var room = _room()
	await tree.create_timer(1.5).timeout  # 시작 연출 (G02) 과 첫 입고 연출 (G03, 0.8초 뒤) 이 끝나야 수면 연출 (낮은 우선순위) 이 들어간다
	var flow := DungeonManager.flow
	var saved_state: int = flow.state
	room._set_pose("G07")
	flow.state = DungeonFlow.State.READY
	room._process(0.0)
	expect(room._pose == "G01", "sleepy pose ends when the sleep state is over")
	flow.state = saved_state
	room._exit_tree()
	room.free()


func test_exit_resets_position_and_kills_pose_tween() -> void:
	var room = _room()
	await tree.process_frame
	room._set_pose("G08")
	room._exit_tree()
	expect(room._guide_img.position == room._guide_base, "guide position restored on exit")
	expect(room._pose_tween == null or not room._pose_tween.is_valid(), "pose tween killed on exit")
	room.free()


func test_formal_storage_has_no_guide() -> void:
	var scene = load("res://scenes/storage/storage_room.tscn")
	if scene == null:
		expect(false, "storage_room scene loads")
		return
	var room = scene.instantiate()
	tree.root.add_child(room)
	await tree.process_frame
	expect(room.find_child("guide-character", true, false) == null, "formal storage room shows no tutorial guide")
	room.free()


## 첫 입고 (G03) 은 실제 첫 입고 때 1회 대사를 띄운다. 행동 안내 말풍선과 분리된 줄이다
func test_first_intake_shows_reaction_once() -> void:
	var room = _room()
	await tree.process_frame
	room.tutorial_items.clear()
	room._intake_first_item()
	expect(room._pose == "G03", "first intake shows G03")
	expect(room._react_label.visible and room._react_label.text == "앗! 벌써 왔다냥?!", "intake reaction line shown")
	room._intake_first_item()
	expect(room.tutorial_items.size() == 1, "intake does not repeat")
	room._exit_tree()
	room.free()


## 첫 선반 적재 성공 (G04): 줍기가 아니라 실제 적재 상태 변화에서 1회
func test_first_store_success_shows_g04_once() -> void:
	var room = _room()
	await tree.process_frame
	room._intake_first_item()
	await tree.create_timer(0.6).timeout
	room._process(0.0)
	expect(room._pose != "G04", "picking up alone does not trigger G04")
	room.tutorial_items[0].state = ItemInstance.State.STORED
	room._process(0.0)
	expect(room._pose == "G04", "real first store triggers G04")
	expect(room._react_queue.has("오오! 재능이 있다냥!") or room._react_label.text == "오오! 재능이 있다냥!", "store reaction queued or shown")
	await tree.create_timer(REACT_WAIT).timeout
	expect(room._react_label.text == "오오! 재능이 있다냥!", "store reaction line shown after the intake line")
	room._exit_tree()
	room.free()


## 긴급 실패마다 G06 (떨림) 후 G01 격려 대사. 반복 실패도 매번 같은 순서
func test_repeated_failures_each_cry_then_encourage() -> void:
	var room = _room()
	await tree.create_timer(1.0).timeout
	for i in 2:
		room._spawn_potion_quest()
		room._on_quest_result({"result": "failed"})
		expect(room._pose == "G06", "failure %d shows G06 first" % (i + 1))
		await tree.create_timer(0.7).timeout
		expect(room._pose == "G01", "failure %d then encourages with G01" % (i + 1))
		await tree.create_timer(REACT_WAIT).timeout
	room._exit_tree()
	room.free()


## 임명 → 퇴장 인사 → 월급 농담 순서. 마지막 다음 뒤 가이드가 완전히 내려간다
func test_farewell_order_then_guide_leaves() -> void:
	var room = _room()
	await tree.process_frame
	var texts: Array = []
	for st in room._steps:
		texts.append(str(st.get("text", "")))
	var a := -1
	var b := -1
	var c := -1
	for i in texts.size():
		if texts[i].find("정식 관리인") >= 0:
			a = i
		if texts[i].find("이만 가보겠다냥") >= 0:
			b = i
		if texts[i].find("월급은 없다냥") >= 0:
			c = i
	expect(a >= 0 and b > a and c > b and c == texts.size() - 1, "appointment, farewell, salary joke in order at the end")
	room._finish_tutorial()
	expect(room.completed, "tutorial completed")
	expect(not room._guide.visible, "guide leaves completely at the end")
	expect(not room._react_label.visible, "reaction line cleared at the end")
	room._finish_tutorial()  # 중복 호출 (자동 · 건너뛰기 겹침) 은 무시
	room._say("늦은 대사")
	expect(not room._react_label.visible, "no late reaction after the end")
	room._exit_tree()
	room.free()
