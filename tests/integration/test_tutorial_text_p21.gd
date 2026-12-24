# PLAY-FIX-01-P21 · PLAY-FIX-08-P03: 1단계 문구는 초록 강조를 말하지 않는다 (강조는 TUT-V3-01-P05-R02 로 제거됨)
extends TestBase

var tree: SceneTree


func test_step_one_text_does_not_mention_removed_green_highlight() -> void:
	SaveService.delete_save()
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	tree.root.add_child(room)
	await tree.process_frame
	var text: String = room._steps[0]["text"]
	expect(text.find("초록") < 0 and text.find("강조") < 0, "step 1 does not promise a highlight that is off (P03)")
	expect(text.find("반짝") < 0, "step 1 no longer uses 반짝이는 wording")
	expect(text.find("[color=#4dff59]") < 0, "no green color tag in step 1 text")
	room.free()
