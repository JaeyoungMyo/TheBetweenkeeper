# 밸런스 시뮬레이터의 증강 V2.2 화면 쪽 처리 (FINAL-04, DEC-07).
# 상태 · 수치 · 판정식은 게임의 EconomyManager · AugmentV22Effects · StorageService · ItemManager 를 그대로 부른다.
# 여기에는 storage_room.gd · dungeon_ui.gd 가 화면에서 하던 순서 (추가 줍기 · 자동 보관 · 자동 전달 · 마법 연계 · 낙하 회수) 만 같은 규칙으로 옮겨 적었다.
# 좌표: 물건은 게임의 입고 영역 (WorldView.intake_areas) 안 무작위 자리, 선반은 게임 선반 자리. 자리는 전용 난수 (pos_rng) 로 정해 기존 난수 순서를 바꾸지 않는다.
# 근사 (README "증강 모델"): 줍기 범위 · 선반 거리는 "덜 걷는 거리 ÷ 지금 이동 속도" 로만 시간을 줄인다. 증강이 없으면 모든 값이 0 이라 결과가 바뀌지 않는다.
extends RefCounted

const MOVE_PX := 180.0  # player_controller.gd move_speed (px/s)
const MAGICS := ["find_same", "auto_pick", "auto_sort", "time_stop"]

var s: Node  # balance_sim.gd
var pos_rng := RandomNumberGenerator.new()
var pos := Vector2.ZERO
var refund := 0.0          # 방금 끝난 동작에서 덜 쓴 시간 (초)
var skip_store := 0        # 자동 보관으로 필요 없어진 끌기 수
var skip_pick := 0         # 추가 줍기로 필요 없어진 줍기 수
var auto_ids := {}         # 추가 줍기로 이미 보자기에 들어온 물건
var remote := false        # M07 · O06 원격 보관 중
var expressed := false     # 이번 요청 계획에서 D06 이 전달했는지
var _batch: Array = []
var _batch_full := false
var _batch_bag: Array = []
var _batch_seen := {}
var _a06_was := false
var _after_move := false
var last_t := 0.0           # 방금 끝난 동작에 실제로 쓴 시간 (초)


func _init(sim: Node) -> void:
	s = sim


func has(id: String) -> bool:
	return EconomyManager.v22_mode and EconomyManager.augments.has(id)


func reset(seed_value: int) -> void:
	pos_rng.seed = seed_value
	pos = WorldView.player_start()
	reset_plan()


func reset_plan() -> void:
	refund = 0.0
	skip_store = 0
	skip_pick = 0
	auto_ids = {}
	expressed = false
	_after_move = false
	close_window()


# ---------------- 자리 ----------------

## 입고 · 낙하 자리 (dungeon_ui.intake_spot 과 같은 영역, 넓이 비례)
func spot() -> Vector2:
	var areas: Array = WorldView.intake_areas()
	var total := 0.0
	for r: Rect2 in areas:
		total += r.get_area()
	var pick := pos_rng.randf() * total
	for r: Rect2 in areas:
		pick -= r.get_area()
		if pick <= 0.0 or r == areas[-1]:
			return Vector2(pos_rng.randf_range(r.position.x, r.end.x), pos_rng.randf_range(r.position.y, r.end.y))
	return pos


## 선반 외곽 (storage_facility.bounds 와 같음)
func shelf_rect(fs: FacilityState) -> Rect2:
	var at: Vector2 = WorldView.shelf_positions()[s.shelves.find(fs)]
	var sz := StorageFacility.BODY_SIZE * StorageFacility.SCALE
	return Rect2(at + Vector2(-sz.x / 2.0, StorageFacility.FOOT - sz.y), sz)


func _shelf_dist(at: Vector2, fs: FacilityState) -> float:
	var b := shelf_rect(fs)
	return at.distance_to(at.clamp(b.position, b.end))


func shelves_by_distance(from: Vector2) -> Array:
	var rows: Array = []
	for i in s.shelves.size():
		rows.append([_shelf_dist(from, s.shelves[i]), i])
	rows.sort()
	return rows.map(func(r: Array) -> FacilityState: return s.shelves[r[1]])


# ---------------- 동작 시작 · 진행 · 끝 (balance_sim._player 가 부른다) ----------------

