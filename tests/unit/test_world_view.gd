# MAP-LAYOUT-01 STEP 04: 월드 · 화면 좌표 변환 (배율 1.0 기본, 1.25 · 1.5 시험값)
extends TestBase


func test_default_zoom_keeps_the_current_world() -> void:
	expect(WorldView.ZOOM == 1.0, "default zoom is 1.0 (current game path unchanged)")
	expect(WorldView.logical_size() == Vector2(1232, 600), "logical size at 1.0 equals ROOM: %s" % WorldView.logical_size())


func test_logical_size_for_trial_zooms() -> void:
	var s15 := WorldView.logical_size(1.5)
	expect(absf(s15.x - 821.333) < 0.01 and absf(s15.y - 400.0) < 0.01, "150%% world is about 821 x 400: %s" % s15)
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
	var origin := WorldView.to_screen(Vector2.ZERO, z)
	expect(origin == WorldView.MAP_SCREEN.position, "world origin lands on the map top-left: %s" % origin)
	var far := WorldView.to_screen(WorldView.logical_size(z), z)
	expect(far.distance_to(WorldView.MAP_SCREEN.end) < 0.001, "world far corner lands on map bottom-right: %s" % far)


func test_scale_vec_matches_zoom() -> void:
	expect(WorldView.scale_vec(1.5) == Vector2(1.5, 1.5), "scale vector equals zoom on both axes")
