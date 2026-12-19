# MAP-LAYOUT-01 STEP 04-R01 · STEP 05: 월드 · 화면 좌표 변환 및 D안 좌표 (기본 실행은 배율 1.0, 100% 좌표)
extends TestBase


func test_default_run_uses_the_classic_layout() -> void:
	expect(not WorldView.d_layout(), "tests run without --dlayout")
	expect(WorldView.zoom() == 1.0, "default zoom is 1.0")
	expect(WorldView.room() == Rect2(24, 24, 1232, 600), "default room equals the classic map")
	expect(WorldView.delivery_zone() == Rect2(580, 470, 120, 120), "default delivery zone unchanged")
	expect(WorldView.player_start() == Vector2(640, 324), "default player start is the classic centre")
	expect(WorldView.shelf_positions().size() == 6, "six classic shelf slots")


func test_logical_size_for_trial_zoom() -> void:
	var s := WorldView.logical_size(1.5)
	expect(absf(s.x - 821.333) < 0.01 and absf(s.y - 400.0) < 0.01, "150%% world is about 821 x 400: %s" % s)
	var s125 := WorldView.logical_size(1.25)
	expect(absf(s125.x - 985.6) < 0.01 and absf(s125.y - 480.0) < 0.01, "125%% world is 985.6 x 480: %s" % s125)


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
		# 선반 점유 = [x-48, x+48] x [y-43, y+42]
		var body := Rect2(c.x - 48, c.y - 43, 96, 85)
		expect(world.encloses(body), "shelf body inside trial world: %s" % body)
		expect(not body.intersects(WorldView.D_DELIVERY), "shelf does not overlap portal: %s" % body)
	expect(WorldView.D_SHELVES.size() == 6, "six D shelf slots")
	expect(WorldView.D_DELIVERY.size == Vector2(120, 120), "portal stays 120 x 120")
	expect(world.encloses(WorldView.D_DELIVERY), "portal inside trial world")
	for r: Rect2 in WorldView.D_INTAKE:
		expect(world.encloses(r), "intake area inside trial world: %s" % r)
		expect(not r.intersects(WorldView.D_DELIVERY), "intake area keeps clear of portal: %s" % r)
