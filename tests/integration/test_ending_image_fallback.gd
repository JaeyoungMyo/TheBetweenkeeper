# 진엔딩 5-2 H: T00 컷 이미지가 없어도 빈 화면이 오래 남지 않고, 제목 · 정체를 드러내지 않는다 (실제 ending 씬)
extends TestBase


func test_missing_t00_images_use_fallback_without_reveal() -> void:
	EndingPlayback.request = {"id": "T00", "source": "replay", "full": true}
	var scene = load("res://scenes/ending/ending.tscn").instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(scene)
	expect(scene._cuts.size() > 0, "T00 has cuts")
	# 전반부 첫 컷: 이미지 없음 (title false) → 임시 배경 보이고 제목은 숨김
	expect(scene._cuts[0]["part"] == "a" or scene._cuts[0]["part"] == "", "first cut is part a")
	expect(scene._fallback.visible, "fallback background shown for missing image")
	expect(scene._dots.visible, "progress indicator shown")
	expect(not scene._title.visible, "no title reveal in first half")
	expect(scene._title.text == "" or scene._title.text.find("T00") == -1, "no entity name in title")
	# 파일 경로가 있어도 파일이 없으면 같은 대체 연출 (로드 오류 없이)
	scene._cuts[0]["img"] = "res://art/ending/does_not_exist.png"
	scene._show_cut(0)
	expect(scene._cut_view.texture == null, "missing file yields no texture")
	expect(scene._fallback.visible, "missing file uses fallback")
	# 후반부 제목 컷: 기존 제목 문구를 쓰되 이미지는 여전히 임시 배경
	var idx := -1
	for i in scene._cuts.size():
		if bool(scene._cuts[i].get("title", false)):
			idx = i
			break
	if idx >= 0:
		scene._show_cut(idx)
		expect(scene._fallback.visible and scene._title.visible, "titled cut shows fallback plus text")
	scene.queue_free()
