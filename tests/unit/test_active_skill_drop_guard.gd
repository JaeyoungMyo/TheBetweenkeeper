# P05-02: 액티브 스킬 HUD 판 위로는 아이템이 떨어지지 않는다 (낙하 금지 영역 = ActiveSkillBar.drop_guard_rect)
extends TestBase


func _im():
	return Engine.get_main_loop().root.get_node("ItemManager")


func test_drop_guard_moves_items_off_the_hud() -> void:
	var im = _im()
	var saved_bounds: Rect2 = im.floor_bounds
	var saved_blocked: Array = im.floor_blocked
	im.floor_bounds = Rect2(24, 24, 1232, 600)
	var guard: Rect2 = ActiveSkillBar.drop_guard_rect()
	im.floor_blocked = [guard]
	# 판 한가운데에 떨어뜨리면 판 밖 가장 가까운 칸으로 옮겨진다 (아이템 외곽이 판에 닿지 않는다)
	var p: Vector2 = im.floor_position(guard.get_center())
	expect(not guard.has_point(p), "drop at HUD centre is moved off the HUD guard: %s" % p)
	# 판 밖 위치는 그대로 둔다
	var q: Vector2 = im.floor_position(Vector2(300, 300))
	expect(q == Vector2(300, 300), "drop outside the guard is unchanged: %s" % q)
	im.floor_bounds = saved_bounds
	im.floor_blocked = saved_blocked


func test_drop_guard_covers_the_full_five_slot_group() -> void:
	# 해금 상태와 무관하게 최대 5종 (대시 + 마법 4종) 판 전체를 막는다
	# 영역은 월드 좌표라서 화면 좌표의 칸 위치와 비교할 때는 화면으로 바꾼다 (PLAY-FIX-14)
	var world: Rect2 = ActiveSkillBar.drop_guard_rect()
	var zoom := WorldView.zoom()
	var guard := Rect2(WorldView.to_screen(world.position, zoom), world.size * zoom)
	var right := ActiveSkillBar.RIGHT_BOTTOM
	var left_edge := right.x - (4 * ActiveSkillBar.SLOT.x + 3 * ActiveSkillBar.GAP)
	expect(guard.position.x < left_edge and guard.end.x > right.x, "guard spans the magic group: %s" % guard)
	expect(guard.position.y < right.y - 2 * ActiveSkillBar.SLOT.y - ActiveSkillBar.ROW_GAP, "guard covers the magic row and the dash row above it: %s" % guard)