## 동작을 꺼낸 순간: 증강으로 필요 없어진 동작은 0초로, 선반 확장 거리는 덜 걷는 만큼 줄인다
func on_start(act: Dictionary) -> void:
	var meta: Dictionary = act["meta"]
	match str(meta.get("kind", "")):
		"move":
			_count_move_bonus()
			if meta["to"] == "shelf":
				_start_shelf_move(act, meta)
		"pick":
			if meta.has("item"):
				if auto_ids.has(meta["item"].instance_id):
					act["t"] = 0.0
					act["fn"] = Callable()
			elif skip_pick > 0:
				skip_pick -= 1
				act["t"] = 0.0
				act["fn"] = Callable()
		"store":
			if skip_store > 0:
				skip_store -= 1
				act["t"] = 0.0
				meta["skip"] = true


## 이동 동작의 진행 배율: 게임 식 (1 + 스킬 + 증강) 의 합연산. 틱마다 다시 계산해 지속시간이 끝나면 바로 풀린다
func rate(act: Dictionary) -> float:
	var meta: Dictionary = act["meta"]
	if meta.get("kind", "") != "move":
		return 1.0
	var base: float = meta["base"]
	return (base + EconomyManager.v22_move_bonus()) / base


## 동작이 끝난 뒤 (fn 실행 전): 걸음 시간 · 위치 · 최근 경로
func on_done(act: Dictionary) -> void:
	var meta: Dictionary = act["meta"]
	var t: float = act.get("el", 0.0)
	last_t = t
	s._stat("ms_move" if meta.get("kind", "") == "move" else "ms_work", roundi(t * 1000.0))
	match str(meta.get("kind", "")):
		"move":
			var from := pos
			if meta["to"] == "portal":
				pos = WorldView.delivery_zone().get_center()
			elif meta["to"] == "shelf" and not remote and not s.shelves.is_empty():
				var b := shelf_rect(meta.get("fs", s.shelves[0]))
				pos = Vector2(b.get_center().x, b.end.y + WorldView.portal_front())
			if not remote:
				EconomyManager.v22_walk_sec += t
				_after_move = true
			_path(from, pos, t)
		"pick":
			pass  # 줍기 안의 걷기는 _walk_to 가 처리한다
		_:
			if t >= 0.25:
				EconomyManager.v22_walk_sec = 0.0
				_after_move = false
			_path(pos, pos, t)


## M06 경로 기록 (게임은 물리 틱마다, 여기는 0.1초마다). M06 이 없으면 기록하지 않는다
func _path(from: Vector2, to: Vector2, t: float) -> void:
	if not has("M06") or t <= 0.0:
		return
	var n := maxi(1, int(t / 0.1)) if from != to else 1
	for i in n:
		EconomyManager.v22_record_path(from.lerp(to, float(i + 1) / n), t / n)


## 덜 쓴 시간을 돌려준다 (balance_sim._player 가 바로 다음 동작에 쓴다)
func take_refund() -> float:
	var r := refund
	refund = 0.0
	if r > 0.0:
		s._stat("ms_work", -roundi(r * 1000.0))
	return r


func _speed_px() -> float:
	return MOVE_PX * s._speed_div(EconomyManager.v22_move_bonus())


func _count_move_bonus() -> void:
	var E := EconomyManager
	for id in ["M02", "M05", "O03", "D01"]:
		if has(id) and E.v22_timers.has(id):
			s._stat("aug_" + id)
	if has("M01") and ItemManager.carried_ids.is_empty():
		s._stat("aug_M01")
	if has("C02") and E.v22_c02_on():
		s._stat("aug_C02")
	if has("R01") and E.v22_floor_high():
		s._stat("aug_R01")
	if E.v22_d05_active():
		s._stat("aug_D05")


# ---------------- 선반 거리 (storage_room._shelf_mul · _pick_open_mode) ----------------

func _kinds(fs: FacilityState) -> Array:
	var out: Array = []
	for slot in fs.slot_items:
		for id in slot:
			out.append(str(ItemManager.items[id].data.item_id))
	return out


func _has_free(fs: FacilityState) -> bool:
	return fs.total_items() < fs.max_items()


## 보관 거리 배율 (DEC-03 합연산): 1 + C03 기여분 + O01 기여분 + O04 기여분. 게임 _shelf_mul(store) 과 같은 식
func store_mul(fs: FacilityState, kind: String) -> float:
	if not EconomyManager.v22_mode:
		return 1.0
	return EconomyManager.v22_store_range_mul() + AugmentV22Effects.store_mul(EconomyManager.held_ids(), _kinds(fs), kind) - 1.0


