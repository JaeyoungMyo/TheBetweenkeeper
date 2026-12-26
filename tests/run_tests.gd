# 헤드리스 테스트 러너. 최초 1회는 --import 로 클래스 캐시를 만들어야 한다.
# 실행: godot --headless --path . --import
#       godot --headless --path . -s res://tests/run_tests.gd
#       TEST_ONLY=test_inventory godot --headless --path . -s res://tests/run_tests.gd  (일부 파일만)
#       TEST_FILE_LIST=res://a.gd,res://b.gd ... (병렬 워커용 파일 목록. tools/verify_parallel.sh 가 쓴다)
extends SceneTree

const TEST_FILES := [
	"res://tests/unit/test_slot_rules.gd",
	"res://tests/unit/test_world_view.gd",
	"res://tests/unit/test_night_dim.gd",
	"res://tests/unit/test_magic_light.gd",
	"res://tests/integration/test_night_lighting.gd",
	"res://tests/integration/test_menu_return_input_guard.gd",
	"res://tests/unit/test_hero_stage.gd",
	"res://tests/unit/test_sp_gain_fx.gd",
	"res://tests/unit/test_keeper_bubble.gd",
	"res://tests/unit/test_storage_flow.gd",
	"res://tests/unit/test_placement_rules.gd",
	"res://tests/unit/test_movement_speed.gd",
	"res://tests/unit/test_dash_pose.gd",
	"res://tests/unit/test_floor_stack.gd",
	"res://tests/unit/test_floor_bounds.gd",
	"res://tests/unit/test_auto_drop_zone.gd",
	"res://tests/unit/test_active_skill_drop_guard.gd",
	"res://tests/integration/test_dec_fix01.gd",
	"res://tests/unit/test_auto_sell_shelf.gd",
	"res://tests/unit/test_skill_focus.gd",
	"res://tests/unit/test_skill_keys.gd",
	"res://tests/unit/test_run_stats.gd",
	"res://tests/unit/test_credit_wrap.gd",
	"res://tests/unit/test_skill_tree.gd",
	"res://tests/unit/test_move_bonus.gd",
	"res://tests/unit/test_augment_rules.gd",
	"res://tests/unit/test_skill_gem_layout.gd",
	"res://tests/unit/test_skill_ring_center.gd",
	"res://tests/unit/test_skill_root_path.gd",
	"res://tests/unit/test_persona_skill_refs.gd",
	"res://tests/unit/test_survival_skills.gd",
	"res://tests/unit/test_economy.gd",
	"res://tests/unit/test_carry_capacity.gd",
	"res://tests/unit/test_storage_properties.gd",
	"res://tests/integration/test_tutorial_slice.gd",
	"res://tests/integration/test_tutorial_practice_a.gd",
	"res://tests/integration/test_tutorial_practice_b.gd",
	"res://tests/integration/test_tutorial_practice_c.gd",
	"res://tests/integration/test_tutorial_b2.gd",
	"res://tests/integration/test_tutorial_hud_order.gd",
	"res://tests/integration/test_tutorial_fix02.gd",
	"res://tests/integration/test_tutorial_guide_pose.gd",
	"res://tests/integration/test_sfx_events.gd",
	"res://tests/integration/test_urgent_alarm.gd",
	"res://tests/integration/test_fragment_grant.gd",
	"res://tests/integration/test_game_over_flow.gd",
	"res://tests/integration/test_active_skills.gd",
	"res://tests/integration/test_skill_balance_final.gd",
	"res://tests/integration/test_find_outline_cases.gd",
	"res://tests/integration/test_active_skill_hud_drop.gd",
	"res://tests/integration/test_cast_pose.gd",
	"res://tests/integration/test_keyboard_only.gd",
	"res://tests/integration/test_inventory_window.gd",
	"res://tests/integration/test_qa01_delivery_close.gd",
	"res://tests/integration/test_story_gaps.gd",
	"res://tests/unit/test_dungeon_rules.gd",
	"res://tests/unit/test_scroll_effects.gd",
	"res://tests/unit/test_magic_icon_tooltip.gd",
	"res://tests/unit/test_quest_rules.gd",
	"res://tests/unit/test_quest_outline_visual.gd",
	"res://tests/unit/test_quest_progress.gd",
	"res://tests/unit/test_failure_counter.gd",
	"res://tests/unit/test_dungeon_properties.gd",
	"res://tests/unit/test_dungeon_data_invariants.gd",
	"res://tests/unit/test_village_sell_sp.gd",
	"res://tests/integration/test_dungeon_slice.gd",
	"res://tests/integration/test_dungeon_ui.gd",
	"res://tests/integration/test_keeper_lines_r01.gd",
	"res://tests/unit/test_item_icons.gd",
	"res://tests/unit/test_village_rules.gd",
	"res://tests/unit/test_meta.gd",
	"res://tests/unit/test_codex.gd",
	"res://tests/unit/test_potion_tiers.gd",
	"res://tests/unit/test_quest_supply.gd",
	"res://tests/unit/test_quest_timing.gd",
	"res://tests/unit/test_request_encounter.gd",
	"res://tests/unit/test_settings.gd",
	"res://tests/unit/test_settings_focus.gd",
	"res://tests/unit/test_settings_modal_mouse.gd",
	"res://tests/unit/test_debug_clock.gd",
	"res://tests/unit/test_scroll_debug.gd",
	"res://tests/unit/test_key_bindings.gd",
	"res://tests/unit/test_junk_policy.gd",
	"res://tests/unit/test_urgent_category_delivery.gd",
	"res://tests/unit/test_quest_fit.gd",
	"res://tests/unit/test_new_skills.gd",
	"res://tests/integration/test_village_flow.gd",
	"res://tests/unit/test_save_codec.gd",
	"res://tests/unit/test_save_properties.gd",
	"res://tests/unit/test_edge_cases.gd",
	"res://tests/unit/test_augment_rarity.gd",
	"res://tests/unit/test_augment_v22_draw.gd",
	"res://tests/unit/test_augment_v22_round.gd",
	"res://tests/unit/test_augment_v22_effects.gd",
	"res://tests/unit/test_quest_stock_phase2.gd",
	"res://tests/unit/test_prologue_player.gd",
	"res://tests/unit/test_font_service.gd",
	"res://tests/unit/test_prologue_route.gd",
	"res://tests/unit/test_tutorial_skip.gd",
	"res://tests/unit/test_prologue_gallery.gd",
	"res://tests/integration/test_dec_fix02.gd",
	"res://tests/integration/test_augment_v22_qa_fix.gd",
	"res://tests/integration/test_augment_v22_remaining.gd",
	"res://tests/integration/test_debug_dungeon_time.gd",
	"res://tests/integration/test_augment_v22_manual_qa.gd",
	"res://tests/integration/test_augment_v22_card_b.gd",
	"res://tests/integration/test_run_end_offer.gd",
	"res://tests/integration/test_offer_space_pickup.gd",
	"res://tests/integration/test_offer_slot_full.gd",
	"res://tests/integration/test_skill_back_enter.gd",
	"res://tests/integration/test_storage_input_fix07.gd",
	"res://tests/integration/test_selection_reset_fix12.gd",
	"res://tests/integration/test_codex_locked_click_focus.gd",
	"res://tests/integration/test_multi_take.gd",
	"res://tests/integration/test_save_flow.gd",
	"res://tests/integration/test_behavior_input.gd",
	"res://tests/integration/test_behavior_more.gd",
	"res://tests/integration/test_continue_flow.gd",
	"res://tests/integration/test_pause.gd",
	"res://tests/integration/test_main_menu.gd",
	"res://tests/integration/test_main_menu_focus.gd",
	"res://tests/integration/test_codex_screen.gd",
	"res://tests/integration/test_codex_guide_anim.gd",
	"res://tests/integration/test_direction_parity_p20r01.gd",
	"res://tests/integration/test_tutorial_first_item_highlight_p21.gd",
	"res://tests/integration/test_tutorial_text_p21.gd",
	"res://tests/integration/test_find_same_empty_hand_p22.gd",
	"res://tests/integration/test_magic_icon_hud.gd",
	"res://tests/integration/test_augment_hud.gd",
	"res://tests/unit/test_ending_stats.gd",
	"res://tests/unit/test_ending_rules.gd",
	"res://tests/unit/test_balance_persona_values.gd",
	"res://tests/unit/test_augment_v22_a_series.gd",
	"res://tests/unit/test_skill_behavior_10.gd",
	"res://tests/unit/test_skill_screen_apply.gd",
	"res://tests/unit/test_slot_skill_cap.gd",
	"res://tests/unit/test_bal04_gate_skill_unlock.gd",
	"res://tests/unit/test_balance_strategy_pick.gd",
	"res://tests/integration/test_ending_settlement.gd",
	"res://tests/unit/test_ending_choice.gd",
	"res://tests/unit/test_ending_codex.gd",
	"res://tests/integration/test_ending_choice_flow.gd",
	"res://tests/unit/test_ending_playback.gd",
	"res://tests/unit/test_t00_timing.gd",
	"res://tests/unit/test_t00_music.gd",
	"res://tests/unit/test_ending_debug_unlock.gd",
	"res://tests/unit/test_debug_ending_entry.gd",
	"res://tests/unit/test_debug_menu_block.gd",
	"res://tests/integration/test_ending_playback_flow.gd",
	"res://tests/integration/test_ending_scene_flow.gd",
	"res://tests/unit/test_true_ending.gd",
	"res://tests/unit/test_ending_qa_5_4.gd",
	"res://tests/integration/test_ending_recovery_5_4r1.gd",
	"res://tests/integration/test_ending_recovery_5_4r3.gd",
	"res://tests/integration/test_true_lock_5_4r3.gd",
	"res://tests/integration/test_ending_state_5_4r3.gd",
	"res://tests/integration/test_ownership_5_4r5.gd",
	"res://tests/integration/test_true_block_5_4r5.gd",
	"res://tests/integration/test_completion_retry_5_4r5.gd",
	"res://tests/integration/test_raw_types_journal_5_4r5.gd",
	"res://tests/integration/test_post_write_failure_5_4r3.gd",
	"res://tests/integration/test_done_write_failure_5_4r3.gd",
	"res://tests/integration/test_settle_failure_flow.gd",
	"res://tests/integration/test_play_fix16.gd",
	"res://tests/integration/test_save_protect_5_4r5.gd",
	"res://tests/unit/test_true_ending_route.gd",
	"res://tests/unit/test_epilogue_card.gd",
	"res://tests/unit/test_epilogue_seen.gd",
	"res://tests/integration/test_epilogue_scene.gd",
	"res://tests/integration/test_true_ending_flow.gd",
	"res://tests/integration/test_true_ending_intro_flow.gd",
	"res://tests/integration/test_true_ending_confirm_flow.gd",
	"res://tests/integration/test_true_ending_d10_flow.gd",
	"res://tests/integration/test_last_request_scene.gd",
	"res://tests/integration/test_last_request_isolation.gd",
	"res://tests/integration/test_ending_image_fallback.gd",
	"res://tests/integration/test_codex_replay_keyboard.gd",
	"res://tests/integration/test_prologue_replay_esc_r01.gd",
	"res://tests/integration/test_last_request_state.gd",
	"res://tests/integration/test_last_request_reach.gd",
	"res://tests/integration/test_last_request_input.gd",
	"res://tests/integration/test_ui_screens_step04.gd",
	"res://tests/integration/test_gameplay_step05.gd",
	"res://tests/integration/test_sim_runtime_m06_speed.gd",
	"res://tests/integration/test_mutation_gaps_step06.gd",
	"res://tests/unit/test_balance_buy_policy.gd",
	"res://tests/integration/test_item_category_r01.gd",
	"res://tests/integration/test_item_augment_step06.gd",
]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# 튜토리얼 전용 파일과 다른 파일의 튜토리얼 명시 테스트를 함께 실행한다.
	var category := OS.get_environment("TEST_CATEGORY")
	if category != "" and category != "tutorial":
		push_error("Unknown TEST_CATEGORY: " + category)
		quit(2)
		return
	# 실제 사용자 설정 파일 (user://settings.cfg) 을 건드리지 않도록 테스트용 경로를 쓴다 (QA S-4)
	root.get_node("SaveService").settings_path = "user://test_run_settings.cfg"
	root.get_node("SettingsService").path = "user://test_run_settings.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_run_settings.cfg"))
	# 테스트마다 이전 저장을 지운다 (튜토리얼이 이어하기 화면으로 가지 않도록)
	root.get_node("SaveService").delete_save()
	var total := 0
	var failed := 0
	var env = load("res://tests/support/test_env.gd").new(self)
	var watch = load("res://tests/support/script_error_watch.gd").new()
	OS.add_logger(watch)
	var report_leaks := OS.get_environment("TEST_LEAK") == "1"
	# TEST_ONLY=<경로 일부> 를 주면 그 문자열이 들어간 테스트 파일만 돌린다 (빠른 확인용)
	var only := OS.get_environment("TEST_ONLY")
	# TEST_FILE_LIST=<res 경로,...> 은 병렬 워커가 맡은 파일만 돌린다 (tools/verify_parallel.sh). 비어 있으면 전체
	var pick := OS.get_environment("TEST_FILE_LIST").split(",", false)
	# TEST_ORDER=reverse | shuffle:<시드> 는 순서 의존성 확인용. 비어 있으면 (공식 검증) 목록 순서 그대로
	var order := OS.get_environment("TEST_ORDER")
	if order != "":
		print("TEST_ORDER=" + order)
	# RUNNER_SELFCHECK=1 | between | late | deferred: 러너 자신의 오류 검출 확인 (tools/tests/runner_error_test.sh). 어느 값이든 실패로 끝난다
	var selfcheck := OS.get_environment("RUNNER_SELFCHECK")
	var files: Array = TEST_FILES.duplicate()
	if selfcheck != "":
		files = ["res://tests/fixtures/runner_selfcheck%s.gd" % ("" if selfcheck == "1" else "_" + selfcheck)]
	for path in _ordered(files, order):
		if only != "" and not (only in path):
			continue
		if not pick.is_empty() and not (path in pick):
			continue
		var script = load(path)
		if script == null or not script.can_instantiate():
			print("FAIL cannot load %s" % path)
			failed += 1
			continue
		var obj = script.new()
		var file_t0 := Time.get_ticks_msec()
		if "tree" in obj:
			obj.tree = self
		for m in _ordered(script.get_script_method_list(), order):
			var method_name: String = m["name"]
			if not method_name.begins_with("test_"):
				continue
			if category == "tutorial" and not path.ends_with("/test_tutorial_slice.gd") and not "_tutorial_" in method_name:
				continue
			total += 1
			obj.failures = []
			root.get_node("SaveService").delete_save()  # 각 테스트는 저장 없이 시작 (튜토리얼이 이어하기로 가지 않도록)
			paused = false  # 이전 테스트의 레벨업 선택 일시정지가 남지 않도록
			root.get_node("ItemManager").reset_run()
			root.get_node("EconomyManager").reset_run()
			root.get_node("DungeonManager").reset_run()
			# 전역 F1 메뉴가 앞 테스트에서 열린 채 남으면 입력과 일시정지를 막는다. 각 테스트는 닫힌 상태로 시작
			var dbg_hub := root.get_node_or_null("DebugHub")
			if dbg_hub != null and dbg_hub.menu != null:
				dbg_hub.menu.panel.hide()
				dbg_hub.menu._v22_panel.hide()
				dbg_hub.menu._reset_dialog.hide()
				dbg_hub.menu._sync_pause()
			# 앞 테스트가 남긴 전역 흐름 상태를 비운다 (reset_run 은 흐름 상태를 되돌리지 않는다).
			# 바닥 넘침 시험이 남긴 게임 오버가 다음 테스트의 요청 발생을 막던 누수가 있었다 (tests/integration/test_active_skill_hud_drop.gd).
			var dungeon_flow = root.get_node("DungeonManager").flow
			dungeon_flow.state = dungeon_flow.State.READY  # DungeonFlow 클래스를 직접 적으면 러너 컴파일 때 자동 로드보다 먼저 읽힌다
			# 앞 테스트가 call_deferred 로 예약한 포커스 요청 (예: 디버그 메뉴 첫 버튼) 이 다음 테스트 도중 실행되는 누수를 막는다.
			# 지연 호출은 그 프레임 끝에 실행되므로 한 프레임을 흘린 뒤 포커스를 푼다
			await process_frame
			root.get_viewport().gui_release_focus()
			await obj.call(method_name)
			# 스크립트 오류가 나면 함수가 그 줄에서 끊겨 남은 expect 를 건너뛴다. 통과로 두지 않는다
			for e: String in watch.take():
				obj.failures.append("SCRIPT ERROR " + e)
			var left: PackedStringArray = env.restore()
			if report_leaks and not left.is_empty():
				print("LEAK %s::%s -> %s" % [path, method_name, ", ".join(left)])
			if obj.failures.size() > 0:
				failed += 1
				print("FAIL %s::%s -> %s" % [path, method_name, ", ".join(obj.failures)])
			# 검증 동등성 대조용 (판정에는 쓰지 않는다): 테스트마다 결과 한 줄
			print("RESULT %s %s::%s" % ["FAIL" if obj.failures.size() > 0 else "PASS", path, method_name])
		print("FILE_DONE %s ms=%d" % [path, Time.get_ticks_msec() - file_t0])
	root.get_node("SaveService").delete_save()
	await process_frame  # 마지막 테스트가 예약한 호출 (call_deferred · 장면 전환) 까지 돌린 뒤 오류를 모은다
	var late: Array = watch.take()  # 테스트 밖 (파일 읽기 · 정리 · 예약된 호출) 에 난 오류
	OS.remove_logger(watch)
	var code := 1 if failed > 0 else 0
	if not late.is_empty():
		push_error("script errors outside tests: " + ", ".join(late))
		code = 1
	elif total == 0:
		push_error("No tests matched TEST_CATEGORY and TEST_ONLY")
		code = 2
	# 모든 판정이 끝난 뒤 한 번만 출력한다. 앞부분 (PBT seed · tests · failed) 은 ship.sh · verify_all.sh · coverage.py 가 읽으므로 모양을 바꾸지 않는다
	print("PBT seed=%d tests=%d failed=%d outside_errors=%d result=%s" % [load("res://tests/support/pbt.gd").base_seed(), total, failed, late.size(), ["PASS", "FAIL", "NO_TESTS"][code]])
	quit(code)


func _ordered(list: Array, order: String) -> Array:
	if order == "reverse":
		list.reverse()
	elif order.begins_with("shuffle:"):
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("%s/%d" % [order, list.size()])
		for i in range(list.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var t: Variant = list[i]
			list[i] = list[j]
			list[j] = t
	elif order != "":
		push_error("Unknown TEST_ORDER: " + order)
		quit(2)
		return []
	return list
