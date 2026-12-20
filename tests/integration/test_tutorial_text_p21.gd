# PLAY-FIX-01-P21: 1단계 문구는 첫 아이템이 초록색으로 강조됐다는 것을 말한다 (반짝임 표현 없음)
extends TestBase

var tree: SceneTree


func test_step_one_text_mentions_green_highlight() -> void:
	SaveService.delete_save()
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	tree.root.add_child(room)
	await tree.process_frame
	var text: String = room._steps[0]["text"]
	expect(text.find("노란 표시로 강조된") >= 0, "step 1 says 노란 표시로 강조된 아이템")
	expect(text.find("반짝") < 0, "step 1 no longer uses 반짝이는 wording")
	expect(text.find("[color=#ffd933]") >= 0, "yellow color tag matches the hint ring color")
	room.free()