## 꺼내기 거리 배율 (DEC-03 합연산): O05 + (R03 - 1). 게임 _take_ok 와 같은 식
func take_mul(fs: FacilityState, item: ItemInstance) -> float:
	if not EconomyManager.v22_mode:
		return 1.0
	return AugmentV22Effects.take_mul(EconomyManager.held_ids(), _kinds(fs)) + EconomyManager.v22_r03_mul(item) - 1.0


## 선반으로 가는 이동: 원격 (M07 → O06) 이면 걷지 않고, 확장 거리면 (배율 - 1) x 48px 만큼 덜 걷는다
func _start_shelf_move(act: Dictionary, meta: Dictionary) -> void:
	var takes: Array = meta.get("takes", [])
	var mul := 1.0
	if takes.is_empty():
		if ItemManager.carried_ids.is_empty():
			return
		if _open_remote():
			act["t"] = 0.0
			act["fn"] = Callable()
			return
		var first: ItemInstance = ItemManager.items[ItemManager.carried_ids[0]]
		for fs: FacilityState in s.shelves:
			if _has_free(fs):
				meta["fs"] = fs
				mul = store_mul(fs, str(first.data.item_id))
				break
		if mul > 1.0:
			if EconomyManager.v22_store_range_mul() > 1.0:
				s._stat("aug_C03")
			if AugmentV22Effects.store_mul(EconomyManager.held_ids(), _kinds(meta["fs"]), str(first.data.item_id)) > 1.0:
				s._stat("aug_O01_O04")
	else:
		var it: ItemInstance = takes[0]
		if it.state == ItemInstance.State.STORED:
			var fs: FacilityState = s.shelf_of(it)
			meta["fs"] = fs
			mul = take_mul(fs, it)
			if mul > 1.0:
				s._stat("aug_R03" if EconomyManager.v22_r03_mul(it) > 1.0 else "aug_O05")
	if mul > 1.0:
		var cut := StorageService.SHELF_RANGE * (mul - 1.0) / (MOVE_PX * float(meta["base"]))
		cut = minf(cut, float(act["t"]))
		act["t"] = float(act["t"]) - cut
		s._stat("range_saved_ms", int(cut * 1000.0))


## 원격 보관 가능 여부. 가정: 걷지 않고 보자기를 모두 비울 수 있을 때만 쓴다 (일부만 되면 어차피 걸어야 한다)
func _open_remote() -> bool:
	for fs: FacilityState in s.shelves:
		if EconomyManager.v22_m07_ready(fs.facility_id):
			var free := fs.max_items() - fs.total_items()
			for id in ItemManager.carried_ids:
				if free > 0:
					free -= 1
				elif _o07_alt(ItemManager.items[id], fs).is_empty():
					free = -1
					break
			if free >= 0:
				EconomyManager.v22_m07_remote = true
				remote = true
				s._stat("aug_M07")
				return true
	if not has("O06"):
		return false
	var room := {}
	for id in ItemManager.carried_ids:
		var ok := false
		for fs: FacilityState in s.shelves:
			var left: int = room.get(fs, fs.max_items() - fs.total_items())
			if left > 0 and EconomyManager.v22_o06_ok(fs, str(ItemManager.items[id].data.item_id)):
				room[fs] = left - 1
				ok = true
				break
		if not ok:
			return false
	remote = true
	s._stat("aug_O06")
	return true


func close_window() -> void:
	EconomyManager.v22_a06_hold = false
	if EconomyManager.v22_m07_remote:
		EconomyManager.v22_m07_done()
	remote = false


## 보관할 선반 순서: 평소에는 기존 전략 (앞 선반부터) 그대로, 원격이면 거리 제한이 풀린 선반만
func store_targets(item: ItemInstance) -> Array:
	if not remote:
		return s.shelves
	var out: Array = []
	for fs: FacilityState in s.shelves:
		if EconomyManager.v22_m07_session(fs.facility_id):
			out.append(fs)
			var alt := _o07_alt(item, fs)
			if not _has_free(fs) and not alt.is_empty():
				out.append(alt[0])
				s._stat("aug_O07")
		elif EconomyManager.v22_o06_ok(fs, str(item.data.item_id)):
			out.append(fs)
	return out


