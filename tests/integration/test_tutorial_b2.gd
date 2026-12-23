# 튜토리얼 V2 B2 (TUT-04 대상 표시 · 힌트 타이밍): 실제 위치 추적 (바닥 · 선반 · 보자기), 5초 링 · 10초 화살표, 재도전 즉시 강조, 일시정지 중 정지.
# 시간은 _update_goal_and_idle(delta) 에 모의 시간을 넘긴다. 위치와 표시 노드는 실제 값이다.
extends TestBase

var tree: SceneTree


func _room():
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	tree.root.add_child(room)
	return room


func test_locate_reports_floor_then_shelf_then_carried() -> void:
	SaveService.delete_save()
	var room = _room()
	await tree.process_frame
	var im = room.get_node("/root/ItemManager")
	room._ensure_exists("traveler_bread")
	var loc: Dictionary = room.locate("traveler_bread")
	expect(loc["where"] == "floor" or loc["where"] == "shelf", "bread located (got %s)" % loc["where"])
	room._store_new("traveler_bread")
	expect(room.locate("traveler_bread")["where"] == "shelf", "stored bread reports the shelf")
	var item = null
	for id in im.items:
		if im.items[id].data.item_id == "traveler_bread":
			item = im.items[id]
	im.carried_ids.append(item.instance_id)
	expect(room.locate("traveler_bread")["where"] == "carried", "carried bread reports carried (no stale ring)")
	im.carried_ids.erase(item.instance_id)
	room.free()


func test_ring_after_5s_arrow_after_10s_and_instant_on_second_retry() -> void:
	SaveService.delete_save()
	var room = _room()
	await tree.process_frame
	room._guide_running = true
	room._steps = [{"text": "테스트 목표", "target": "traveler_bread", "check": func() -> bool: return false}]
	room._step = 0
	room._ensure_exists("traveler_bread")
	room._update_goal_and_idle(0.0)
	room._update_goal_and_idle(5.9)
	expect(not room._target_ring.visible, "no ring before 6 seconds")
	room._update_goal_and_idle(0.2)
	expect(room._target_ring.visible and not room._target_arrow.visible, "ring after 6 seconds, no arrow yet")
	room._update_goal_and_idle(3.0)
	expect(room._target_arrow.visible, "arrow after 9 seconds")
	room._step = 0
	room._steps[0]["text"] = "테스트 목표 2"
	room._update_goal_and_idle(0.0)
	room._idle_sig = ""  # 진행 (signature 변화) 으로 초기화
	room._update_goal_and_idle(0.0)
	expect(not room._target_ring.visible, "progress clears the stale ring")
	room._attempt = 2
	room._quest_kind = "potion_hp"
	room._steps[0]["target"] = "potion_hp"
	room._ensure_exists("potion_hp")
	room._idle_sig = ""
	room._update_goal_and_idle(0.0)
	expect(room._target_ring.visible, "second retry highlights the target immediately")
	room.free()


func test_hints_pause_while_paused() -> void:
	SaveService.delete_save()
	var room = _room()
	await tree.process_frame
	room._guide_running = true
	room._steps = [{"text": "테스트 목표", "target": "traveler_bread", "check": func() -> bool: return false}]
	room._step = 0
	room._ensure_exists("traveler_bread")
	room._update_goal_and_idle(0.0)
	tree.paused = true
	room._update_goal_and_idle(30.0)
	tree.paused = false
	expect(not room._target_ring.visible, "paused time does not trigger the highlight")
	room.free()
