# 튜토리얼 가이드 표정 (TUT-05-11 · 05-12 · TUT-06-R01): 8종 로딩, 이벤트 매핑, 우선순위, 반복 연출 취소, 감정 대사 단위 동기화,
# 노출 2.4초 (표시 시작부터), 긴급 대사가 낮은 대사를 버림, 종료 후 지연 대사 차단.
# 시간 경계는 실제 대기 대신 _process(delta) 로 결정적으로 진행한다 (느린 기기에서 흔들리지 않게).
extends TestBase

var tree: SceneTree
const HOLD := 2.4  # tutorial_storage.gd REACT_HOLD_SEC 와 같은 값


func _room():
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	tree.root.add_child(room)
	return room


func _settle(room) -> void:
	# 시작 연출 (G02) 과 0.8초 첫 입고 (G03) 대사를 비우고 시작한다 (결정적 상태)
	room._react_queue.clear()
	room._react_showing = false
	room._react_label.visible = false
	room._set_pose("G01")
	await tree.process_frame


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


## G01 까지 없으면 구형 그림으로 대체하지 않고 빈 경로 · null 을 돌려준다 (파일 존재 확인을 주입해 재현)
func test_no_g01_means_no_picture_and_no_old_guide() -> void:
	var none := func(_p: String) -> bool: return false
	expect(TutorialGuidePose.path_for("G02", none) == "", "no G01 -> empty path, not a legacy image")
	expect(TutorialGuidePose.path_for("G99", none) == "", "unknown pose with no G01 -> empty path")
	var only_g01 := func(p: String) -> bool: return p == TutorialGuidePose.PATHS["G01"]
	expect(TutorialGuidePose.path_for("G05", only_g01) == TutorialGuidePose.PATHS["G01"], "missing G05 -> G01 path")
	expect(TutorialGuidePose.path_for("G01", only_g01) == TutorialGuidePose.PATHS["G01"], "G01 present -> G01 path")
	expect(not TutorialGuidePose.PATHS.values().any(func(p: String) -> bool: return p.ends_with("guide.png")), "no legacy guide.png path registered")


## G01 이 없을 때 호출부가 null 텍스처를 받아도 깨지지 않는다 (표시 대상이 비어 있을 뿐)
func test_callers_accept_null_texture_without_error() -> void:
	var room = _room()
	await tree.process_frame
	room._guide_img.texture = null
	room._set_pose("G05")
	room._process(0.0)
	expect(room._guide_img != null and room._pose == "G05", "pose change with null texture does not crash")
	room._exit_tree()
	room.free()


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


## 실제 첫 입고: 움찔 표정과 대사가 한 단위로 나온다. 같은 입고는 다시 나오지 않는다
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


## 실제 첫 선반 적재 성공 (G04): 줍기만으로는 나오지 않는다. 표정과 대사는 같은 단위로 바뀐다
func test_first_store_success_shows_g04_once() -> void:
	var room = _room()
	await tree.process_frame
	room._intake_first_item()
	_settle(room)
	room._process(0.0)
	expect(room._pose != "G04", "picking up alone does not trigger G04")
	room.tutorial_items[0].state = ItemInstance.State.STORED
	room._process(0.0)
	expect(room._pose == "G04" and room._react_label.text == "오오! 재능이 있다냥!", "real first store shows G04 with its line")
	room._process(HOLD + 0.1)
	room._process(0.0)
	expect(room._pose == "G04", "G04 pose stays with its line after the store")
	room._exit_tree()
	room.free()


## 실패 한 번: 울음 표정과 울음 대사가 2.4초 동안 함께 보인다. 떨림 0.5초가 끝나도 울음 표정은 유지된다
func test_failure_cry_holds_for_full_exposure_then_switches_with_encouragement() -> void:
	var room = _room()
	await tree.process_frame
	_settle(room)
	room._spawn_potion_quest()
	room._on_quest_result({"result": "failed"})
	expect(room._pose == "G06" and room._react_label.text == "으아아악! 내 창고가아아!!", "failure shows G06 with the cry line")
	await tree.create_timer(0.6).timeout  # 떨림 (0.5초) 이 끝난 뒤
	expect(room._pose == "G06", "cry pose holds after the tremble ends")
	room._process(HOLD - 0.7)  # 노출 2.4초 안 (표시 시작부터 약 2.3초)
	expect(room._pose == "G06" and room._react_label.text == "으아아악! 내 창고가아아!!", "cry line still up before 2.4s")
	room._process(0.2)  # 노출 2.4초 경계를 넘김
	expect(room._pose == "G01", "encouragement pose switches at the line boundary")
	expect(room._react_label.text == "괜찮다냥… 처음에는 다 그런 거다냥. 다시 해보자냥!", "encouragement line switches with the pose")
	room._exit_tree()
	room.free()


## 대기 시간은 노출 시간에 넣지 않는다: 앞 대사가 끝나야 다음 대사의 2.4초가 시작한다
func test_queued_line_exposure_starts_when_it_is_displayed() -> void:
	var room = _room()
	await tree.process_frame
	_settle(room)
	room._say("첫 줄")
	room._say("둘째 줄")
	expect(room._react_label.text == "첫 줄" and room._react_queue.size() == 1, "second line waits in the queue")
	room._process(HOLD * 0.9)
	expect(room._react_label.text == "첫 줄", "first line still up at 90% of its exposure")
	room._process(HOLD * 0.2)
	expect(room._react_label.text == "둘째 줄", "second line shows when the first one ends")
	room._process(HOLD * 0.9)
	expect(room._react_label.text == "둘째 줄", "second line gets its full 2.4s from its own start")
	room._exit_tree()
	room.free()