## O07 연결된 선반 (storage_room._v22_o07_alt)
func _o07_alt(item: ItemInstance, from: FacilityState) -> Array:
	if not has("O07"):
		return []
	var kind := str(item.data.item_id)
	var c := shelf_rect(from).get_center()
	var best: Array = []
	var best_d := INF
	for fs: FacilityState in s.shelves:
		if fs == from or not _kinds(fs).has(kind):
			continue
		for slot in fs.slot_count:
			if fs.slot_items[slot].size() < fs.slot_limit:
				var d := c.distance_to(shelf_rect(fs).get_center())
				if d < best_d:
					best_d = d
					best = [fs, slot]
				break
	return best


# ---------------- 직접 줍기와 추가 줍기 ----------------

## 줍기 동작 안의 걷기. 기존 동작 시간 안에 "멈춤 → 걷기" 가 있다고 보고, 증강으로 넓어진 범위만큼 덜 걷는 시간을 돌려준다
func _walk_to(it: ItemInstance, t: float) -> void:
	var d := pos.distance_to(it.world_position)
	var speed := _speed_px()
	var r1 := StorageService.pickup_range(EconomyManager.v22_item_pick_mul(it))
	var walk := minf(t, maxf(0.0, d - r1) / speed)
	if t - walk >= 0.25 and not _after_move:
		EconomyManager.v22_walk_sec = 0.0
	EconomyManager.v22_walk_sec += walk
	_after_move = false
	r1 = StorageService.pickup_range(EconomyManager.v22_item_pick_mul(it))  # 걷는 동안 M03 이 켜질 수 있다
	# r0: 게임 pickup_range 식에서 걸음 시간 항 (M03) 만 뺀 값. 나머지 항은 r1 과 같은 식을 쓴다 (모델링 근사 없음)
	var r0 := StorageService.PICKUP_RANGE * (minf(StorageService.pickup_multiplier() - EconomyManager.v22_pickup_bonus(), StorageService.PICKUP_MAX_MUL) + MagicService.pickup_mul() - 1.0 + (EconomyManager.v22_pickup_mul() - 1.0) + (EconomyManager.v22_item_pick_mul(it) - 1.0))
	if r1 > r0:
		var saved := minf(t, (maxf(0.0, d - r0) - maxf(0.0, d - r1)) / speed)
		refund += saved
		s._stat("range_saved_ms", int(saved * 1000.0))
		if EconomyManager.v22_pickup_bonus() > 0.0:
			s._stat("aug_M03")
		if EconomyManager.v22_item_pick_mul(it) > 1.0:
			s._stat("aug_C04")
	var to := it.world_position.move_toward(pos, minf(r1, d))
	_path(pos, pos, t - walk)
	_path(pos, to, walk)
	pos = to


## 직접 줍기 1개 (storage_room._pick_nearest · _click_pick). t = 이 줍기에 쓴 시간. 추가 줍기까지 처리하고 추가로 담긴 수를 돌려준다
func direct_pick(it: ItemInstance, t: float, click := false) -> int:
	if not ItemManager.has_room():
		return 0
	if not click:
		_walk_to(it, t)
	var tag := it.incident_id
	var a03 := EconomyManager.v22_timers.has("A03")
	if not ItemManager.try_pick_up(it, it.world_position):
		return 0
	s._stat("pick_direct")
	if not a03 and EconomyManager.v22_timers.has("A03"):
		s._stat("aug_A03")
	var before := ItemManager.carried_ids.size()
	_after_direct_pick(it, tag)
	return ItemManager.carried_ids.size() - before


func _after_direct_pick(it: ItemInstance, tag: int) -> void:
	var E := EconomyManager
	if E.v22_d03_ready and _hit("D03", _pick_from(_floor_by_distance(true), 1 << 30)) > 0:
		E.v22_d03_ready = false
	if E.v22_o02_pending() > 0 and _hit("O02", _pick_extra(E.v22_o02_pending())) > 0:
		E.v22_o02_done()
	if E.v22_a02_pending() > 0 and _hit("A02", _pick_extra(E.v22_a02_pending())) > 0:
		E.v22_a02_done()
	if has("C01") and ItemManager.has_room():
		var kind := str(it.data.item_id)
		_hit("C01", _pick_from(_floor_by_distance(false).filter(func(x: ItemInstance) -> bool: return str(x.data.item_id) == kind and StorageService.can_pick_up(x, pos, true)), 1))
	if has("M04") and E.v22_walking():
		_hit("M04", _pick_extra(2))
	if has("M06"):
		_hit("M06", _path_extra())
	if has("R02") and tag > 0:
		_hit("R02", _pick_extra(3, func(x: ItemInstance) -> bool: return x.incident_id == tag))


