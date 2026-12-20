# MAP-LAYOUT-01 STEP 04-R01 · STEP 05: 월드 · 화면 좌표 변환 및 150% D안 좌표 (대표 승인, 기본 적용)
extends TestBase


func test_d_layout_is_the_default() -> void:
	expect(WorldView.d_layout(), "150% D layout is the default")
	expect(WorldView.zoom() == 1.5, "zoom is 1.5")
	expect(WorldView.room() == WorldView.D_WORLD, "room is the 821 x 325 trial world")
	expect(WorldView.delivery_zone() == WorldView.D_DELIVERY, "portal uses the D layout")
	expect(WorldView.player_start() == WorldView.D_PLAYER, "player starts at the D layout point")
	expect(WorldView.shelf_positions().size() == 6, "six shelf slots")


func test_floor_bottom_matches_collision_bottom() -> void:
	# STEP05-R02: 바닥 표시 하단 = 충돌 경계 하단 (이동 불가 띠 없음)
	var f := WorldView.floor_area()
	expect(absf(f.end.y - WorldView.room().end.y) < 0.001, "floor bottom equals room bottom: %s vs %s" % [f.end.y, WorldView.room().end.y])
	expect(absf(WorldView.to_screen(f.end, WorldView.zoom()).y - 536.0) < 0.01, "floor bottom is at screen y 536")
	expect(f.position == WorldView.storage_area().position, "floor keeps the storage top-left")


func test_classic_reference_values_are_kept() -> void:
	expect(WorldView.CLASSIC_ROOM == Rect2(24, 24, 1232, 600), "classic room kept for reference")
	expect(WorldView.CLASSIC_DELIVERY == Rect2(580, 470, 120, 120), "classic portal kept for reference")


func test_logical_size_for_trial_zoom() -> void:
	var s := WorldView.logical_size(1.5)
	expect(absf(s.x - 821.333) < 0.01 and absf(s.y - 325.333) < 0.01, "150%% world is about 821 x 325: %s" % s)
	var s125 := WorldView.logical_size(1.25)
	expect(absf(s125.x - 985.6) < 0.01 and absf(s125.y - 390.4) < 0.01, "125%% world is 985.6 x 390.4: %s" % s125)


func test_round_trip_is_exact_for_each_zoom() -> void:
	var pts := [Vector2(0, 0), Vector2(410.7, 104.0), Vector2(821.3, 400.0), Vector2(7.5, 333.25)]
	for z in [1.0, 1.25, 1.5]:
		for p: Vector2 in pts:
			var back := WorldView.to_world(WorldView.to_screen(p, z), z)
			expect(back.distance_to(p) < 0.001, "round trip zoom %s: %s -> %s" % [z, p, back])


func test_world_corners_map_onto_the_screen_map_area() -> void:
	var z := 1.5
	expect(WorldView.to_screen(Vector2.ZERO, z) == WorldView.MAP_SCREEN.position, "world origin lands on map top-left")
	var far := WorldView.to_screen(WorldView.logical_size(z), z)
	expect(far.distance_to(WorldView.MAP_SCREEN.end) < 0.001, "world far corner lands on map bottom-right: %s" % far)


func test_d_layout_pieces_fit_inside_the_trial_world() -> void:
	var world := WorldView.D_WORLD
	for c: Vector2 in WorldView.D_SHELVES:
		var body := Rect2(c.x - 48, c.y - 43, 96, 85)
		expect(world.encloses(body), "shelf body inside trial world: %s" % body)
		expect(not body.intersects(WorldView.D_DELIVERY), "shelf does not overlap portal: %s" % body)
	expect(WorldView.D_DELIVERY.size == Vector2(120, 120), "portal is 120 x 120 at 150%")
	expect(world.encloses(WorldView.D_DELIVERY), "portal inside trial world")
	for r: Rect2 in WorldView.D_INTAKE:
		expect(world.encloses(r), "intake area inside trial world: %s" % r)
		expect(not r.intersects(WorldView.D_DELIVERY), "intake area keeps clear of portal: %s" % r)
