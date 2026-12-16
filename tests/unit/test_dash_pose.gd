# CHAR-01-04-A02: 대시 중 표시 (정지 I → 점프 J → 정지 I, 20 / 60 / 20%). 이동 · 판정은 바꾸지 않는다
extends TestBase


func _player() -> PlayerController:
	var p := PlayerController.new()
	Engine.get_main_loop().root.add_child(p)
	return p


func test_no_dash_walks_normally() -> void:
	var p := _player()
	p._update_anim(Vector2(0, 1))
	expect(p._sprite.animation == "down", "down walk anim, got %s" % p._sprite.animation)
	expect(p._sprite.is_playing(), "walk plays")
	p.free()


func test_dash_start_shows_stand_pose() -> void:
	var p := _player()
	p._dash_left = PlayerController.DASH_SECONDS  # 방금 시작 (경과 0)
	p._update_anim(Vector2(0, 1))
	expect(p._sprite.animation == "down", "start is stand I, got %s" % p._sprite.animation)
	expect(not p._sprite.is_playing(), "stand I is paused")
	p.free()


func test_dash_middle_shows_jump_pose() -> void:
	var p := _player()
	p._dash_left = PlayerController.DASH_SECONDS * 0.5  # 경과 50%
	p._update_anim(Vector2(0, 1))
	expect(p._sprite.animation == "jump_down", "middle is jump J, got %s" % p._sprite.animation)
	p.free()


func test_dash_end_returns_to_stand_pose() -> void:
	var p := _player()
	p._dash_left = PlayerController.DASH_SECONDS * 0.1  # 경과 90%
	p._update_anim(Vector2(0, 1))
	expect(p._sprite.animation == "down", "end is stand I, got %s" % p._sprite.animation)
	p.free()


func test_side_jump_flips_for_right() -> void:
	var p := _player()
	p._dash_left = PlayerController.DASH_SECONDS * 0.5
	p._update_anim(Vector2(1, 0))
	expect(p._sprite.animation == "jump_side", "side jump, got %s" % p._sprite.animation)
	expect(p._sprite.flip_h, "right dash flips the left art")
	p.free()


func test_bag_position_uses_base_direction_during_jump() -> void:
	var p := _player()
	p._dash_left = PlayerController.DASH_SECONDS * 0.5
	p._update_anim(Vector2(0, -1))
	expect(p._sprite.animation == "jump_up", "jump up, got %s" % p._sprite.animation)
	var off := p.bag_world_position() - p.global_position
	expect(off == PlayerController.BAG_OFFSETS["up"], "bag offset uses up key, got %s" % off)
	p.free()