## 발동 기록: 실제로 처리한 수가 있을 때만 센다
func _hit(id: String, n: int) -> int:
	if n > 0:
		s._stat("aug_" + id)
		s._stat("aug_%s_n" % id, n)
	return n


## 바닥 물건 (주문서 제외) 을 가까운 순으로. guard: 진행 중 요청 물건 제외
func _floor_by_distance(guard: bool) -> Array:
	var out: Array = s._floor_items(true)
	if guard:
		out = out.filter(func(x: ItemInstance) -> bool: return not DungeonManager.is_protected(x))
	out.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.world_position.distance_to(pos) < b.world_position.distance_to(pos))
	return out


## 지금 줍기 범위 안의 물건을 최대 n개 (storage_room._v22_pick_extra)
func _pick_extra(n: int, pred: Callable = Callable()) -> int:
	return _pick_from(_floor_by_distance(true).filter(func(x: ItemInstance) -> bool:
		return StorageService.can_pick_up(x, pos, ItemManager.has_room()) and (not pred.is_valid() or pred.call(x))), n)


## 보조 줍기: 직접 집계 · 충전에서 빠진다
func _pick_from(cands: Array, n: int) -> int:
	var got := 0
	var prev := _aux_begin()
	for it: ItemInstance in cands:
		if got >= n or not ItemManager.has_room():
			break
		if ItemManager.try_pick_up(it, it.world_position):
			auto_ids[it.instance_id] = true
			got += 1
	ItemManager.action_source = prev
	s._stat("pick_aug", got)
	return got


## M06: 최근 3초 경로의 현재 줍기 범위 안 (DEC-08), 최근 위치 우선 최대 5개
## (storage_room._v22_m06_extra 와 같은 순서 · 배율 · 기준점: 주문서 제외, 선정과 실제 줍기가 같은 C04 배율, 경로 점에서 줍는다)
## 직접 줍기 뒤에만 호출된다 (_after_direct_pick), 그래서 C04 는 직접 맥락으로 본다
func _path_extra() -> int:
	var pts: Array = EconomyManager.v22_path_points()
	var cands: Array = []
	for it: ItemInstance in _floor_by_distance(true):
		if it.data.item_id == ScrollEffects.SCROLL_ITEM_ID:
			continue
		var mul := EconomyManager.v22_item_pick_mul(it)
		var reach := StorageService.pickup_range(mul)
		for i in pts.size():
			if it.world_position.distance_to(pts[i]) <= reach:
				cands.append([i, it, mul])
				break
	cands.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var got := 0
	var prev := _aux_begin()
	for c in cands:
		if got >= 5 or not ItemManager.has_room():
			break
		if ItemManager.try_pick_up(c[1], pts[c[0]], c[2]):
			auto_ids[c[1].instance_id] = true
			got += 1
	ItemManager.action_source = prev
	s._stat("pick_aug", got)
	return got


func _aux_begin() -> String:
	var prev: String = ItemManager.action_source
	ItemManager.action_source = "augment"
	return prev


## C06: 가득 찬 보자기로 바닥 물건 1개를 같은 종류가 든 칸으로 보낸다 (직접 획득 집계 없음). 보낸 물건이 있으면 true
func can_ship(it: ItemInstance) -> Array:
	for fs: FacilityState in s.shelves:
		for slot in fs.slot_count:
			if fs.slot_items[slot].size() < fs.slot_limit and ItemManager._slot_has_item_kind(fs, slot, str(it.data.item_id)):
				return [fs, slot]
	return []


func ship_one() -> bool:
	if not has("C06") or ItemManager.has_room():
		return false
	for it: ItemInstance in _floor_by_distance(false):
		if DungeonManager.is_protected(it):
			continue  # Space 자동 보관은 요청 보호 물건을 고르지 않는다 (DEC-18)
		var to := can_ship(it)
		if not to.is_empty() and ItemManager.floor_into(it, to[0], to[1]):
			pos = it.world_position
			_hit("C06", 1)
			s._stat("store_aug")
			return true
	return false


# ---------------- 직접 보관과 자동 보관 ----------------

## 끌기 한 번 (여러 개 고르기는 전체가 한 번): open 에서 시작 상태를 남기고, close 에서 자동 보관을 처리한다
func store_act(fn: Callable, meta: Dictionary) -> void:
	if meta["open"]:
		_batch = []
		_batch_full = not ItemManager.has_room()
		_batch_bag = ItemManager.carried_ids.duplicate()
		_batch_seen = {}
		_a06_was = EconomyManager.v22_a06_frac() > 0.0
	if not meta.get("skip", false):
		fn.call()
	if meta["close"]:
		_finish_batch()
	if meta["end"]:
		close_window()
		skip_store = 0


