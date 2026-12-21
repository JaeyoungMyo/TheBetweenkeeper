# 진엔딩 5-2 H: T00 컷 이미지가 있으면 실제 원화를 보여 주고 제목 · 정체를 드러내지 않는다 (실제 ending 씬).
# 파일이 없는 경우에는 기존 대체 연출 (빈 화면 방지) 을 유지한다.
extends TestBase


func test_t00_cuts_show_real_art_without_reveal() -> void:
	EndingPlayback.request = {"id": "T00", "source": "replay", "full": true}
	var scene = load("res://scenes/ending/ending.tscn").instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(scene)
	expect(scene._cuts.size() > 0, "T00 has cuts")
	# 전반부 첫 컷: 실제 원화 연결 → 대체 화면 숨김, 제목 숨김
	expect(scene._cuts[0]["part"] == "a" or scene._cuts[0]["part"] == "", "first cut is part a")
	scene._show_cut(0)
	expect(scene._cut_view.texture != null, "first T00 cut shows real art")
	expect(not scene._fallback.visible, "no fallback when art exists")
	expect(not scene._title.visible, "no title reveal in first half")
	expect(scene._title.text == "" or scene._title.text.find("T00") == -1, "no entity name in title")
	# 파일 경로가 있어도 파일이 없으면 같은 대체 연출 (로드 오류 없이)
	scene._cuts[0]["img"] = "res://assets/art/illustrations/ending/does_not_exist.png"
	scene._show_cut(0)
	expect(scene._cut_view.texture == null, "missing file yields no texture")
	expect(scene._fallback.visible, "missing file uses fallback")
	scene.queue_free()
