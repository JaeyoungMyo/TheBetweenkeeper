# 튜토리얼 V2 단계 A (TUT-04 P1 · P2): 실습 실패는 쓰러짐 1회 (게임오버 아님), 재정비 후 재요청, 제한 시간 20/20/30, 물품 중복 생성 없음.
# 실패는 DungeonManager 의 실제 실패 처리 (_handle) 를 호출해 주입한다 (모의 신호가 아니라 엔진 로직 경로).
extends TestBase

var tree: SceneTree


func _room():
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	tree.root.add_child(room)
	return room


func test_practice_limit_is_20_20_then_30() -> void:
	expect(load("res://scripts/storage/tutorial_storage.gd").practice_limit(1) == 20.0, "first attempt 20s")
	expect(load("res://scripts/storage/tutorial_storage.gd").practice_limit(2) == 20.0, "second attempt 20s")
	expect(load("res://scripts/storage/tutorial_storage.gd").practice_limit(3) == 30.0, "third attempt 30s")
	expect(load("res://scripts/storage/tutorial_storage.gd").practice_limit(6) == 30.0, "later attempts stay 30s")


func test_practice_failure_drops_once_and_never_ends_the_game() -> void:
	SaveService.delete_save()
	var room = _room()
	await tree.process_frame
	var hits := [0]
	var collapsed := func(_c: int) -> void: hits[0] += 1
	DungeonManager.hero_collapsed.connect(collapsed)
	DungeonManager.failures.reset()
	DungeonManager._handle({"result": "failed"})
	await tree.process_frame
	expect(DungeonManager.failures.count == 1, "one failure counted (count %d)" % DungeonManager.failures.count)
	expect(hits[0] == 1, "collapse (drop) applied exactly once for one failed request (hits %d)" % hits[0])
	expect(DungeonManager.flow.state != DungeonFlow.State.GAME_OVER, "practice failure does not end the game")
	DungeonManager.hero_collapsed.disconnect(collapsed)
	room.free()
	expect(DungeonManager.failures.count == 0, "exiting the practice resets the collapse count")


func test_retry_inserts_ready_step_and_keeps_existing_potion() -> void:
	SaveService.delete_save()
	var room = _room()
	await tree.process_frame
	var im = room.get_node("/root/ItemManager")
	room._intake_first_item()  # CH00: 첫 회복약 입고 (0.8초 뒤) 를 바로 맞춘다
	room._guide_running = true
	room._steps = room._build_steps()
	var potion_before := 0
	for id in im.items:
		if im.items[id].data.item_id == "potion_hp":
			potion_before += 1
	var size_before: int = room._steps.size()
	room._step = 0
	room._insert_retry_steps()
	expect(room._steps.size() == size_before + 2, "retry inserts ready step and retry step")
	expect(room._steps[room._step].get("info", false), "ready step waits for the next button (no timer)")
	expect("다음" in room._steps[room._step]["text"], "ready text asks for the next button")
	room._step += 1
	room._steps[room._step]["enter"].call()
	var potion_after := 0
	for id in im.items:
		if im.items[id].data.item_id == "potion_hp":
			potion_after += 1
	expect(potion_after == potion_before, "retry reuses existing potion, no new set (before %d after %d)" % [potion_before, potion_after])
	room.free()