## 보자기 → 선반 직접 보관 1개
func place(id: int, fs: FacilityState, slot: int) -> bool:
	if not ItemManager.place_carried(id, fs, slot)["ok"]:
		return false
	var item: ItemInstance = ItemManager.items[id]
	item.incident_id = 0
	s._stat("store_direct")
	_batch.append([fs, slot, str(item.data.item_id), _c05_fires(id, fs, slot), EconomyManager.v22_a05_fire])
	a01_apply()
	return true


## 고른 물건을 모두 직접 보관한 뒤: C05 → A05 → C07 (storage_room 의 보관 처리 순서)
func _finish_batch() -> void:
	if _batch.is_empty():
		return
	var before := ItemManager.carried_ids.size()
	for e: Array in _batch:
		if e[3]:
			_c05_extra(e[0], e[1], e[2])
		EconomyManager.v22_a05_fire = false
		if e[4]:
			_a05_extra(e[0])
	if has("C07") and _batch_full:
		_c07_extra(_batch[0][0])
	if not _a06_was and EconomyManager.v22_a06_frac() > 0.0:
		EconomyManager.v22_a06_hold = true  # 창을 닫을 때 (끌기 묶음 끝) 풀린다
		s._stat("aug_A06")
	skip_store += before - ItemManager.carried_ids.size()
	_batch = []


## 앞선 발동의 추가 보관 몫에 드는 고른 물건은 C05 를 다시 발동시키지 않는다 (storage_room._v22_c05_fires)
func _c05_fires(id: int, fs: FacilityState, slot: int) -> bool:
	if not has("C05"):
		return false
	var key := "%s:%d" % [fs.facility_id, slot]
	if not _batch_seen.has(key):
		_batch_seen[key] = fs.slot_limit - fs.slot_items[slot].size() + 1
	if _batch_seen.has(id) or _batch_seen[key] <= 0:
		return false
	_batch_seen[id] = true
	var share := mini(AugmentV22Effects.C05_EXTRA, fs.max_items() - fs.total_items())
	var n := 0
	for other: int in _batch_bag:
		if n >= share:
			break
		if not _batch_seen.has(other) and ItemManager.items[other].data.item_id == ItemManager.items[id].data.item_id:
			_batch_seen[other] = true
			n += 1
	_batch_seen[key] -= 1 + n
	return true


func _c05_extra(fs: FacilityState, slot: int, kind: String) -> void:
	var n := 0
	var prev := _aux_begin()
	for id in ItemManager.carried_ids.duplicate():
		if n >= AugmentV22Effects.C05_EXTRA:
			break
		if str(ItemManager.items[id].data.item_id) != kind:
			continue
		var order: Array = [slot]
		for k in fs.slot_count:
			if k != slot:
				order.append(k)
		for k in order:
			if ItemManager.place_carried(id, fs, k).get("ok", false):
				n += 1
				break
	ItemManager.action_source = prev
	s._stat("store_aug", _hit("C05", n))


## 같은 종류가 있는 선반에서 넣을 칸: 같은 종류만 든 칸 → 빈칸, 없으면 -1 (storage_room._sort_slot)
func sort_slot(fs: FacilityState, kind: String) -> int:
	if not _kinds(fs).has(kind):
		return -1
	var empty := -1
	for slot in fs.slot_count:
		var held: Array = fs.slot_items[slot]
		if held.is_empty():
			if empty < 0:
				empty = slot
		elif held.size() < fs.slot_limit and held.all(func(id: int) -> bool: return str(ItemManager.items[id].data.item_id) == kind):
			return slot
	return empty


## C07: 같은 종류가 이미 있고 넣을 칸도 있는 가까운 선반 최대 2곳에 최대 8개. 요청 물건은 남긴다
func _c07_extra(from: FacilityState) -> void:
	var free: Array = ItemManager.carried_items().filter(func(it: ItemInstance) -> bool: return not s._quest_wants(it))
	var c := shelf_rect(from).get_center()
	var targets: Array = s.shelves.filter(func(fs: FacilityState) -> bool:
		return fs != from and free.any(func(it: ItemInstance) -> bool: return sort_slot(fs, str(it.data.item_id)) >= 0))
	targets.sort_custom(func(a: FacilityState, b: FacilityState) -> bool: return shelf_rect(a).get_center().distance_to(c) < shelf_rect(b).get_center().distance_to(c))
	targets = targets.slice(0, 2)
	var n := 0
	var prev := _aux_begin()
	for it: ItemInstance in free:
		if n >= 8:
			break
		if _place_in(it, targets):
			n += 1
	ItemManager.action_source = prev
	s._stat("store_aug", _hit("C07", n))


