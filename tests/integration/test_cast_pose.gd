# CHAR-01-04-B02: 마법 4종 시전 정면 포즈. 성공한 시전에만 표시, 실패 · 잠금 · 대시에서는 표시 안 함, 타이머 종료 후 방향 복귀
extends TestBase

var tree: SceneTree


func _room():
	var m = tree.root.get_node("MetaService")
	m.path = "user://meta_cast_test.cfg"
	m.reset_all()
	m.bank(20, randi() + 1)
	var room = load("res://scenes/storage/tutorial_storage.tscn").instantiate()
	room.auto_return = false
	tree.root.add_child(room)
	return room


func _learn_find_same() -> void:
	for id in ["sp_gain", "speed", "dash", "pickup_skill"]:
		MetaService.levels[id] = 1
	MetaService.upgrade("find_same")


func test_all_four_cast_frames_load() -> void:
	var room = _room()
	await tree.process_frame
	for anim in ["cast_find_same", "cast_auto_pick", "cast_auto_sort", "cast_time_stop"]:
		expect(room.player._sprite.sprite_frames.has_animation(anim), "%s loaded" % anim)
	room.free()
	MetaService.reset_all()


func test_successful_cast_shows_front_pose() -> void:
	var room = _room()
	await tree.process_frame
	_learn_find_same()
	room._intake_first_item()  # P22: 빈손 발동은 금지되므로 아이템을 든 상태에서 쓴다
	room.get_tree().root.get_node("ItemManager").try_pick_up(room.tutorial_items[0], room.tutorial_items[0].world_position)
	room.use_active_skill("find_same")
	expect(room.player._sprite.animation == "cast_find_same", "success shows front pose (got %s)" % room.player._sprite.animation)
	room.free()
	MetaService.reset_all()


func test_failed_cast_during_cooldown_shows_nothing() -> void:
	var room = _room()
	await tree.process_frame
	_learn_find_same()
	room._find_cd = 5.0  # 쿨타임 중 입력은 실패
	room.use_active_skill("find_same")
	expect(not room.player._sprite.animation.begins_with("cast_"), "failed cast shows no pose (got %s)" % room.player._sprite.animation)
	expect(room.player._cast_left == 0.0, "no timer started on failure")
	room.free()
	MetaService.reset_all()


func test_cast_pose_ends_and_returns_to_direction() -> void:
	var room = _room()
	await tree.process_frame
	var p = room.player
	p.show_cast_pose("find_same")
	expect(p._sprite.animation == "cast_find_same", "pose on")
	p._cast_left = 0.0  # 타이머 종료 상태
	p._update_anim(Vector2(0, -1))
	expect(p._sprite.animation == "up", "returns to moving direction (got %s)" % p._sprite.animation)
	room.free()
	MetaService.reset_all()


func test_cast_pose_ends_to_idle_when_still() -> void:
	# PLAY-FIX-03-P04: 무입력 상태에서 시전 종료 뒤 시전 자세가 남으면 안 된다 (기본 대기 자세로 복귀)
	var room = _room()
	await tree.process_frame
	var p = room.player
	p.show_cast_pose("find_same")
	p._cast_left = 0.0
	p._update_anim(Vector2.ZERO)
	expect(not p._sprite.animation.begins_with("cast_"), "still after cast returns to idle (got %s)" % p._sprite.animation)
	expect(p._sprite.animation == "down", "idle pose is the default front (got %s)" % p._sprite.animation)
	room.free()
	MetaService.reset_all()


func test_cast_fit_applies_to_pose_2_and_3_only() -> void:
	# PLAY-FIX-03-P05: 2(auto_pick) · 3(auto_sort) 몸체 맞춤은 시전 중에만 적용, 끝나면 기본 축척 · 위치로 돌아간다
	var room = _room()
	await tree.process_frame
	var p = room.player
	var base_scale: Vector2 = p._sprite.scale
	var base_pos: Vector2 = p._sprite.position
	p.show_cast_pose("auto_sort")
	p._update_anim(Vector2.ZERO)
	expect(p._sprite.scale.is_equal_approx(base_scale * PlayerController.CAST_FIT["cast_auto_sort"]["scale"]), "auto_sort scaled to body (got %s)" % p._sprite.scale)
	expect(p._sprite.position.is_equal_approx(PlayerController.CAST_FIT["cast_auto_sort"]["pos"]), "auto_sort feet aligned (got %s)" % p._sprite.position)
	p.show_cast_pose("find_same")
	p._update_anim(Vector2.ZERO)
	expect(p._sprite.scale.is_equal_approx(base_scale) and p._sprite.position.is_equal_approx(base_pos), "find_same keeps the default fit")
	p._cast_left = 0.0
	p._update_anim(Vector2.ZERO)
	expect(p._sprite.scale.is_equal_approx(base_scale) and p._sprite.position.is_equal_approx(base_pos), "idle after cast restores the default fit")
	room.free()
	MetaService.reset_all()


func test_same_skill_restarts_timer() -> void:
	var room = _room()
	await tree.process_frame
	var p = room.player
	p.show_cast_pose("find_same")
	p._cast_left = 0.05
	p.show_cast_pose("find_same")
	expect(absf(p._cast_left - PlayerController.CAST_SECONDS) < 0.001, "second cast restarts the timer")
	room.free()
	MetaService.reset_all()


func test_lock_blocks_cast_pose() -> void:
	var room = _room()
	await tree.process_frame
	var p = room.player
	p.locked = true
	p.show_cast_pose("time_stop")
	expect(not p._sprite.animation.begins_with("cast_"), "no pose while locked")
	room.free()
	MetaService.reset_all()


func test_dash_takes_priority_over_cast() -> void:
	var room = _room()
	await tree.process_frame
	var p = room.player
	p._dash_left = PlayerController.DASH_SECONDS  # 대시 중
	p.show_cast_pose("find_same")
	expect(not p._sprite.animation.begins_with("cast_"), "no cast pose during dash")
	room.free()
	MetaService.reset_all()


func test_bag_stays_on_front_offset_during_cast() -> void:
	var room = _room()
	await tree.process_frame
	var p = room.player
	p.show_cast_pose("auto_sort")
	var off: Vector2 = p.bag_world_position() - p.global_position
	expect(off.distance_to(PlayerController.BAG_OFFSETS["down"]) < 0.01, "bag uses front offset during cast (got %s)" % off)
	room.free()
	MetaService.reset_all()
