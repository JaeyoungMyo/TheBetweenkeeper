extends SceneTree
var E: Node
var I: Node
var D: Node
var M: Node
var room: Node
var result := {}

func _initialize() -> void:
	var profile := OS.get_environment("XDG_DATA_HOME")
	var user_path := ProjectSettings.globalize_path("user://")
	if not profile.begins_with("/tmp/manual019/") or not user_path.begins_with(profile + "/"):
		push_error("Use a fresh XDG_DATA_HOME directory under /tmp/manual019/ for QA.")
		quit(2)
		return
	call_deferred("_run")

func _record(id: String, passed: bool, info := "") -> void:
	result[id] = passed
	print("%s %s %s" % ["PASS" if passed else "FAIL", id, info])

func _fresh(aug: Dictionary) -> void:
	for v in room.views.values():
		v.free()
	room.views.clear()
	I.reset_run()
	D.reset_run()
	D.no_failures = true
	E.reset_run()
	E.v22_mode = true
	E.augments = aug
	I.bag_size = 12
	for shelf in room.shelves:
		for slot in shelf.state.slot_items:
			slot.clear()

func _spawn(n: int, delta := Vector2.ZERO) -> Array:
	var out := []
	for i in n:
		out.push_back(room.add_item(load("res://data/items/battle_hammer.tres"),room.player.position+delta+Vector2(i%2*3,0)))
	return out

func _run() -> void:
	E = root.get_node("EconomyManager")
	I = root.get_node("ItemManager")
	D = root.get_node("DungeonManager")
	M = root.get_node("MetaService")
	change_scene_to_file("res://scenes/game/game.tscn")
	await scene_changed
	room = current_scene
	room.process_mode = Node.PROCESS_MODE_DISABLED
	D.set_process(false)
	_fresh({"C01":1})
	_spawn(3)
	room._pick_nearest()
	_record("C01_space",I.carried_ids.size()==2 and E.v22_counts["pick"]==1 and I.action_source=="direct")
	_fresh({"C01":1})
	var clickset := _spawn(3)
	room._click_pick(clickset[0])
	_record("C01_click",I.carried_ids.size()==2,"observed=%d" % I.carried_ids.size())
	_fresh({"M04":1})
	E.v22_walk_sec = 0.5
	clickset = _spawn(5)
	room._click_pick(clickset[0])
	_record("M04",I.carried_ids.size()==3 and E.v22_counts["pick"]==1)
	_fresh({"M06":1})
	E.v22_record_path(room.player.position,0.1)
	clickset = _spawn(9)
	room._click_pick(clickset[0])
	_record("M06",I.carried_ids.size()==6 and E.v22_counts["pick"]==1)
	_fresh({"R02":1})
	clickset = _spawn(7)
	for j in 5:
		clickset[j].incident_id = 1
	room._click_pick(clickset[0])
	_record("R02",I.carried_ids.size()==4 and E.v22_counts["pick"]==1)
	_fresh({"A03":1,"M04":1})
	E.v22_timers["A03"] = 1.0
	var far := _spawn(1,Vector2(170,0))
	room._click_pick(far[0])
	_record("A03_fail_keeps_charge", E.v22_timers["A03"] == 1.0 and I.carried_ids.is_empty())
	var r: float = room.player.position.distance_to(far[0].world_position)
	var auto_got: int = room.auto_pick()
	_record("auto_pick_distance_source",auto_got == 1 and E.v22_timers["A03"] == 1.0 and E.v22_counts["pick"]==0, "legacy auto pickup global dist=%.1f" % r)
	var nearby := _spawn(1)
	room._click_pick(nearby[0])
	_record("A03_success_refreshes",E.v22_timers["A03"] == 3.0 and E.v22_counts["pick"]==1)
	_fresh({"A06":1,"A03":1})
	E.v22_timers["A06"] = 5.0
	clickset = _spawn(8,Vector2(140,0))
	room._click_pick(clickset[0])
	_record("A06",I.carried_ids.size()==1 and E.v22_timers.has("A06"), "direct count=%d" % E.v22_counts["pick"])
	_record("A06_a03_aux_recharge",not E.v22_timers.has("A03"), "combo=%s direct count=%d" % [E.v22_timers.has("A03"),E.v22_counts["pick"]])
	_fresh({"M07":1})
	I.bag_size=2
	room.shelf = room.shelves[0]
	var st = room.shelf.state
	var pack := _spawn(3)
	I.try_pick_up(pack[0],pack[0].world_position)
	I.place_carried(pack[0].instance_id,st,0)
	I.try_pick_up(pack[1],pack[1].world_position)
	I.try_pick_up(pack[2],pack[2].world_position)
	var target: String = E.v22_m07_shelf
	room.player.position += Vector2(230,0)
	E.v22_m07_remote = true  # 원격 창을 연 상태
	var p: Dictionary = room._inventory_drop("shelf:0",{"from":"bag","ids":[pack[1].instance_id]})
	_record("M07",target == st.facility_id and p["moved"]==1 and E.v22_m07_shelf==target)  # 보관으로는 소모하지 않는다
	E.v22_m07_done()  # 창을 닫으면 소모
	_fresh({"R05":1,"A01":1,"A05":1,"A06":1})
	room.player.position = room.shelf.global_position
	_spawn(26)
	pack = _spawn(7)
	for it in pack:
		I.try_pick_up(it,it.world_position)
	p = room._inventory_drop("shelf:0",{"from":"bag","ids":[pack[0].instance_id]})
	_record("R05_no_recursion",p["moved"]==1 and st.total_items()==1 and I.carried_ids.size()==6 and E.v22_counts["store"]==1 and E.v22_a05_progress==1,"stored=%d bag=%d direct=%d" % [st.total_items(),I.carried_ids.size(),E.v22_counts["store"]])
	_fresh({"C05":1})
	pack = _spawn(7)
	for it in pack:
		I.try_pick_up(it,it.world_position)
	p = room._inventory_drop("shelf:0",{"from":"bag","ids":[pack[0].instance_id]})
	_record("C05",p["moved"]==1 and st.total_items()==5 and I.carried_ids.size()==2 and E.v22_counts["store"]==1)
	var sort_count: int = room.auto_sort()
	_record("auto_sort_source",sort_count > 0 and I.carried_ids.size() == 2 - sort_count and E.v22_counts["store"]==1 and I.action_source=="direct", "moved=%d" % sort_count)
	_fresh({"R07":1})
	clickset = _spawn(1)
	clickset[0].incident_id=12
	clickset[0].origin_facility=st.facility_id
	clickset[0].origin_slot=0
	room._click_pick(clickset[0])
	_record("R07",st.total_items()==0 and I.carried_ids.size()==1 and clickset[0].incident_id==12)
	_more()
	_delivery_and_storage()
	quit(0 if not result.values().has(false) else 1)