## 같은 종류만 든 칸을 먼저 모두 보고, 그다음 빈칸 (storage_room._v22_place_in_targets)
func _place_in(it: ItemInstance, targets: Array) -> bool:
	for same in [true, false]:
		for fs: FacilityState in targets:
			var slot := sort_slot(fs, str(it.data.item_id))
			if slot < 0 or (same and fs.slot_items[slot].is_empty()):
				continue
			if ItemManager.place_carried(it.instance_id, fs, slot).get("ok", false):
				return true
	return false


## D04: 보자기 물건을 같은 종류가 있는 선반에 가까운 순으로. 요청 물건과 실패한 물건은 보자기에 남는다
func sort_bag() -> void:
	var near := shelves_by_distance(pos)
	var n := 0
	var prev := _aux_begin()
	for id: int in ItemManager.carried_ids.duplicate():
		var it: ItemInstance = ItemManager.items[id]
		if s._quest_wants(it):
			continue
		for fs: FacilityState in near:
			var slot := sort_slot(fs, str(it.data.item_id))
			if slot >= 0 and ItemManager.place_carried(id, fs, slot).get("ok", false):
				n += 1
				break
	ItemManager.action_source = prev
	s._stat("store_aug", _hit("D04", n))


func _storable_floor() -> Array:
	return s._floor_items(true).filter(func(it: ItemInstance) -> bool: return not DungeonManager.is_protected(it) and not s._quest_wants(it))


func _floor_to_shelf(it: ItemInstance, targets: Array) -> bool:
	var prev := _aux_begin()
	var ok := false
	for fs: FacilityState in targets:
		var slot := sort_slot(fs, str(it.data.item_id))
		if slot >= 0 and ItemManager.floor_into(it, fs, slot):
			it.incident_id = 0
			ok = true
			break
	ItemManager.action_source = prev
	return ok


## A05: 8번째 신규 직접 보관 선반에 있는 종류의 바닥 물건을 선반과 가까운 순으로 들어갈 만큼
func _a05_extra(fs: FacilityState) -> void:
	var cands := _storable_floor()
	cands.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return _shelf_dist(a.world_position, fs) < _shelf_dist(b.world_position, fs))
	var n := 0
	for it: ItemInstance in cands:
		if _floor_to_shelf(it, [fs]):
			n += 1
	if n == 0:
		EconomyManager.v22_a05_refund()  # 보관한 물건이 없으면 횟수를 쓰지 않는다 (DEC-16)
	s._stat("store_aug", _hit("A05", n))


# ---------------- 마법 ----------------

## 마법을 실제로 쓴 뒤 (storage_room.use_active_skill). 대시는 A02 만 해당한다
func after_cast(id: String) -> void:
	s._stat("cast_" + id)
	EconomyManager.v22_a02_arm()
	if id == "dash":
		return
	if has("A04"):
		var prev: String = EconomyManager.v22_a04_last
		EconomyManager.v22_a04_last = id
		if prev != "" and prev != id and float(cooldown(prev)[0]) > 0.0:
			_count_cut("A04", cut_cd(prev, float(cooldown(prev)[1]) * 0.2))
	if EconomyManager.v22_a07_on_cast():
		_a07_resonate()


## [남은 대기시간, 전체 대기시간]. 같은 아이템 찾기는 시뮬레이터가 쓰지 않아 늘 0
func cooldown(id: String) -> Array:
	match id:
		"auto_pick":
			return [s.auto_cd, MetaService.auto_pick_cooldown()]
		"auto_sort":
			return [s.sort_cd, MetaService.auto_sort_cooldown()]
		"time_stop":
			return [DungeonManager.stop_cd, DungeonManager.time_stop_cooldown()]
	return [0.0, MetaService.find_same_cooldown()]


