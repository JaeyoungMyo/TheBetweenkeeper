# MAP-LAYOUT-01 STEP 04-R01 · STEP 05 · R03: 월드 · 화면 좌표 변환 및 배율 의존 D안 좌표 (기본 135%)
extends TestBase


func test_d_layout_is_the_default() -> void:
	expect(WorldView.d_layout(), "D layout is the default")
	expect(WorldView.zoom() == 1.35, "zoom is 1.35")
	expect(WorldView.room().size.is_equal_approx(Vector2(1232, 488) / 1.35), "room is map area / zoom: %s" % WorldView.room().size)
	expect(WorldView.shelf_positions().size() == 6, "six shelf slots")


func test_layout_keeps_its_screen_position_across_zooms() -> void:
	# 배율이 바뀌어도 선반 · 포탈 · 플레이어는 화면상 150% 산정 자리에 그대로 있다
	var z := WorldView.zoom()
	var ref := WorldView.REF_ZOOM
	# 포탈은 75% 로 줄이며 중심을 유지한다 (0.24.4)
	var portal := WorldView.to_screen(WorldView.delivery_zone().get_center(), z)
	var ref_center := WorldView.MAP_SCREEN.position + WorldView.delivery_d().get_center() * ref
	expect(portal.is_equal_approx(ref_center), "portal screen center fixed: %s" % portal)
	var player := WorldView.to_screen(WorldView.player_start(), z)
	expect(player.is_equal_approx(WorldView.MAP_SCREEN.position + WorldView.D_PLAYER * ref), "player screen pos fixed: %s" % player)
	for i in WorldView.shelf_positions().size():
		var sh := WorldView.to_screen(WorldView.shelf_positions()[i], z)
		expect(sh.is_equal_approx(WorldView.MAP_SCREEN.position + WorldView.D_SHELVES[i] * ref), "shelf %d screen pos fixed: %s" % [i, sh])
	expect(WorldView.D_DELIVERY.size == Vector2(120, 120), "reference portal size is 120 at 1.5")


func test_portal_is_horizontally_centered_on_screen() -> void:
	var c := WorldView.to_screen(WorldView.delivery_zone().get_center(), WorldView.zoom())
	expect(absf(c.x - 640.0) < 0.01, "portal center x is the screen center: %s" % c.x)
	expect(delivery_screen_size_ok(), "portal screen size is 135 (120 x 75%) at any zoom")


func delivery_screen_size_ok() -> bool:
	var s := WorldView.delivery_zone().size * WorldView.zoom()
	return absf(s.x - 135.0) < 0.01 and absf(s.y - 135.0) < 0.01


func test_floor_bottom_matches_collision_bottom() -> void:
	# STEP05-R02: 바닥 표시 하단 = 충돌 경계 하단 (이동 불가 띠 없음)
	var f := WorldView.floor_area()
	expect(absf(f.end.y - WorldView.room().end.y) < 0.001, "floor bottom equals room bottom: %s vs %s" % [f.end.y, WorldView.room().end.y])
	expect(absf(WorldView.to_screen(f.end, WorldView.zoom()).y - 536.0) < 0.01, "floor bottom is at screen y 536")
	expect(f.position == WorldView.storage_area().position, "floor keeps the storage top-left")


func test_wall_thickness_is_constant_on_screen() -> void:
	expect(absf(WorldView.wall_t() * WorldView.zoom() - 30.0) < 0.01, "wall is 30 px on screen at any zoom")


func test_classic_reference_values_are_kept() -> void:
	expect(WorldView.CLASSIC_ROOM == Rect2(24, 24, 1232, 600), "classic room kept for reference")
	expect(WorldView.CLASSIC_DELIVERY == Rect2(580, 470, 120, 120), "classic portal kept for reference")


func test_logical_size_for_zoom() -> void:
	var s := WorldView.logical_size(1.35)
	expect(absf(s.x - 912.593) < 0.01 and absf(s.y - 361.481) < 0.01, "135%% world is about 912 x 361: %s" % s)
	var s150 := WorldView.logical_size(1.5)
	expect(absf(s150.x - 821.333) < 0.01 and absf(s150.y - 325.333) < 0.01, "150%% world is about 821 x 325: %s" % s150)