func _more() -> void:
	_fresh({"O01":1,"O04":1,"O05":1,"O06":1})
	var dest = room.shelves[0]
	var st: FacilityState = dest.state
	st.slot_limit = 6
	var items := _spawn(5)
	I.floor_into(items[0],st,0)
	_record("O01_range",is_equal_approx(room._shelf_mul(dest,"store","battle_hammer"),1.5))
	I.floor_into(items[1],st,0)
	_record("O04_range",is_equal_approx(room._shelf_mul(dest,"store","battle_hammer"),2.0))
	_record("O05_range",is_equal_approx(room._shelf_mul(dest,"take",""),2.0))
	I.floor_into(items[2],st,0)
	I.floor_into(items[3],st,0)
	room.player.position += Vector2(500,0)
	_record("O06_remote",room._store_ok(items[4],dest))
	room.player.position = dest.global_position
	_fresh({"O07":1})
	room.shelf = room.shelves[0]
	st = room.shelf.state
	st.slot_limit = 1
	var alt: FacilityState = room.shelves[1].state
	items = _spawn(3)
	I.floor_into(items[0],st,0)
	I.floor_into(items[1],alt,0)
	I.try_pick_up(items[2],items[2].world_position)
	var moved: Dictionary = room._inventory_drop("shelf:0",{"from":"bag","ids":[items[2].instance_id]})
	_record("O07",moved["moved"]==1 and items[2].facility_id==alt.facility_id)
	st.slot_limit=6
	_fresh({"A01":1})
	M.levels={"find_same":1}
	room._find_cd=20.0
	items = _spawn(5)
	for it in items:
		I.try_pick_up(it,it.world_position)
		I.place_carried(it.instance_id,st,0)
	room._v22_a01_apply()
	_record("A01",room._find_cd==18.0 and E.v22_a01_bonus==0)
	_fresh({"R01":1})
	var t := ceili(D.floor_limit()*0.7)
	_spawn(t-1)
	var below: float = E.v22_move_bonus()
	_spawn(1)
	_record("R01", below == 0.0 and E.v22_move_bonus()==0.25)
	var a := AugmentV22Round.new()
	a.mark_pending(1)
	a.open(1, 919, [])
	var prior: Array = a.offer_ids.duplicate()
	a.skip_done()
	a.mark_pending(7)
	a.open(7, 919, [])
	var repeated: Array = a.offer_ids.filter(func(id):return prior.has(id))
	_record("skipped_cards_can_return",not repeated.is_empty(), "skipped=%s later=%s" % [prior,a.offer_ids])