## A01 · A04 공용: 누적 상한 없음 (DEC-04), 0 아래로 내려가지 않는다
func cut_cd(id: String, amount: float) -> float:
	var info := cooldown(id)
	var cut := minf(amount, float(info[0]))
	if cut <= 0.0:
		return 0.0
	match id:
		"auto_pick":
			s.auto_cd = maxf(0.0, s.auto_cd - cut)
		"auto_sort":
			s.sort_cd = maxf(0.0, s.sort_cd - cut)
		"time_stop":
			DungeonManager.stop_cd = maxf(0.0, DungeonManager.stop_cd - cut)
	return cut


func _count_cut(id: String, sec: float) -> void:
	if sec > 0.0:
		s._stat("aug_" + id)
		s._stat("cd_cut_ms", int(sec * 1000.0))


func a01_apply() -> void:
	while EconomyManager.v22_a01_bonus > 0:
		EconomyManager.v22_a01_bonus -= 1
		var best := ""
		var best_rem := 0.0
		for id in MAGICS:
			if float(cooldown(id)[0]) > best_rem:
				best_rem = float(cooldown(id)[0])
				best = id
		if best == "":
			EconomyManager.v22_a01_bonus = 0
			return
		_count_cut("A01", cut_cd(best, 2.0))


## A07: 먼저 생긴 바닥 물건부터 최대 10개를 물건과 가까운 선반 순으로
func _a07_resonate() -> void:
	var cands := _storable_floor()
	cands.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.instance_id < b.instance_id)
	var n := 0
	for it: ItemInstance in cands:
		if n >= 10:
			break
		if _floor_to_shelf(it, shelves_by_distance(it.world_position)):
			n += 1
	if n == 0:
		EconomyManager.v22_a07_refund()  # DEC-16
	s._stat("store_aug", _hit("A07", n))


# ---------------- 긴급 요청 자동 전달 (dungeon_ui) ----------------

## 요청이 열린 순간 1회: D02 (보자기 1개) → D07 (선반에서 시작 시점의 연속 성공 - 1 개). 이 요청에만 전달한다
func on_quest_opened() -> void:
	if not EconomyManager.v22_mode or not DungeonManager.quests.is_active():
		return
	var quest: Quest = DungeonManager.quests.quest
	var left := EconomyManager.v22_d07_allowance()
	if has("D02"):
		_d02(quest)
	if left > 0:
		_d07(quest, left)


func _d02(quest: Quest) -> void:
	for line: Dictionary in quest.lines:
		for id: int in ItemManager.carried_ids:
			var it: ItemInstance = ItemManager.items[id]
			if QuestRules.line_matches(str(line["item_kind"]), it.data):
				if s._quest_wants(it):
					ItemManager.carried_ids.erase(id)
					_send("D02", it)
				return


func _d07(quest: Quest, left: int) -> void:
	var near := shelves_by_distance(pos)
	for line: Dictionary in quest.lines:
		while left > 0 and quest.status == Quest.Status.ACTIVE and int(line["delivered"]) < int(line["required"]):
			var it := _first_stored(near, str(line["item_kind"]))
			if it == null or not deliver_stored("D07", it):
				break
			left -= 1


func _first_stored(near: Array, kind: String) -> ItemInstance:
	for fs: FacilityState in near:
		for slot: Array in fs.slot_items:
			for id: int in slot:
				if QuestRules.line_matches(kind, ItemManager.items[id].data):
					return ItemManager.items[id]
	return null


## D06 · D07: 선반의 요청 물건 1개를 보자기 없이 전달한다 (아직 모자란 물건만)
func deliver_stored(aug_id: String, it: ItemInstance) -> bool:
	if it.state != ItemInstance.State.STORED or DungeonManager.flow.state == DungeonFlow.State.GAME_OVER or not s._quest_wants(it):
		return false
	if not s.shelf_of(it).remove(it):
		return false
	it.facility_id = ""
	it.slot_index = -1
	_send(aug_id, it)
	return true


func _send(aug_id: String, it: ItemInstance) -> void:
	_hit(aug_id, 1)
	s._stat("deliver_aug")
	DungeonManager.put_in_delivery(it)


# ---------------- 쓰러짐 ----------------

## R04: 떨어진 물건을 가까운 순으로 최대 5개 보자기에 담는다 (요청 보호 물건 제외)
func rescue(fallen: Array) -> void:
	if not has("R04"):
		return
	var cands := fallen.filter(func(it: ItemInstance) -> bool: return not DungeonManager.is_protected(it))
	cands.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.world_position.distance_to(pos) < b.world_position.distance_to(pos))
	_hit("R04", _pick_from(cands, 5))
