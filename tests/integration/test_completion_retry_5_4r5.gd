# 멀티 엔딩 5-4-R5 단계 5 QA-06: 완료 저장 실패 후 "아무 키" 는 완료 저장만 재시도한다 (컷 이동 · 재지급 없음).
# 실제 엔딩 씬 (ending.tscn) 의 입력 처리 사용. 격리 경로만 쓴다.
extends TestBase

const DIR := "user://completion_retry_5_4r5/"


func _ending_node() -> Node:
	EndingPlayback.request = {"source": "true_clear", "id": "T00", "part": "b"}
	var scene: PackedScene = load("res://scenes/ending/ending.tscn")
	var node: Node = scene.instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(node)
	return node


func _key(code: int) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = code as Key
	ev.physical_keycode = code as Key
	ev.pressed = true
	ev.echo = false
	return ev


func test_any_key_retries_only_completion_save() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var keep_path := SaveService.path
	var keep_phase := EconomyManager.true_phase
	var keep_plan: Dictionary = EconomyManager.true_plan.duplicate(true)
	var good := DIR + "save.dat"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(good))
	EconomyManager.true_phase = TrueEnding.POST
	EconomyManager.true_plan = {}
	var node := _ending_node()
	await (Engine.get_main_loop() as SceneTree).process_frame
	node._started_ms = 0  # 진입 보호 시간 건너뛰기
	var last: int = node._cuts.size() - 1
	node._index = last
	SaveService.path = DIR + "missing_dir/save.dat"  # 완료 저장 실패 주입
	node._finish()
	expect(EconomyManager.true_phase == TrueEnding.POST, "completion failure keeps POST")

	# 아무 키 (A) 한 번: 컷은 움직이지 않고 완료 저장만 다시 시도한다 (아직 실패 경로)
	node._unhandled_input(_key(KEY_A))
	expect(node._index == last, "retry key does not move cuts")
	expect(EconomyManager.true_phase == TrueEnding.POST, "retry still failing keeps POST")

	# 저장 경로가 정상이 되면 아무 키 한 번으로 완료 저장이 끝난다
	SaveService.path = good
	node._started_ms = 0
	node._unhandled_input(_key(KEY_A))
	expect(EconomyManager.true_phase == TrueEnding.NONE, "single key press completes done save")
	expect(SaveService.peek_point() == TrueEnding.POINT_DONE, "done point persisted by key retry")

	node.queue_free()
	SaveService.path = keep_path
	EconomyManager.true_phase = keep_phase
	EconomyManager.true_plan = keep_plan
	# 완료 저장 뒤 엔딩 씬이 예약한 메인 메뉴 전환은 다음 프레임에 일어난다. 여기서 끝까지 받아 해제해야
	# 다음 테스트 중에 메뉴가 열려 키보드 포커스를 가져가지 않는다 (ITEM-ASSET-01-STEP06-P03-R01)
	var tree := Engine.get_main_loop() as SceneTree
	for i in 5:
		if tree.current_scene != null:
			break
		await tree.process_frame
	expect(tree.current_scene != null and tree.current_scene.scene_file_path == "res://scenes/main_menu.tscn", "completion returns to the main menu")
	if tree.current_scene != null:
		tree.current_scene.free()
	await tree.process_frame
	expect(tree.current_scene == null and tree.root.gui_get_focus_owner() == null, "no scene or focus left for the next test")
