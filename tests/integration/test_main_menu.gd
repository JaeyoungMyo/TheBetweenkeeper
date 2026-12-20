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
	# 디버그 빌드: 전역 DebugHub 의 F1 메뉴가 메인 메뉴에서도 같은 목록으로 열린다. 방이 없어도 된다
	if not OS.is_debug_build():
		return
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	tree.root.add_child(menu)
	await tree.process_frame
	var dbg = DebugHub.menu
	expect(dbg != null and not dbg.panel.visible, "global debug menu exists and starts hidden")
	expect(get_tree_count_debug_menus() == 1, "exactly one global debug menu (no per-scene copy)")
	dbg.on_scene_changed(menu)
	expect(dbg.room == null, "main menu has no room (ability notices only)")
	var buttons: Array = dbg.panel.find_children("*", "Button", true, false)
	# 36 = 디버그 던전 추가 11 (01 게임 진행 4개 · 02 아이템 및 요청 5개 · 나머지 2개 입고 행 포함) (시간 · 자동 이벤트 · 시간 상태 · 단계 · 일반/보스/지정 입고 행 (OptionButton 포함) · 긴급 · 성공 · 실패) · 01 게임 진행 4 · 02 아이템 6 · 03 성장 4 · 04 도감 2 · 05 엔딩 8 (T00 비활성) · 06 초기화 1
	expect(buttons.size() == 36, "36 buttons in the unified menu (%d)" % buttons.size())
	menu.free()


func get_tree_count_debug_menus() -> int:
	var n := 0
	for c in tree.root.get_children():
		n += c.find_children("*", "DebugMenu", true, false).size()
	return n


func _under_debug(n: Node) -> bool:
	var p := n.get_parent()
	while p != null:
		if p.name == "DebugMenu":
			return true
		p = p.get_parent()
	return false
