# PLAY-FIX-01-P21 (TUT-V3-01 승인 갱신): 1단계 문구는 노란 표시 아이템으로 안내하고, 3·6·9초 힌트 문구를 가진다
extends TestBase

var tree: SceneTree


func test_step_one_text_mentions_yellow_highlight() -> void:
	SaveService.delete_save()
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	tree.root.add_child(room)
	await tree.process_frame
	var text: String = room._steps[0]["text"]
	expect(text.find("바닥에 떨어진") >= 0 and text.find("WASD") >= 0 and text.find("방향키") >= 0, "step 1 first guidance (지시서 §1) with WASD and arrow keys")
	expect(text.find("반짝") < 0, "step 1 no longer uses 반짝이는 wording")
	# P04: 힌트 발동 전 본문에는 노란 표시를 언급하지 않는다. 노란 언급은 6초 힌트 (hints) 에만 둔다
	expect(text.find("노란") < 0 and text.find("#ffd933") < 0, "P04: step 1 body does not mention yellow before the hint")
	expect(str(room._steps[0]["hints"][1]).find("[color=#ffd933]") >= 0, "P04: yellow wording lives in the 6s hint, matching the ring color")
	room.free()


func test_first_two_steps_have_three_stage_hints() -> void:
	SaveService.delete_save()
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	tree.root.add_child(room)
	await tree.process_frame
	for k in [0, 1]:
		var hints: Array = room._steps[k].get("hints", [])
		expect(hints.size() == 3, "step %d has 3 stage hints (3/6/9 s)" % (k + 1))
	room.free()
