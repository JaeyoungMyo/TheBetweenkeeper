# 메인 메뉴: 새 게임 · 이어하기 · 튜토리얼 세 버튼, 저장이 없으면 이어하기는 비활성
extends TestBase

var tree: SceneTree


func test_main_menu_has_six_options_and_continue_depends_on_save() -> void:
	SaveService.delete_save()
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	tree.root.add_child(menu)
	await tree.process_frame
	var texts := []
	var cont: Button = null
	for n in menu.find_children("*", "Button", true, false):
		texts.append(n.text)
		if n.text == "이어하기":
			cont = n
	var has_tutorial := texts.any(func(t: String) -> bool: return t.begins_with("튜토리얼"))
	expect(texts.has("새 게임") and has_tutorial and cont != null and texts.has("게임 종료"), "options incl. quit: %s" % str(texts))
	# AC-28-1: 도감은 TODO 로 숨겨서 5개 (스킬 포함)
	expect(texts.any(func(t: String) -> bool: return t.begins_with("스킬")) and not texts.has("도감") and texts.has("설정") and texts.size() == 6, "six options (도감 hidden, 설정 added): %s" % str(texts))
	expect(cont != null and cont.disabled, "continue disabled without a save")
	SaveService.save_point("dungeon_clear")
	menu.free()
	var menu2 = load("res://scenes/main_menu.tscn").instantiate()
	tree.root.add_child(menu2)
	await tree.process_frame
	for n in menu2.find_children("*", "Button", true, false):
		if n.text == "이어하기":
			expect(not n.disabled, "continue enabled with a save")
	menu2.free()
	SaveService.delete_save()