func test_round_trip_is_exact_for_each_zoom() -> void:
	var pts := [Vector2(0, 0), Vector2(410.7, 104.0), Vector2(821.3, 400.0), Vector2(7.5, 333.25)]
	for z in [1.0, 1.25, 1.35, 1.5]:
		for p: Vector2 in pts:
			var back := WorldView.to_world(WorldView.to_screen(p, z), z)
			expect(back.distance_to(p) < 0.001, "round trip zoom %s: %s -> %s" % [z, p, back])


func test_world_corners_map_onto_the_screen_map_area() -> void:
	var z := WorldView.zoom()
	expect(WorldView.to_screen(Vector2.ZERO, z) == WorldView.MAP_SCREEN.position, "world origin lands on map top-left")
	var far := WorldView.to_screen(WorldView.logical_size(z), z)
	expect(far.distance_to(WorldView.MAP_SCREEN.end) < 0.001, "world far corner lands on map bottom-right: %s" % far)


func test_d_layout_pieces_fit_inside_the_trial_world() -> void:
	var world := WorldView.room()
	# PLAY-FIX-03-P01: 선반은 시각 창고 영역 (화면 y 0 까지) 안에 있으면 된다. 충돌 방 경계 (맵 윗변 48px) 는 선반 기준이 아니다
	var visual := WorldView.storage_area()
	for c: Vector2 in WorldView.shelf_positions():
		var body := Rect2(c.x - 48 * WorldView.k(), c.y - 43 * WorldView.k(), 96 * WorldView.k(), 85 * WorldView.k())
		expect(visual.encloses(body), "shelf body inside visual storage area: %s" % body)
		expect(not body.intersects(WorldView.delivery_zone()), "shelf does not overlap portal: %s" % body)
	expect(world.encloses(WorldView.delivery_zone()), "portal inside world")
	for r: Rect2 in WorldView.intake_areas():
		for c: Vector2 in WorldView.shelf_positions():
			var body := Rect2(c.x - 48 * WorldView.k(), c.y - 43 * WorldView.k(), 96 * WorldView.k(), 85 * WorldView.k())
			expect(not body.intersects(r), "intake area keeps clear of shelf: %s" % r)
		expect(world.encloses(r), "intake area inside world: %s" % r)
		expect(not r.intersects(WorldView.delivery_zone()), "intake area keeps clear of portal: %s" % r)


func test_zone_floor_matches_judgment_rect_for_closed_and_open() -> void:
	# D-01 (MAP-LAYOUT-01-R04): 닫힘 그림 (220px, 불투명 전체) 은 판정 사각형과 정확히 같아야 한다
	var closed := WorldView.zone_floor_rect(Vector2(220, 220))
	expect(closed.is_equal_approx(WorldView.delivery_zone()), "closed rug equals judgment rect: %s vs %s" % [closed, WorldView.delivery_zone()])
	var screen := closed.size * WorldView.zoom()
	expect(absf(screen.x - 135.0) < 0.01 and absf(screen.y - 135.0) < 0.01, "closed rug is 135 px on screen: %s" % screen)
	# 열림 그림은 같은 축척 (중심 동일, 조금 큼)
	var open := WorldView.zone_floor_rect(Vector2(275, 276))
	expect(open.get_center().distance_to(closed.get_center()) < 0.01, "open rug shares the judgment center")
	expect(open.size.x > closed.size.x, "open rug is slightly larger than the judgment rect")


func test_top_limit_keeps_the_head_inside_the_window() -> void:
	# MAP-LAYOUT-01-R04-R01: 원점이 상단 한계에 있을 때 머리 최상단이 화면 y 0 에 닿는다 (그 위로 넘지 않음)
	var z := WorldView.zoom()
	var origin_y := WorldView.player_top_y()
	var head_screen := WorldView.to_screen(Vector2(0, origin_y + WorldView.HEAD_TOP_LOCAL), z).y
	expect(absf(head_screen) < 0.01, "head top at the window top at the limit: %s" % head_screen)
	expect(absf(origin_y - 23.78) < 0.01, "top limit origin y is 23.78 at 135%%: %s" % origin_y)


func test_wall_bottom_is_one_collision_half_above_the_limit() -> void:
	expect(absf(WorldView.wall_bottom_y() + WorldView.PLAYER_HALF - WorldView.player_top_y()) < 0.001, "player top edge rests on the wall bottom")


func test_play_floor_starts_at_the_top_limit() -> void:
	var pf := WorldView.play_floor()
	expect(absf(pf.position.y - WorldView.player_top_y()) < 0.001, "item floor starts where the player can reach")
	expect(absf(pf.end.y - WorldView.room().end.y) < 0.001, "item floor keeps the bottom edge")