func _delivery_and_storage() -> void:
	_fresh({"C06":1})
	room.shelf = room.shelves[0]
	room.player.position = room.shelf.global_position
	var st: FacilityState = room.shelf.state
	var items := _spawn(4)
	I.bag_size = 2
	I.floor_into(items[0],st,0)
	I.try_pick_up(items[1],items[1].world_position)
	I.try_pick_up(items[2],items[2].world_position)
	room._click_pick(items[3])
	_record("C06", items[3].state==ItemInstance.State.STORED and I.carried_ids.size()==2)
	_fresh({"C07":1})
	I.bag_size=10
	items=_spawn(10)
	for it in items:
		I.try_pick_up(it,it.world_position)
	var result_drop: Dictionary = room._inventory_drop("shelf:0",{"from":"bag","ids":[items[0].instance_id]})
	# 다른 선반이 모두 비어 있어 나누지 않는다 (P04-R02)
	_record("C07",result_drop["moved"]==1 and I.carried_ids.size()==9 and st.total_items()==1 and E.v22_counts["store"]==1)
	_fresh({"R04":1})
	items=_spawn(6)
	for j in items.size():
		items[j].incident_id = 2 if j<5 else 3
		I.try_pick_up(items[j],items[j].world_position)
	result_drop = room._inventory_drop("shelf:0",{"from":"bag","ids":[items[0].instance_id]})
	_record("R04",result_drop["moved"]==1 and st.total_items()==1 and I.carried_ids.size()==5 and items[5].state==ItemInstance.State.CARRIED)
	_fresh({"A05":1})
	items=_spawn(8)
	for j in 7:
		I.try_pick_up(items[j],items[j].world_position)
		I.place_carried(items[j].instance_id,st,j%st.slot_count)
	var bounds: Rect2 = room.shelf.bounds()
	var origin := Vector2(bounds.get_center().x, bounds.end.y + 24.0)
	print("A05 bounds=",room.shelf.bounds()," center=",origin," blocked=",I.floor_blocked)
	for j in 4:
		var near_item = room.add_item(load("res://data/items/battle_hammer.tres"),origin)
		print("A05 floor dist ", near_item.world_position.distance_to(origin))
	I.try_pick_up(items[7],items[7].world_position)
	result_drop = room._inventory_drop("shelf:1",{"from":"bag","ids":[items[7].instance_id]})
	_record("A05",result_drop["moved"]==1 and st.total_items()==12 and E.v22_a05_progress==0 and E.v22_counts["store"]==8,"stored=%d" % st.total_items())
	_fresh({"D05":1,"D06":1,"R03":1})
	D.start_dungeon(2)
	D.flow.battle_index=1
	items=_spawn(2)
	var kind := QuestRules.line_kind(items[0].data)
	var q = load("res://scripts/dungeon/quest.gd").new([{"item_kind":kind,"required":1}],20.0,3)
	q.start()
	D.quests.quest=q
	I.floor_into(items[0],st,0)
	I.try_pick_up(items[1],items[1].world_position)
	_record("D05_active",is_equal_approx(E.v22_move_bonus(),0.45))
	q.remaining=5.1
	var far: float = E.v22_r03_mul(items[0])
	q.remaining=5.0
	_record("R03_threshold",far==1.0 and E.v22_r03_mul(items[0])==2.0)
	var sp: int=E.run_sp
	result_drop = room._inventory_drop("bag",{"from":"shelf:0","ids":[items[0].instance_id]})
	_record("D06_live",result_drop["moved"]==1 and E.run_sp==sp+3 and items[0].state==ItemInstance.State.SOLD)
	_record("D05_ends",E.v22_move_bonus()==0.0)
	_fresh({"D06":1})
	D.start_dungeon(2)
	D.flow.battle_index=D.flow.battle_total
	items=_spawn(1)
	q = load("res://scripts/dungeon/quest.gd").new([{"item_kind":kind,"required":1}],20.0,3)
	q.start()
	D.quests.quest=q
	I.floor_into(items[0],st,0)
	result_drop=room._inventory_drop("bag",{"from":"shelf:0","ids":[items[0].instance_id]})
	_record("D06_boss",result_drop["moved"]==1 and items[0].state==ItemInstance.State.SOLD)