## 긴급 · 실패 (우선순위 3) 는 대기 중인 낮은 우선순위 칭찬을 버린다 (지금 보이는 줄은 끊지 않는다)
func test_urgent_line_drops_queued_lower_lines() -> void:
	var room = _room()
	await tree.process_frame
	_settle(room)
	room._say("지금 줄")
	room._say("대기 칭찬", "", 2)
	room._say("긴급 줄", "", 3)
	expect(room._react_label.text == "지금 줄", "the line on screen is not cut short")
	var texts: Array = []
	for u in room._react_queue:
		texts.append(str(u["text"]))
	expect(texts == ["긴급 줄"], "queued lower line dropped, urgent line kept (got %s)" % str(texts))
	room._exit_tree()
	room.free()


## G05 긴급 표정 중 G04 칭찬: 칭찬은 자기 표정과 함께 나오거나, 긴급 연출이 도는 동안이면 버려진다 (표정 없이 대사만 나오지 않는다)
func test_praise_during_urgent_pose_never_shows_without_its_pose() -> void:
	var room = _room()
	await tree.process_frame
	_settle(room)
	room._say("비상이다냥!", "G05")
	room._say("오오! 재능이 있다냥!", "G04")
	expect(room._pose == "G05", "urgent pose shown")
	await tree.create_timer(0.4).timeout  # 긴급 흔들림 (0.3초) 이 끝난 뒤 (실제 시간 경과)
	room._process(HOLD + 0.1)  # 칭찬 차례
	expect(room._react_label.text == "오오! 재능이 있다냥!" and room._pose == "G04", "praise shows together with its G04 pose after the urgent line")
	room._exit_tree()
	room.free()


func test_praise_is_discarded_while_a_higher_pose_is_still_moving() -> void:
	var room = _room()
	await tree.process_frame
	_settle(room)
	room._say("비상이다냥!", "G05")
	room._say("오오! 재능이 있다냥!", "G04")
	# 프레임을 돌리지 않으면 긴급 흔들림 tween 은 아직 도는 중이다 → 칭찬은 표정 없이 나올 수 없으므로 버려진다 (결정적)
	room._process(HOLD + 0.1)
	expect(room._react_label.text != "오오! 재능이 있다냥!", "praise is not shown over a still-moving urgent pose")
	expect(room._react_queue.is_empty(), "stale praise discarded, no orphan line")
	expect(room._pose == "G05", "urgent pose is not replaced by the stale praise")
	room._exit_tree()
	room.free()


## 반복 실패: 두 번째 실패가 오면 첫 실패의 대기 격려는 버리고, 새 울음이 먼저 나온다
func test_repeated_failures_each_cry_then_encourage_without_stale_lines() -> void:
	var room = _room()
	await tree.process_frame
	_settle(room)
	room._spawn_potion_quest()
	room._on_quest_result({"result": "failed"})
	expect(room._react_label.text == "으아아악! 내 창고가아아!!", "first failure cries")
	expect(room._react_queue.size() == 1, "first encouragement waits")
	room._spawn_potion_quest()
	room._on_quest_result({"result": "failed"})
	var texts: Array = []
	for u in room._react_queue:
		texts.append(str(u["text"]))
	# 첫 실패의 대기 격려는 버려지고, 두 번째 실패의 울음 · 격려만 남는다
	expect(texts == ["으아아악! 내 창고가아아!!", "괜찮다냥… 처음에는 다 그런 거다냥. 다시 해보자냥!"], "second failure drops the stale encouragement (got %s)" % str(texts))
	room._process(HOLD + 0.1)
	expect(room._react_label.text == "으아아악! 내 창고가아아!!" and room._pose == "G06", "second cry shows its own pose")
	await tree.create_timer(0.6).timeout  # 울음 떨림 (0.5초) 이 실제로 끝난 뒤 (떨림 중이면 낮은 격려는 버려진다)
	room._process(HOLD + 0.1)
	expect(room._react_label.text == "괜찮다냥… 처음에는 다 그런 거다냥. 다시 해보자냥!" and room._pose == "G01", "then the encouragement with G01")
	room._exit_tree()
	room.free()


func test_sleep_pose_stops_when_sleep_ends() -> void:
	var room = _room()
	await tree.create_timer(1.5).timeout  # 시작 연출 (G02) 과 첫 입고 연출 (G03) 이 끝나야 낮은 우선순위의 수면 연출이 들어간다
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


## 임명 → 퇴장 인사 → 월급 농담 순서. 마지막 완료 뒤 가이드는 즉시 숨고, 뒤늦은 대사는 막힌다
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
	room._say("늦은 대사", "G05")
	expect(not room._react_label.visible, "no late reaction after the end")
	expect(room._react_queue.is_empty(), "no late reaction queued after the end")
	room._exit_tree()
	room.free()
