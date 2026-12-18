# 메인 메뉴: 새 게임 · 이어하기 · 튜토리얼 세 버튼, 저장이 없으면 이어하기는 비활성
extends TestBase

var tree: SceneTree


func test_main_menu_has_options_and_continue_depends_on_save() -> void:
	SaveService.delete_save()
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	tree.root.add_child(menu)
	await tree.process_frame
	var texts := []
	var cont: Button = null
	for n in menu.find_children("*", "Button", true, false):
		if _under_debug(n):
			continue  # F1 디버그 패널의 버튼은 메인 메뉴 목록이 아니다
		texts.append(n.text)
		if n.text == "이어하기":
			cont = n
	var has_tutorial := texts.any(func(t: String) -> bool: return t.begins_with("튜토리얼"))
	expect(texts.has("새 게임") and has_tutorial and cont != null and texts.has("게임 종료"), "options incl. quit: %s" % str(texts))
	# AC-28-1: 도감을 다시 열어 7개 (스킬 · 도감 · 설정 포함, 0.5.0)
	expect(texts.any(func(t: String) -> bool: return t.begins_with("스킬")) and texts.has("도감") and texts.has("설정") and texts.size() == 7, "seven options (no debug button; F1 opens debug in debug builds) (도감 back, 설정): %s" % str(texts))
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


func test_debug_menu_opens_from_main_menu() -> void:
	# 디버그 빌드: F1 으로 메인 메뉴에서도 디버그 메뉴 (판 시작 · 초기화) 를 연다. 방이 없어도 된다. 버튼은 없다
	if not OS.is_debug_build():
		return
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	tree.root.add_child(menu)
	await tree.process_frame
	var dbg = menu.get_node("DebugMenu")
	expect(not dbg.panel.visible, "debug panel starts hidden")
	dbg.panel.show()
	expect(dbg.panel.visible and dbg.menu_mode, "debug menu opens in main menu (F1 toggles the same panel)")
	# END-01-03: 엔딩 모두 해금 (임시) 버튼 1개 추가에 따라 5개. 그 밖의 버튼 추가는 허용하지 않는다
	# 엔딩 검수 버튼 8개 (G00 · N00 · H01~H05 · T00 비활성) 가 추가되어 메뉴 안 버튼은 13개. 그 밖의 버튼 추가는 허용하지 않는다
	var buttons := 0
	for c in dbg._box.get_children():
		if c is Button:
			buttons += 1
	expect(buttons == 13, "menu-safe actions (디버그 던전 · SP · 도감 · 엔딩 모두 해금 · 엔딩 검수 8 · 완전 초기화) (%d)" % buttons)
	menu.free()


func _under_debug(n: Node) -> bool:
	var p := n.get_parent()
	while p != null:
		if p.name == "DebugMenu":
			return true
		p = p.get_parent()
	return false
