# 밸런스 시뮬레이터 (패르소나 캠페인). 실제 게임 코드 (DungeonManager · DungeonFlow · QuestController · VillageFlow ·
# EconomyManager · MetaService · ItemManager · MagicService) 를 그대로 부르고, 화면 (dungeon_ui · storage_room) 이 하던
# 순서만 옮겨 적었다. 플레이어 행동은 tools/balance/personas.json 의 값으로 흉내 낸다.
# 실행: tools/balance/run_balance.gd (README: tools/balance/README.md)
extends Node

const DT := 0.25
const GAP_SEC := DungeonFlow.BATTLE_GAP_SECONDS
const MAX_RUNS := 50
const MAX_RUN_SECONDS := 4.0 * 3600.0
const POTIONS := ["potion_hp", "potion_hp_m", "potion_hp_l"]

var P: Dictionary = {}
var rng := RandomNumberGenerator.new()
var shelves: Array = []
var _data_cache := {}

# 플레이어
var queue: Array = []
var cur: Dictionary = {}
var interrupt := false
var loc := "center"
var _plan_loc := "center"
var k := 0
var tidy_ops := 0
var trip := ""
var trip_stored := false
var reserved := {}
var find_memo := {}
var auto_cd := 0.0
var sort_cd := 0.0

# 화면 흐름
var phase := "dungeon"
var battle_len := 0.0
var battle_timer := 0.0
var gap_timer := 0.0
var village_pending := 0.0
var village: VillageFlow = null
var sell_left := {}
var sell_spent := 0.0
var sell_budget := 0.0
var run_clock := 0.0
var cur_qtype := ""

# 기록
var S := {}
var run_log: Array = []

## 증강 V2.2 의 화면 쪽 처리 (FINAL-04)
var aug: RefCounted = load("res://tools/balance/sim_augments.gd").new(self)
## 증강을 어떻게 얻는지: "natural" (게임 회차 · 후보에서 선택, 기본) · "none" (선택하지 않음) · "forced" (forced 목록을 판 시작 때 부여, 검증용)
var aug_mode := "natural"
var forced: Array = []

func setup(persona: Dictionary) -> void:
	P = persona
	DungeonManager.intake_ready.connect(_on_intake)
	DungeonManager.hero_collapsed.connect(_on_collapsed)
	DungeonManager.floor_overflow_reached.connect(func(_n: int) -> void: _end_run("over"))
	DungeonManager.village_visit_ready.connect(_on_village_visit)
	DungeonManager.dungeon_completed.connect(_on_dungeon_completed)
	DungeonManager.run_cleared.connect(func() -> void: MagicService.clear(); _end_run("cleared"))
	DungeonManager.quest_started.connect(_on_quest_started)
	DungeonManager.last_chance_started.connect(func(_sec: float) -> void: _stat("aug_R06"))
	DungeonManager.last_chance_ended.connect(func(ok: bool) -> void: _stat("r06_survived" if ok else "r06_lost"))
	DungeonManager.quest_opened.connect(aug.on_quest_opened)  # D02 · D07 (dungeon_ui 와 같은 신호)
	DungeonManager.quest_result.connect(_on_quest_result)
	DungeonManager.sp_granted.connect(_on_sp_granted)
	DungeonManager.boss_started.connect(func() -> void: tidy_ops += 1)
	DungeonManager.midboss_started.connect(func() -> void: tidy_ops += 1)


func _item_data(id: String) -> ItemData:
	if not _data_cache.has(id):
		_data_cache[id] = load("res://data/items/%s.tres" % id)
	return _data_cache[id]


func _stat(key: String, n: int = 1) -> void:
	S[key] = int(S.get(key, 0)) + n


# ---------------- 캠페인 ----------------

## 캠페인 하나: 환생 0 · 포인트 0 · 스킬 없음에서 던전 10 클리어 또는 MAX_RUNS 판까지
## MODE=first (기본): 최초 D10 클리어에서 끝. MODE=continue: 클리어 후에도 계속 (환생 · 정산 · 재도전), 전체 콘텐츠 완료 (엔딩 8종 + 영구 스킬 27종) 또는 상한 MAX_RUNS 까지
var mode := "first"
var completed_sec := -1.0
const ALL_ENDINGS := ["G00", "N00", "H01", "H02", "H03", "H04", "H05", "T00"]


## 측정 지표 (BAL-01-03-R01): 최초 달성 시점 (누적 모델 시간 · 판 수). 같은 지표는 한 번만 기록
var milestones := {}
const HIDDEN_IDS := ["H01", "H02", "H03", "H04", "H05"]


func _milestones_check(sec: float, cleared_now: bool, runs: int) -> void:
	var owned := MetaService.codex_endings
	var checks := {
		"first_d10": cleared_now,
		"hidden_all": _has_all(owned, HIDDEN_IDS),
		"true_end": "T00" in owned,
		"all_endings": _has_all(owned, ALL_ENDINGS),
		"skills_all": _skills_all(),
		"complete": _all_done(),
	}
	for key in checks.keys():
		if bool(checks[key]) and not milestones.has(key):
			milestones[key] = {"sec": sec, "runs": runs}


func _has_all(owned: Array, ids: Array) -> bool:
	for e in ids:
		if not (e in owned):
			return false
	return true


func _skills_all() -> bool:
	for sk in MetaService.SKILLS:
		if MetaService.level(sk["id"]) <= 0:
			return false
	return true


func _all_done() -> bool:
	for e in ALL_ENDINGS:
		if not (e in MetaService.codex_endings):
			return false
	for sk in MetaService.SKILLS:
		if MetaService.level(sk["id"]) <= 0:
			return false
	return true


func run_campaign(seed_value: int) -> Dictionary:
	completed_sec = -1.0
	rng.seed = seed_value
	seed(seed_value)
	MetaService.reset_all()
	k = 0
	endings_first = {}
	milestones = {}
	S = {}
	run_log = []
	_income = []
	_save_streak = 0
	_save_count = {}
	var order: Array = (P["skills"] as Array).duplicate()
	var rest: Array = []
	for s in MetaService.SKILLS:
		if not order.has(s["id"]):
			rest.append(s["id"])
	_shuffle(rest)
	order.append_array(rest)
	var total_sec := 0.0
	var cleared := false
	for r in MAX_RUNS:
		var res := _run_one(seed_value * 100 + r)
		total_sec += float(res["sec"])
		run_log.append(res)
		var grants := _ending_grants(res["result"])
		for e in grants.get("endings", []):
			if not endings_first.has(e):
				endings_first[e] = total_sec
		var points_before := MetaService.points
		res["run_sp"] = EconomyManager.run_sp
		res["rebirth_pts"] = EconomyManager.run_rebirth
		res["src"] = src.duplicate()
		MetaService.bank(EconomyManager.run_sp, EconomyManager.run_id, EconomyManager.run_rebirth, false, grants)
		res["sp"] = MetaService.points - points_before  # 이 판에서 영구 적립한 SP (보너스 · 환생 포함, TRACE 용)
		EconomyManager.set_run_sp(0)
		EconomyManager.run_rebirth = 0
		if res["result"] == "cleared":
			cleared = true
		else:
			k += 1
		_income.append(float(res["sp"]))
		_buy_skills(order)
		res["buy"] = last_buy.duplicate(true)
		res["levels"] = MetaService.levels.duplicate()
		_milestones_check(total_sec, cleared, run_log.size())
		if mode == "continue" and completed_sec < 0.0 and _all_done():
			completed_sec = total_sec
		if mode == "continue":
			if completed_sec >= 0.0:
				break
		elif cleared:
			break
	var lv := 0
	for s in MetaService.SKILLS:
		lv += MetaService.level(s["id"])
	return {"cleared": cleared, "runs": run_log.size(), "rebirths": k, "hours": total_sec / 3600.0, "skill_levels": lv, "log": run_log.duplicate(), "stats": S.duplicate(), "endings_first": endings_first.duplicate(), "milestones": milestones.duplicate(), "completed_hours": completed_sec / 3600.0 if completed_sec >= 0.0 else -1.0, "mode": mode, "cap_reached": mode == "continue" and completed_sec < 0.0}


## 엔딩 판정 (BAL-01-03-R01): 게임 정산과 같은 EndingRules.evaluate · plan 을 쓴다. 조건 · 수치는 건드리지 않는다.
## 가정 (승인 대상): 후보가 2개 이상이면 우선순위 순서 첫 번째를 고른다 (게임은 플레이어가 고른다)
## 엔딩 최초 획득 시점은 endings_first 에 누적 모델 시간 (초) 으로 남긴다
var endings_first := {}


func _ending_grants(result: String) -> Dictionary:
	var outcome := "clear" if result == "cleared" else ("gameover" if result == "over" else "abandon")
	var ev := EndingRules.evaluate({
		"outcome": outcome,
		"debug": false,
		"run_stats": EconomyManager.run_stats,
		"ending": EconomyManager.ending.to_dict(),
		"owned": MetaService.codex_endings.duplicate(),
		"fragments": MetaService.ending_fragments.duplicate(),
	})
	var cands: Array = ev.get("candidates", [])
	var sel := "" if cands.is_empty() else str(cands[0])
	var plan := EndingRules.plan(ev, sel, MetaService.codex_endings, MetaService.ending_fragments)
	var g_end: Array = plan["endings"]
	# 진엔딩 (T00): 자격 충족 후 확정 흐름은 자동 확정으로 가정한다 (INTRO → REQUEST → CONFIRMED 를 건너뜀, 승인 대상)
	if outcome == "clear" and TrueEnding.eligible(MetaService.codex_endings, outcome, false) and not ("T00" in g_end):
		g_end.append_array(TrueEnding.grant_for(TrueEnding.CONFIRMED, MetaService.codex_endings, false))
	return {"endings": g_end, "fragments": plan["fragments"]}


func _shuffle(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Variant = a[i]
		a[i] = a[j]
		a[j] = t


# ---------------- 영구 스킬 구매 정책 (SKILL-BALANCE-01-PERSONA-01) ----------------
## P["buy_policy"]: cheapest (초보) · balanced (일반) · efficient (숙련). 구매 자체는 게임의 MetaService.upgrade 를 쓴다.
## 공통: 최대 전 · 선행 충족인 모든 스킬이 후보, 살 수 없는 후보는 다른 후보를 막지 않고, 하나 살 때마다 다시 평가한다.
## 난수를 쓰지 않는다 (같은 상태면 같은 구매). P["skills"] 는 선호 순서이고 동점 · 가중에만 쓴다.
## 숙련의 점수 = (1 / 최대 레벨) x 선호 가중 (1 ~ 2) x 시너지 (1.25) / 비용. 레벨마다 표 값이 같은 폭으로 늘어
## 한 레벨을 그 스킬 전체 효과의 1 / 최대 레벨로 본다. 스킬끼리의 성능을 비교하는 수치가 아니다.
const SAVE_RATIO := 1.25      # 저축 조건: 못 사는 후보의 점수가 살 수 있는 최선의 이 배 이상
const SAVE_STREAK_MAX := 2    # 아무것도 안 사고 저축하는 판은 연속 이만큼까지
const SYNERGY_MUL := 1.25
const SYNERGY := [["speed", "light_step", "swift_delivery", "sort_master"], ["time_bonus", "boss_time", "time_stop"], ["fail_limit", "floor_skill", "temp_store", "guard"], ["bag_skill", "shelf_skill", "slot_skill"]]

var _income: Array = []      # 지난 판의 적립 SP (과거만 본다)
var _save_streak := 0
var _save_count := {}          # "id:레벨" 별 저축 횟수 (같은 목표는 SAVE_STREAK_MAX 번까지)
var last_buy := {}           # 직전 구매 단계 기록 {"bought": [[id, 레벨, 비용]], "saved": {} 또는 저축 근거}


func _candidates() -> Array:
	var out: Array = []
	for sk in MetaService.SKILLS:
		var id := str(sk["id"])
		if MetaService.next_cost(id) >= 0 and MetaService.requirement_met(id):
			out.append(id)
	return out


func _rank(pref: Array, id: String) -> int:
	var i := pref.find(id)
	return i if i >= 0 else pref.size()


## 숙련: 아직 없는 스킬은 그 뒤에 잠긴 선호 스킬의 순위를 물려받는다 (선행 해금 고려)
func _unlock_rank(pref: Array, id: String) -> int:
	var best := _rank(pref, id)
	if MetaService.level(id) == 0:
		for sk in MetaService.SKILLS:
			var child := str(sk["id"])
			if str(sk.get("requires")) == id and MetaService.level(child) == 0:
				best = mini(best, _unlock_rank(pref, child))
	return best


## 클수록 먼저 산다
func _score(pref: Array, id: String) -> float:
	var cost := float(MetaService.next_cost(id))
	var n := maxf(1.0, float(pref.size()))
	match str(P.get("buy_policy", "cheapest")):
		"balanced":
			return 1.0 / (cost * (1.0 + _rank(pref, id) / n))
		"efficient":
			var share := 1.0 / (MetaService.skill(id)["costs"] as Array).size()
			var weight := 1.0 + (n - _unlock_rank(pref, id)) / n
			var synergy := 1.0
			for group: Array in SYNERGY:
				if id in group and group.any(func(x: String) -> bool: return x != id and MetaService.level(x) > 0):
					synergy = SYNERGY_MUL
			return share * weight * synergy / cost
		_:
			return -(cost * 1000.0 + _rank(pref, id))  # 가격 우선, 동일 가격이면 선호 순


func _best(pref: Array, ids: Array) -> String:
	var best := ""
	var best_score := -INF
	for id: String in ids:
		var v := _score(pref, id)
		if v > best_score or (v == best_score and _rank(pref, id) < _rank(pref, best)):
			best = id
			best_score = v
	return best


func _buy_skills(pref: Array) -> void:
	var bought: Array = []
	var saved := {}
	while true:
		var all := _candidates()
		var can: Array = all.filter(func(id: String) -> bool: return MetaService.next_cost(id) <= MetaService.points)
		if can.is_empty():
			break
		var pick := _best(pref, can)
		# 전략적 저축 (숙련만): 다음 판 예상 수입 (지난 3판 평균) 안에 살 수 있는 훨씬 나은 후보가 있을 때
		if str(P.get("buy_policy", "")) == "efficient" and not _income.is_empty() and _save_streak < SAVE_STREAK_MAX:
			var goal := _best(pref, all)
			var recent := _income.slice(maxi(0, _income.size() - 3))
			var expected := float(recent.reduce(func(acc: float, x: float) -> float: return acc + x, 0.0)) / recent.size()
			var key := "%s:%d" % [goal, MetaService.level(goal) + 1]
			if goal != pick and int(_save_count.get(key, 0)) < SAVE_STREAK_MAX and MetaService.next_cost(goal) > MetaService.points and MetaService.next_cost(goal) <= MetaService.points + expected \
					and _score(pref, goal) >= SAVE_RATIO * _score(pref, pick):
				saved = {"target": goal, "level": MetaService.level(goal) + 1, "cost": MetaService.next_cost(goal), "points": MetaService.points,
					"expected": expected, "ratio": _score(pref, goal) / _score(pref, pick), "instead_of": pick}
				_save_count[key] = int(_save_count.get(key, 0)) + 1
				break
		var cost := MetaService.next_cost(pick)
		if not MetaService.upgrade(pick):
			break
		bought.append([pick, MetaService.level(pick), cost])
	_save_streak = 0 if saved.is_empty() or not bought.is_empty() else _save_streak + 1
	last_buy = {"bought": bought, "saved": saved, "points_left": MetaService.points}



# ---------------- 판 하나 ----------------

func _run_one(seed_value: int) -> Dictionary:
	ItemManager.reset_run()
	EconomyManager.rng.seed = seed_value + 1
	EconomyManager.reset_run(true)  # V2.2 (게임 dungeon_ui.gd:107 과 같은 모드, BAL-01-03-R01)
	DungeonManager.rng.seed = seed_value + 2
	DungeonManager.reset_run()
	MagicService.clear()
	_placed_clock = []
	_sort_until = -1.0
	_dash_ready_at = 0.0
	_light_until = -1.0
	shelves = []
	for i in RoomLike.START_SHELVES + MetaService.level("shelf_skill"):
		add_shelf()
	var extra := mini(int(P["prof"]["slot_max"]), k / int(P["prof"]["slot_per"]))
	for i in extra:
		add_slot_next()
	village = VillageFlow.new(DungeonManager.delivery, func(it: ItemInstance) -> void: it.state = ItemInstance.State.INCOMING)
	village.sp_granted.connect(func(n: int) -> void: _src("sell", n))
	src = {}
	queue = []
	cur = {}
	interrupt = false
	loc = "center"
	tidy_ops = 0
	trip = ""
	reserved = {}
	find_memo = {}
	auto_cd = 0.0
	sort_cd = 0.0
	run_clock = 0.0
	floor_max = 0
	aug.reset(seed_value + 3)
	if aug_mode == "forced":
		for id in forced:
			EconomyManager.choose_augment(str(id), ItemManager, self)
	phase = "dungeon"
	_start_dungeon(1)
	while phase != "over" and phase != "cleared" and run_clock < MAX_RUN_SECONDS:
		_tick()
	if phase != "over" and phase != "cleared":
		phase = "over"
	return {"result": phase, "dungeon": DungeonManager.flow.dungeon_no, "sec": run_clock, "k": k, "battle": DungeonManager.flow.battle_index, "boss": DungeonManager.flow.is_any_boss_battle(), "floor_max": floor_max, "held": EconomyManager.held_ids()}


func _end_run(result: String) -> void:
	if phase == "over" or phase == "cleared":
		return
	phase = result
	if result == "over":
		_stat("over_d%d" % DungeonManager.flow.dungeon_no)


var floor_max := 0


func _tick() -> void:
	run_clock += DT
	auto_cd = maxf(0.0, auto_cd - DT)
	sort_cd = maxf(0.0, sort_cd - DT)
	_player(DT)
	if phase == "over" or phase == "cleared":
		return
	EconomyManager.v22_tick(DT)  # 증강 지속시간 · 대기시간 전체 (게임은 플레이어 틱이 부른다)
	floor_max = maxi(floor_max, DungeonManager.floor_count())
	var r05 := EconomyManager.v22_r05_left() > 0.0
	DungeonManager._process(DT)
	if not r05 and EconomyManager.v22_r05_left() > 0.0:
		_stat("aug_R05")
	MagicService._process(DT)
	if phase == "over" or phase == "cleared":
		return
	match phase:
		"village_pending":
			village_pending -= DT
			if village_pending <= 0.0:
				_open_village()
		"village":
			village.tick(DT)
			sell_spent += DT
			if village.state == VillageFlow.State.SELL and sell_spent >= sell_budget:
				village.finish_now()
			if village.state == VillageFlow.State.DONE:
				_finish_village()
		"dungeon":
			# 긴급 요청 중 · 시간 정지 중에는 전투 · 쉬는 시간이 멈춘다 (dungeon_ui 와 같음)
			if DungeonManager.quests.is_active() or _time_stopped() or EconomyManager.v22_r06_active:
				return
			DungeonManager.intake_tick(DT)  # R05 (dungeon_ui 와 같음)
			var flow := DungeonManager.flow
			if flow.state == DungeonFlow.State.IN_BATTLE:
				battle_timer -= DT
				DungeonManager.battle_tick(battle_len - battle_timer)
				if battle_timer <= 0.0:
					DungeonManager.finish_battle()
					gap_timer = GAP_SEC
			elif flow.state == DungeonFlow.State.READY:
				gap_timer -= DT
				if gap_timer <= 0.0:
					_begin_battle()


func _start_dungeon(no: int) -> void:
	DungeonManager.start_dungeon(no)
	reserved = {}
	phase = "dungeon"
	var kit: Array = DungeonFlow.start_drop(no)
	var count := DungeonFlow.start_drop_count(no)
	if count > 0:
		DungeonManager.request_intake(count, kit)
	_begin_battle()


func _begin_battle() -> void:
	DungeonManager.start_battle()
	battle_len = DungeonManager.flow.battle_seconds()
	battle_timer = battle_len
	if P["tidy"] == "regular":
		tidy_ops = mini(tidy_ops + 1, int(P["tidy_cap"]))


# ---------------- 게임 신호 (dungeon_ui 와 같은 처리) ----------------

func _on_intake(count: int, kinds: Array) -> void:
	var pool: Array = DungeonManager.flow.intake_pool()
	var ids: Array = []
	for i in count:
		if i >= kinds.size() and ScrollEffects.is_scroll_roll(rng):
			ids.append(ScrollEffects.SCROLL_ITEM_ID)
		else:
			ids.append(kinds[i] if i < kinds.size() else pool[rng.randi_range(0, pool.size() - 1)])
	var flow := DungeonManager.flow
	var intake_ids: Array = DungeonRules.ensure_potion(ids, DungeonRules.potion_for(flow.dungeon_no), flow.intake_potions(ids.size()))
	EconomyManager.stat_add("intake", intake_ids.size())
	for id in intake_ids:
		ItemManager.create_item(_item_data(id), flow.dungeon_no).world_position = aug.spot()
	tidy_ops = mini(tidy_ops + 1, int(P["tidy_cap"]))


func _on_collapsed(_count: int) -> void:
	_stat("collapse")
	# 기적의 보호막: 판당 최초 긴급 실패의 낙하만 막는다 (dungeon_ui 와 같은 순서)
	if _try_guard():
		_stat("guard")
		return
	var stored: Array = []
	for item: ItemInstance in ItemManager.items.values():
		if item.state == ItemInstance.State.STORED:
			stored.append(item)
	_shuffle(stored)
	var n := int(round(stored.size() * MetaService.collapse_drop_ratio()))
	if n > 0 and EconomyManager.v22_r07_try():
		_stat("aug_R07")
		return  # R07 (dungeon_ui 와 같음)
	var fallen: Array = []
	var skip := int(floor(n * float(P["collapse_skip"])))
	for i in n:
		var item: ItemInstance = stored[i]
		if StorageService.take_out(item, shelf_of(item)):
			StorageService.drop_at_feet(item, aug.spot())
			item.incident_id = DungeonManager.failures.count  # R02 사고 표시 (dungeon_ui 와 같음)
			fallen.append(item)
			_stat("collapse_items")
			if i < skip:
				reserved[item.instance_id] = true
	for item: ItemInstance in ItemManager.items.values():
		if item.state == ItemInstance.State.INCOMING:
			item.world_position = aug.spot()  # 바닥 전체를 다시 섞는다 (dungeon_ui 와 같음)
	aug.rescue(fallen)  # R04


func _on_village_visit() -> void:
	MagicService.clear()
	phase = "village_pending"
	village_pending = 2.5


func _on_dungeon_completed(_no: int) -> void:
	MagicService.clear()
	reserved = {}
	if aug_mode == "natural":
		_buy_augment()


## 신규 스킬 호출은 게임 빌드에 함수가 있을 때만 (기준 빌드와 같은 시뮬레이터를 쓰기 위함)
func _time_stopped() -> bool:
	return DungeonManager.has_method("time_stopped") and DungeonManager.time_stopped()


func _try_guard() -> bool:
	return DungeonManager.has_method("try_guard") and DungeonManager.try_guard()


func _has_time_stop() -> bool:
	return MetaService.has_method("has_time_stop") and MetaService.has_time_stop()


func _on_quest_started() -> void:
	var flow := DungeonManager.flow
	# 시간 정지: 요청이 시작될 때 persona 확률로 쓴다 (쿨타임 · 보스 절반은 DungeonManager 가 적용)
	if _has_time_stop() and rng.randf() < float(P.get("time_stop_use", 0.0)) and DungeonManager.use_time_stop():
		_stat("time_stop")
		aug.after_cast("time_stop")
	cur_qtype = "boss" if flow.is_boss_battle() else ("midboss" if flow.is_midboss_battle() else "normal")
	_stat("q_%s" % cur_qtype)
	var pot := DungeonRules.potion_for(flow.dungeon_no)
	for l: Dictionary in DungeonManager.quests.quest.lines:
		if l["item_kind"] == pot:
			_stat("potion_req_%d" % int(l["required"]))
	interrupt = true


## 판 SP 출처별 합 (TRACE 용, 결과에는 영향 없음): battle · clear · quest_normal · quest_midboss · quest_boss · sell · scroll · reroll (지출, 음수)
var src := {}


func _src(key: String, n: int) -> void:
	src[key] = int(src.get(key, 0)) + n


func _on_sp_granted(n: int) -> void:
	_src("clear" if n == MetaService.point_rule("dungeon_clear") else "battle", n)


func _on_quest_result(r: Dictionary) -> void:
	if r.get("result") == "success":
		_src("quest_%s" % cur_qtype, int(r["sp"]))
		if r.get("fast", false) and aug.has("D04"):
			aug.sort_bag()  # D04 (dungeon_ui 와 같은 시점: 다음 요청이 시작되기 전)
	if r.get("short", false):
		var flow := DungeonManager.flow
		var t := "boss" if flow.is_boss_battle() else ("midboss" if flow.is_midboss_battle() else "normal")
		_stat("short_%s" % t)
		if OS.get_environment("SIM_DEBUG") != "":
			var cnt := {}
			for it: ItemInstance in DungeonManager._quest_items():
				var c := String(it.data.category)
				cnt[c] = int(cnt.get(c, 0)) + 1
			var pots := 0
			for it: ItemInstance in DungeonManager._quest_items():
				if String(it.data.item_id) == DungeonRules.potion_for(flow.dungeon_no):
					pots += 1
			print("SHORT D%d 전투 %d/%d %s 수량 %s, 지금 회복약 %d, 분류 %s" % [flow.dungeon_no, flow.battle_index, flow.battle_total, t, str(flow.config["quest_quantity"]), pots, str(cnt)])
		return
	_stat("%s_%s" % [cur_qtype, r["result"]])


func _buy_augment() -> void:
	EconomyManager.refresh_offers()
	var pick := _choose_offer()
	if pick < 0 and bool(P["reroll"]) and EconomyManager.run_sp >= EconomyManager.reroll_price() + 0 and EconomyManager.reroll_price() <= 3:
		var sp_before_reroll := EconomyManager.run_sp
		var rerolled: bool = EconomyManager.reroll()
		_src("reroll", EconomyManager.run_sp - sp_before_reroll)
		if rerolled:
			pick = _choose_offer()
	if pick < 0:
		pick = _choose_any()
	if pick >= 0 and EconomyManager.buy_offer(pick, ItemManager, self):
		_stat("augments")


## 꼭 집어 고르는 후보는 없다 (항상 -1). 실제 선택은 _choose_any 의 승인 정책 (BAL-01-04) 이 한다
func _choose_offer() -> int:
	return -1


## 살 수 있는 후보 중 하나: V2.2 는 무료 선택이라 가격 0 → 전부 후보, 무작위 (가격 기반 정책 제거)
## 증강 선택 (BAL-01-04 승인 정책): strategy_prob 확률로 전략 선택, 나머지는 무작위.
## 전략: 보유 계열이 가장 적은 후보 (계열 분산). 동률은 제시 순서 (고정 후보 순서, 임시 재현성 규칙).
## 전략은 제시된 후보와 현재 보유 상태만 본다 (미래 RNG 미참조). 전략 선택 여부 판정 1회를 rng 로 소비한다.
func _choose_any() -> int:
	var ok: Array = []
	for i in EconomyManager.offers.size():
		if EconomyManager.price_of(EconomyManager.offers[i]) <= EconomyManager.run_sp:
			ok.append(i)
	if ok.is_empty():
		return -1
	if rng.randf() < float(P.get("strategy_prob", 0.0)):
		return _strategy_pick(ok)
	return ok[rng.randi_range(0, ok.size() - 1)]


func _strategy_pick(ok: Array) -> int:
	var held_fam := {}
	for id in EconomyManager.held_ids():
		var fam := str(AugmentV22Round.card_by_id(str(id)).get("family", ""))
		held_fam[fam] = int(held_fam.get(fam, 0)) + 1
	var best := -1
	var best_n := 1 << 30
	for i in ok:
		var fam := str(EconomyManager.offers[i].get("family", ""))
		var n := int(held_fam.get(fam, 0))
		if n < best_n:
			best_n = n
			best = i
	return best


# ---------------- 선반 (storage_room 대역: EconomyManager.buy_offer 가 부른다) ----------------

class RoomLike:
	const START_SHELVES := 3


func add_shelf() -> void:
	var fs := FacilityState.new("shelf_%d" % (shelves.size() + 1), 3, 6)
	for i in mini(MetaService.level("slot_skill"), 6 - fs.slot_count):
		fs.add_slot()
	shelves.append(fs)
	EconomyManager.shelves_full = shelves.size() >= 6


func grant_shelf() -> bool:
	if shelves.size() >= 6:
		return false
	add_shelf()
	return true


func add_slot_next() -> bool:
	for fs: FacilityState in shelves:
		if fs.slot_count < 6:
			fs.add_slot()
			return true
	return false


func shelf_of(item: ItemInstance) -> FacilityState:
	for fs: FacilityState in shelves:
		if fs.facility_id == item.facility_id:
			return fs
	return shelves[0]


func _shelf_free() -> int:
	var n := 0
	for fs: FacilityState in shelves:
		n += fs.max_items() - fs.total_items()
	return n


# ---------------- 마을 ----------------

func _open_village() -> void:
	phase = "village"
	village.open({}, DungeonManager.flow.dungeon_no)
	sell_spent = 0.0
	sell_budget = village.time_left * float(P["sell_time"])
	if village.state != VillageFlow.State.SELL:
		_finish_village()
		return
	_auto_sell(MetaService.sell_auto_count())
	sell_left = {}
	for key in village.sell_list:
		var n := int(village.sell_list[key])
		var all := false
		for item: ItemInstance in ItemManager.items.values():
			if item.state != ItemInstance.State.SOLD and VillageRules.sell_key(village.config, item) == key:
				all = item.data.category == "물약" and VillageRules.reserve_for(village.config, item) == 0
				break
		sell_left[key] = n if all else ceili(n * float(P["sell_frac"]))
	_drop_plan()
	if village.state == VillageFlow.State.DONE:
		_finish_village()


func _auto_sell(n: int) -> void:
	if n <= 0:
		return
	var left := village.sell_list.duplicate()
	for item: ItemInstance in ItemManager.items.values():
		if n <= 0:
			break
		if item.state != ItemInstance.State.INCOMING and item.state != ItemInstance.State.STORED:
			continue
		var key: String = VillageRules.sell_key(village.config, item)
		if int(left.get(key, 0)) > 0:
			if not StorageService.prepare_for_sale(item, shelf_of(item)):
				continue
			left[key] -= 1
			n -= 1
			DungeonManager.put_in_delivery(item)
	village.on_output_changed()


func _finish_village() -> void:
	village.close()
	_drop_plan()
	_start_dungeon(DungeonManager.flow.dungeon_no + 1)


# ---------------- 플레이어 ----------------

func _mul() -> float:
	return maxf(float(P["prof"]["time_min"]), 1.0 - float(P["prof"]["time_rate"]) * k)


func _p_mistake() -> float:
	return maxf(0.0, float(P["mistake"]) - float(P["prof"]["mistake_rate"]) * k)


## 헷갈림은 환생 감소가 없다 (BAL-01-03-R01 승인: 각 초기 확률 유지, 실수 감소와 분리)
func _p_confuse() -> float:
	return float(P["confuse"])


func _p_find() -> float:
	return minf(float(P["prof"]["find_max"]), float(P["find"]) + float(P["prof"]["find_rate"]) * k)


func _p_auto() -> float:
	return minf(float(P["auto_pick_max"]), float(P["auto_pick"]) + float(P["auto_pick_per_k"]) * k)


## 정리의 달인 (BAL-01-03-R01): 직접 적재 3회 (SORT_COUNT) 가 5초 (SORT_WINDOW) 안에 쌓이면 활성. 게임 player_controller.note_direct_placement 와 같은 규칙
var _placed_clock: Array = []
var _sort_until := -1.0


func _note_placement() -> void:
	_placed_clock.append(run_clock)
	while not _placed_clock.is_empty() and run_clock - float(_placed_clock[0]) > MetaService.SORT_WINDOW:
		_placed_clock.pop_front()
	if _placed_clock.size() >= MetaService.SORT_COUNT:
		_sort_until = run_clock + MetaService.SORT_WINDOW


## 이동 속도 배율. 게임 player_controller.current_speed 와 같은 식: 1 + 스킬 + 증강 + 주문서 기여분 (배율 - 1) 의 합연산
## 증강 (v22) 은 이동하는 동안 틱마다 다시 계산한다 (sim_augments.rate)
func _speed_div(v22 := 0.0) -> float:
	var ctx := {"quest": DungeonManager.quests.is_active(), "sort_fast": run_clock < _sort_until, "dash_recent": run_clock < _light_until}
	var bonus: float = MetaService.move_bonus(ctx) if MetaService.has_method("move_bonus") else MetaService.speed_bonus()
	# 식은 게임과 같은 순수 함수를 쓴다 (PlayerController.compose_speed, DEC-02). 기준 1.0 = 배율
	return PlayerController.compose_speed(1.0, EconomyManager.augment_bonus("speed") + v22, bonus, MagicService.speed_mul())


## 조작 한 번 (실수면 시간 추가)
func _op(base: float) -> float:
	var t := base * _mul()
	if rng.randf() < _p_mistake():
		t += float(P["mistake_cost"]) * _mul()
		_stat("mistakes")
	return t


func _act(t: float, fn: Callable = Callable(), meta: Dictionary = {}) -> void:
	queue.append({"t": t, "fn": fn, "meta": meta})


## 줍기 동작. item 이 있으면 정해진 물건, 없으면 실행할 때 고른다
func _act_pick(t: float, fn: Callable, item: ItemInstance = null) -> void:
	_act(t, fn, {"kind": "pick"} if item == null else {"kind": "pick", "item": item})


## 보관 끌기 n 개. 여러 개 고르기는 전체가 보관 한 번이고, 하나씩이면 끌기마다 보관 한 번이다 (C05 · C07 처리 단위)
func _act_stores(n: int, fn: Callable) -> void:
	var ts := _drag_times(n)
	for i in n:
		var meta := {"kind": "store", "open": i == 0 or not _multi, "close": i == n - 1 or not _multi, "end": i == n - 1}
		_act(ts[i], aug.store_act.bind(fn, meta), meta)


## 대시 행동 (BAL-01-03-R01 승인). 이동 시작 때 1회 판정 (틱마다 반복 아님).
## 조건: 대시 보유 (MetaService.has_dash) · 쿨타임 종료 · 이동 거리 3칸 이상. 확률은 persona dash_prob.
## 거리 가정: 게임 타일 32 px 기준. 서로 다른 위치 사이 이동은 3칸 이상으로 본다 (선반 간 간격 170 px ≈ 5.3 칸; 바닥 영역의 정확한 좌표는 미확정 → 승인 기록에 남김)
## 최소 이동 거리 3칸: 위 가정으로 서로 다른 위치 간 이동은 모두 통과한다 (sim 은 위치 좌표를 갖지 않음)
var _dash_ready_at := 0.0
var _light_until := -1.0


func _try_dash() -> void:
	if not MetaService.has_dash() or run_clock < _dash_ready_at:
		return
	_stat("dash_try")
	if rng.randf() >= float(P.get("dash_prob", 0.0)):
		return
	_stat("dash_ok")
	_dash_ready_at = run_clock + MetaService.dash_cooldown()
	aug.after_cast("dash")
	# 경쾌한 발걸음: 실제 대시 성공 시에만. 지속 시간은 게임 레벨 표 (2 / 3 s). 이동 시간 단축은 추가하지 않는다 (중복 계산 방지)
	if MetaService.level("light_step") > 0:
		_light_until = run_clock + MetaService.light_step_seconds()


## takes: 선반에서 꺼내려고 갈 때 꺼낼 물건 (O05 · R03 거리 판정). 비어 있으면 보관하러 간다
func _move(to: String, takes: Array = []) -> void:
	if _plan_loc == to:
		return
	_plan_loc = to
	_try_dash()
	_act(float(P["move"]) * _mul() / _speed_div(), func() -> void: loc = to, {"kind": "move", "to": to, "takes": takes, "base": _speed_div()})


## 끌기 m 개: 여러 개 고르기를 쓰면 (개당 multi_per + 끌기 1회) 를 나눠 쓴다
var _multi := false  # 직전 _drag_times 가 여러 개 고르기였는지


func _drag_times(m: int) -> Array:
	var out: Array = []
	var multi := m >= 2 and rng.randf() < float(P["multi_prob"])
	_multi = multi
	for i in m:
		var t: float = ((m * float(P["multi_per"]) + float(P["multi_drag"])) / m) * _mul() if multi else _op(float(P["drag"]))
		out.append(t)
	return out


func _drop_plan() -> void:
	queue = []
	cur = {}
	interrupt = false
	if trip == "tidy" and not trip_stored:
		tidy_ops += 1
	trip = ""
	aug.reset_plan()


func _player(dt: float) -> void:
	var left := dt
	while left > 0.0:
		if cur.is_empty():
			if interrupt:
				_drop_plan()
			if queue.is_empty():
				_plan()
				if queue.is_empty():
					return
			cur = queue.pop_front()
			aug.on_start(cur)
		var rate: float = aug.rate(cur)  # 이동 증강 배율 (이동이 아니거나 증강이 없으면 1)
		var t: float = float(cur["t"]) / rate
		if t > left:
			cur["t"] = (t - left) * rate
			cur["el"] = float(cur.get("el", 0.0)) + left
			return
		left -= t
		cur["el"] = float(cur.get("el", 0.0)) + t
		aug.on_done(cur)
		var fn: Callable = cur["fn"]
		cur = {}
		if fn.is_valid():
			fn.call()
		left += aug.take_refund()
		if phase == "over" or phase == "cleared":
			return


func _plan() -> void:
	_plan_loc = loc
	aug.reset_plan()
	trip = ""
	trip_stored = false
	if phase == "village" and village.state == VillageFlow.State.SELL:
		_plan_sell()
		return
	if phase != "dungeon" and phase != "village_pending":
		return
	var flow := DungeonManager.flow
	# R06 유예 중에는 요청 시간도 멈추므로 바닥 정리를 먼저 한다 (가정: 모든 패르소나가 유예 안내를 보고 정리한다)
	if EconomyManager.v22_r06_active and _plan_tidy(true):
		return
	if DungeonManager.quests.is_active():
		_plan_quest()
		return
	if flow.state == DungeonFlow.State.SLEEP:
		if not _plan_tidy(true):
			flow.wake_up()
		return
	if P["tidy"] == "always" or tidy_ops > 0:
		if _plan_tidy(false):
			trip = "tidy"
			if P["tidy"] != "always":
				tidy_ops -= 1


func _floor_items(include_reserved: bool) -> Array:
	var out: Array = []
	for item: ItemInstance in ItemManager.items.values():
		if item.state == ItemInstance.State.INCOMING and item.data.item_id != ScrollEffects.SCROLL_ITEM_ID and (include_reserved or not reserved.has(item.instance_id)):
			out.append(item)
	return out


func _floor_scrolls() -> Array:
	var out: Array = []
	for item: ItemInstance in ItemManager.items.values():
		if item.state == ItemInstance.State.INCOMING and item.data.item_id == ScrollEffects.SCROLL_ITEM_ID:
			out.append(item)
	return out


## 정리 한 번: 보자기 빈자리와 선반 빈칸 중 작은 수만큼 줍고 → 선반 → E → 끌기
func _plan_tidy(sleeping: bool) -> bool:
	var carried: Array = ItemManager.carried_items()
	var free := _shelf_free() - carried.size()
	var n := mini(ItemManager.capacity() - carried.size(), free)
	var cands := _floor_items(sleeping)
	var scrolls := _floor_scrolls()
	if carried.is_empty() and (n <= 0 or (cands.is_empty() and scrolls.is_empty())):
		return false
	var picks := mini(n, cands.size())
	var clicks: int = _plan_remote_clicks(picks, sleeping)  # A06: 걷지 않고 클릭으로 줍는다
	if picks - clicks > 0 or not scrolls.is_empty():
		_move("floor")
		var a := 0
		if picks - clicks > 0 and MetaService.has_auto_pick() and auto_cd <= 0.0 and rng.randf() < _p_auto():
			a = mini(picks - clicks, MetaService.auto_pick_count())
			_act(0.5 * _mul(), func() -> void: _auto_pick(a, sleeping))
		for i in picks - clicks - a:
			_act_pick(_op(float(P["pick"])), func() -> void: _pick_floor(sleeping))
		_plan_ships(cands, carried.size() + picks)
		for i in mini(2, scrolls.size()):
			_act(_op(float(P["pick"])), _pick_scroll)
	var total := carried.size() + picks
	if total <= 0:
		return true
	if _plan_sort(total):  # 자동 정리를 쓰면 선반까지 가는 길 (E 창 · 끌기) 을 건너뛴다
		return true
	_move("shelf")
	_act(_op(float(P["e_open"])))
	_act_stores(total, _store_one)
	return true


## A06 이 켜진 동안 원격 클릭으로 주울 개수를 계획한다. 클릭 1회 시간은 여러 개 고르기의 개당 시간 (multi_per) 을 쓴다 (가정)
func _plan_remote_clicks(picks: int, sleeping: bool) -> int:
	if EconomyManager.v22_a06_frac() <= 0.0:
		return 0
	var t := float(P["multi_per"]) * _mul()
	var n := mini(picks, int(float(EconomyManager.v22_timers["A06"]) / t))
	for i in n:
		_act(t, func() -> void:
			if EconomyManager.v22_a06_frac() > 0.0:
				_pick_floor(sleeping, true))
	return n


## C06: 이 줍기로 보자기가 가득 차면, 같은 종류가 든 칸이 있는 남은 바닥 물건을 이어서 직송한다 (1개마다 줍기 시간)
func _plan_ships(cands: Array, bag: int) -> void:
	if not aug.has("C06") or bag < ItemManager.capacity():
		return
	var able: int = cands.filter(func(it: ItemInstance) -> bool: return not aug.can_ship(it).is_empty()).size()
	for i in mini(able, mini(cands.size() + ItemManager.carried_ids.size() - bag, _shelf_free() - bag)):
		_act(_op(float(P["pick"])), func() -> void:
			if not aug.ship_one():
				aug.refund += aug.last_t)  # 보낼 물건이 없으면 하지 않는다


## 자동 정리 (키 3): 옮길 물건 total 개가 선반에 들어갈 자리가 있고 쿨타임이 끝났으면 확률로 쓴다. 넣은 것이 있을 때만 쿨타임을 쓴다. 행동을 queue 에 넣었으면 true
func _plan_sort(total: int) -> bool:
	if not MetaService.has_auto_sort() or sort_cd > 0.0 or total > _shelf_free() or rng.randf() >= float(P["sort"]):
		return false
	_act(0.5 * _mul(), _auto_sort)
	return true


func _auto_sort() -> void:
	if ItemManager.carried_ids.is_empty() or sort_cd > 0.0:
		return
	var states: Array = []
	for fs: FacilityState in shelves:
		states.append(fs)
	ItemManager.action_source = "auto"  # 직접 보관으로 세지 않는다 (storage_room.auto_sort)
	var moved: Array = ItemManager.bag_to_shelves(states, Callable(self, "_quest_wants"))
	ItemManager.action_source = "direct"
	if moved.is_empty():
		return
	sort_cd = MetaService.auto_sort_cooldown()
	_stat("auto_sort")
	_stat("store_auto", moved.size())
	aug.after_cast("auto_sort")
	trip_stored = true


## 긴급 요청이 들고 있는 아이템을 더 원하는지 (dungeon_ui.wants_for_quest 와 같은 규칙)
func _quest_wants(item: ItemInstance) -> bool:
	if not DungeonManager.quests.is_active():
		return false
	var in_zone: Dictionary = DungeonManager.delivery.counts()
	for l: Dictionary in DungeonManager.quests.quest.lines:
		if QuestRules.line_matches(l["item_kind"], item.data) and int(in_zone.get(l["item_kind"], 0)) < int(l["required"]):
			return true
	return false


func _auto_pick(a: int, include_reserved: bool) -> void:
	auto_cd = MetaService.auto_pick_cooldown()
	_stat("auto_pick")
	var before := ItemManager.carried_ids.size()
	ItemManager.action_source = "auto"  # 직접 줍기로 세지 않는다 (storage_room.auto_pick)
	for i in a:
		_pick_floor(include_reserved)
	ItemManager.action_source = "direct"
	if ItemManager.carried_ids.size() > before:
		_stat("pick_auto", ItemManager.carried_ids.size() - before)
		aug.after_cast("auto_pick")


## click: A06 원격 클릭 (걷지 않는다)
func _pick_floor(include_reserved: bool, click := false) -> void:
	if not ItemManager.has_room():
		return
	var cands := _floor_items(include_reserved)
	if cands.is_empty():
		return
	var it: ItemInstance = cands[rng.randi_range(0, cands.size() - 1)]
	if ItemManager.action_source == "auto":
		ItemManager.try_pick_up(it, it.world_position)
	else:
		aug.skip_pick += aug.direct_pick(it, aug.last_t, click)


func _pick_scroll() -> void:
	var s := _floor_scrolls()
	if s.is_empty():
		return
	var item: ItemInstance = s[0]
	ItemManager.consume_scroll(item)
	EconomyManager.stat_add("scroll")
	_stat("scrolls")
	var e := MagicService.cast(rng)
	var sp_before_scroll := EconomyManager.run_sp
	match e["id"]:
		"floor_clear":
			ItemManager.floor_to_shelves(shelves)
		"sp_gain":
			EconomyManager.add_run_sp(int(e["sp"]))
		"sp_random":
			EconomyManager.add_run_sp(rng.randi_range(int(e["sp_min"]), int(e["sp_max"])))
	_src("scroll", EconomyManager.run_sp - sp_before_scroll)


## 든 것 하나를 앞 선반 · 앞 칸부터 넣는다. 자리가 없으면 발밑에 내려놓는다
func _store_one() -> void:
	if ItemManager.carried_ids.is_empty():
		return
	var id: int = ItemManager.carried_ids[0]
	trip_stored = true
	for fs: FacilityState in aug.store_targets(ItemManager.items[id]):
		for slot in fs.slot_count:
			if aug.place(id, fs, slot):
				_note_placement()
				return
	if aug.remote:
		return  # 원격 보관은 자리가 없으면 보자기에 남긴다
	_drop_carried(id)


func _drop_carried(id: int) -> void:
	var item: ItemInstance = ItemManager.items[id]
	ItemManager.carried_ids.erase(id)
	StorageService.drop_at_feet(item, aug.pos)


## 긴급 요청: 물약 줄 먼저, 나머지는 필요 수량 순. 바닥 먼저, 모자라면 선반 (줄마다 한 번 찾기)
func _plan_quest() -> void:
	var q: Quest = DungeonManager.quests.quest
	var qid := q.get_instance_id()
	if not find_memo.has(qid):
		find_memo = {qid: {}}
	var memo: Dictionary = find_memo[qid]
	if memo.get("_gave_up", false):
		_act(DT)
		return
	if float(P["quest_margin"]) > 0.0 and not memo.has("_margin"):
		memo["_margin"] = true
		_act(float(P["quest_margin"]))  # 숙련: 요청마다 조작 여유
	var potion := DungeonRules.potion_for(DungeonManager.flow.dungeon_no)
	var zone := DungeonManager.delivery.counts()
	var lines: Array = q.lines.duplicate()
	lines.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if (a["item_kind"] == potion) != (b["item_kind"] == potion):
			return a["item_kind"] == potion
		return int(a["required"]) > int(b["required"]))
	var need := {}
	var kinds: Array = []
	var total_need := 0
	for l: Dictionary in lines:
		var r := int(l["required"]) - int(zone.get(l["item_kind"], 0))
		if r > 0:
			need[l["item_kind"]] = r
			kinds.append(l["item_kind"])
			total_need += r
	if total_need <= 0:
		_act(DT)
		return
	var carried: Array = ItemManager.carried_items()
	var keep := 0
	var other: Array = []
	for it: ItemInstance in carried:
		var kind := ""
		for k in need.keys():
			if int(need[k]) > 0 and QuestRules.line_matches(k, it.data):
				kind = k
				break
		if kind != "":
			need[kind] = int(need[kind]) - 1
			keep += 1
		else:
			other.append(it)
	var room := ItemManager.capacity() - carried.size()
	var express: bool = aug.has("D06")  # 선반의 요청 물건은 보자기를 거치지 않는다: 빈자리는 바닥 물건 몫만 필요하다
	if not other.is_empty() and room < (total_need - keep if not express else mini(total_need - keep, _floor_wanted(need))):
		if _shelf_free() >= other.size():
			_move("shelf")
			_act(_op(float(P["e_open"])))
			_act_stores(other.size(), _store_other)
		else:
			for it: ItemInstance in other:
				_act(_op(2.0), _drop_if_carried.bind(it))
		room += other.size()
	var floor_picks: Array = []
	var shelf_takes: Array = []
	for kind in kinds:
		var r: int = need[kind]
		if r <= 0:
			continue
		for it: ItemInstance in ItemManager.items.values():
			if r <= 0 or room <= 0:
				break
			if it.state == ItemInstance.State.INCOMING and QuestRules.line_matches(kind, it.data):
				floor_picks.append(it)
				r -= 1
				room -= 1
		if r > 0:
			if not memo.has(kind):
				memo[kind] = kind == potion or rng.randf() < _p_find()
			if not memo[kind]:
				memo["_gave_up"] = true
				_stat("gave_up")
				queue = []
				_act(DT)
				return
			for it: ItemInstance in ItemManager.items.values():
				if r <= 0 or (room <= 0 and not express):
					break
				if it.state == ItemInstance.State.STORED and QuestRules.line_matches(kind, it.data):
					shelf_takes.append(it)
					r -= 1
					room -= 1
	if not floor_picks.is_empty():
		_move("floor")
		for it: ItemInstance in floor_picks:
			_act_pick(_op(float(P["pick"])), _pick_item.bind(it), it)
	if not shelf_takes.is_empty():
		_move("shelf", shelf_takes)
		_act(_op(float(P["e_open"])))
		var ts := _drag_times(shelf_takes.size())
		for i in shelf_takes.size():
			var it: ItemInstance = shelf_takes[i]
			_act(ts[i], _take_item.bind(it))
		if express:
			_act(0.0, _after_express)
	var deliver := keep + floor_picks.size() + shelf_takes.size()
	if deliver <= 0:
		_act(DT)
		return
	_move("portal")
	_act(_op(float(P["e_open"])), _confuse_roll)
	for t in _drag_times(deliver):
		_act(t, _deliver_one)


## 바닥에 있는 요청 물건 가운데 아직 필요한 수
func _floor_wanted(need: Dictionary) -> int:
	var n := 0
	for kind in need:
		var on_floor := 0
		for it: ItemInstance in ItemManager.items.values():
			if it.state == ItemInstance.State.INCOMING and QuestRules.line_matches(kind, it.data):
				on_floor += 1
		n += mini(int(need[kind]), on_floor)
	return n


## D06 이 모두 전달해 들고 갈 물건이 없으면 포탈까지 가지 않는다
func _after_express() -> void:
	if aug.expressed and not ItemManager.carried_items().any(_wanted):
		queue = []


func _store_other() -> void:
	for id in ItemManager.carried_ids:
		var item: ItemInstance = ItemManager.items[id]
		if not _wanted(item):
			for fs: FacilityState in aug.store_targets(item):
				for slot in fs.slot_count:
					if aug.place(id, fs, slot):
						return
			if aug.remote:
				return
			_drop_carried(id)
			return


func _wanted(item: ItemInstance) -> bool:
	if not DungeonManager.quests.is_active():
		return false
	var zone := DungeonManager.delivery.counts()
	for l: Dictionary in DungeonManager.quests.quest.lines:
		if QuestRules.line_matches(l["item_kind"], item.data) and int(zone.get(l["item_kind"], 0)) < int(l["required"]):
			return true
	return false


## 헷갈림: 엉뚱한 것 (지난 단계 회복약 먼저) 을 같이 넣어 포탈이 맵에 뱉는다
func _confuse_roll() -> void:
	if rng.randf() >= _p_confuse():
		return
	_stat("confused")
	var cur_potion := DungeonRules.potion_for(DungeonManager.flow.dungeon_no)
	var pick: ItemInstance = null
	for it: ItemInstance in ItemManager.items.values():
		if it.state == ItemInstance.State.STORED:
			if POTIONS.has(String(it.data.item_id)) and String(it.data.item_id) != cur_potion:
				pick = it
				break
			if pick == null:
				pick = it
	queue.push_front({"t": float(P["confuse_cost"]) * _mul(), "fn": Callable(), "meta": {}})
	if pick != null and StorageService.take_out(pick, shelf_of(pick)):
		StorageService.drop_at_feet(pick, aug.spot())


func _deliver_one() -> void:
	for id in ItemManager.carried_ids:
		var item: ItemInstance = ItemManager.items[id]
		if _wanted(item):
			ItemManager.carried_ids.erase(id)
			_stat("deliver_direct")
			DungeonManager.put_in_delivery(item)
			return


## 판매: 판매 목록에서 고른 것을 든 것 → 바닥 → 선반 순으로 보자기만큼 가져와 포탈에 넣는다
func _plan_sell() -> void:
	var left := sell_left.duplicate()
	var cfg: Dictionary = village.config
	var carried: Array = ItemManager.carried_items()
	var keep := 0
	var other: Array = []
	for it: ItemInstance in carried:
		var key: String = VillageRules.sell_key(cfg, it)
		if int(left.get(key, 0)) > 0:
			left[key] = int(left[key]) - 1
			keep += 1
		else:
			other.append(it)
	if not other.is_empty():
		_move("shelf")
		_act(_op(float(P["e_open"])))
		_act_stores(other.size(), _store_unsold)
	var room := ItemManager.capacity() - keep
	var floor_picks: Array = []
	var shelf_takes: Array = []
	for state in [ItemInstance.State.INCOMING, ItemInstance.State.STORED]:
		for it: ItemInstance in ItemManager.items.values():
			if room <= 0:
				break
			if it.state != state or it.data.item_id == ScrollEffects.SCROLL_ITEM_ID:
				continue
			var key: String = VillageRules.sell_key(cfg, it)
			if int(left.get(key, 0)) > 0:
				left[key] = int(left[key]) - 1
				room -= 1
				(floor_picks if state == ItemInstance.State.INCOMING else shelf_takes).append(it)
	if keep + floor_picks.size() + shelf_takes.size() <= 0:
		village.finish_now()
		return
	if not floor_picks.is_empty():
		_move("floor")
		var a := 0
		if MetaService.has_auto_pick() and auto_cd <= 0.0 and rng.randf() < _p_auto():
			a = mini(floor_picks.size(), MetaService.auto_pick_count())
			auto_cd = MetaService.auto_pick_cooldown()
			_act(0.5 * _mul(), aug.after_cast.bind("auto_pick"))
		for i in floor_picks.size():
			var it: ItemInstance = floor_picks[i]
			if i < a:
				_act(0.0, _pick_item.bind(it, "auto"))
			else:
				_act_pick(_op(float(P["pick"])), _pick_item.bind(it), it)
	if not shelf_takes.is_empty():
		_move("shelf", shelf_takes)
		_act(_op(float(P["e_open"])))
		var ts := _drag_times(shelf_takes.size())
		for i in shelf_takes.size():
			var it: ItemInstance = shelf_takes[i]
			_act(ts[i], _take_item.bind(it))
	_move("portal")
	_act(_op(float(P["e_open"])))
	for t in _drag_times(keep + floor_picks.size() + shelf_takes.size()):
		_act(t, _sell_one)


func _store_unsold() -> void:
	for id in ItemManager.carried_ids:
		var item: ItemInstance = ItemManager.items[id]
		if int(sell_left.get(VillageRules.sell_key(village.config, item), 0)) <= 0:
			for fs: FacilityState in aug.store_targets(item):
				for slot in fs.slot_count:
					if aug.place(id, fs, slot):
						return
			if aug.remote:
				return
			_drop_carried(id)
			return


func _sell_one() -> void:
	if village.state != VillageFlow.State.SELL:
		return
	for id in ItemManager.carried_ids:
		var item: ItemInstance = ItemManager.items[id]
		var key: String = VillageRules.sell_key(village.config, item)
		if int(sell_left.get(key, 0)) > 0:
			ItemManager.carried_ids.erase(id)
			DungeonManager.put_in_delivery(item)
			village.on_output_changed()
			if item.state == ItemInstance.State.SOLD:
				sell_left[key] = int(sell_left[key]) - 1
				_stat("sold")
			return


func _pick_item(it: ItemInstance, source := "direct") -> void:
	if it.state != ItemInstance.State.INCOMING:
		return
	if source == "auto":
		ItemManager.action_source = "auto"
		ItemManager.try_pick_up(it, it.world_position)
		ItemManager.action_source = "direct"
	else:
		aug.direct_pick(it, aug.last_t)


func _take_item(it: ItemInstance) -> void:
	if it.state == ItemInstance.State.STORED:
		if aug.has("D06") and _quest_wants(it) and aug.deliver_stored("D06", it):
			aug.expressed = true
			return
		ItemManager.take_out(it, shelf_of(it))


func _drop_if_carried(it: ItemInstance) -> void:
	if ItemManager.carried_ids.has(it.instance_id):
		_drop_carried(it.instance_id)


# ---------------- 요약 표 ----------------

func _median(a: Array) -> float:
	if a.is_empty():
		return 0.0
	var b := a.duplicate()
	b.sort()
	var n := b.size()
	return float(b[n / 2]) if n % 2 == 1 else (float(b[n / 2 - 1]) + float(b[n / 2])) / 2.0


## 증강 V2.2 요약: 얻은 방법 · 판별 바닥 최대 · 경로별 수량 · 증강별 발동 (실제로 처리한 때만 셈, 괄호는 처리한 물건 수)
func _augment_report(agg: Dictionary, results: Array) -> PackedStringArray:
	var out := PackedStringArray()
	var maxes: Array = []
	for r: Dictionary in results:
		for x: Dictionary in r["log"]:
			maxes.append(int(x.get("floor_max", 0)))
	var n := func(key: String) -> int: return int(agg.get(key, 0))
	out.append("- 증강 획득 방식: %s" % {"natural": "게임 회차 후보에서 선택", "none": "없음", "forced": "강제 부여 (검증용): %s" % ", ".join(PackedStringArray(forced))}[aug_mode])
	out.append("- 이동 %.1f분, 작업 %.1f분, 거리 확장으로 줄인 시간 %.1f분, 마법 대기 단축 %.1f분, 판별 바닥 최대 중앙값 %.0f" % [n.call("ms_move") / 60000.0, n.call("ms_work") / 60000.0, n.call("range_saved_ms") / 60000.0, n.call("cd_cut_ms") / 60000.0, _median(maxes)])
	out.append("- 줍기 직접 %d · 자동 줍기 %d · 증강 %d, 보관 직접 %d · 자동 정리 %d · 증강 %d, 전달 직접 %d · 증강 %d" % [n.call("pick_direct"), n.call("pick_auto"), n.call("pick_aug"), n.call("store_direct"), n.call("store_auto"), n.call("store_aug"), n.call("deliver_direct"), n.call("deliver_aug")])
	var fired := PackedStringArray()
	for c: Dictionary in AugmentV22Round.cards():
		var key := "aug_%s" % c["id"]
		if agg.has(key):
			fired.append("%s %d%s" % [c["id"], n.call(key), " (%d개)" % n.call(key + "_n") if agg.has(key + "_n") else ""])
	out.append("- 증강별 발동: %s" % (" · ".join(fired) if not fired.is_empty() else "없음"))
	return out


func report(results: Array, seed_base: int) -> String:
	var out := PackedStringArray()
	var reb: Array = []
	var hrs: Array = []
	var clears := 0
	var agg := {}
	out.append("## %s · %d캠페인 (시드 %d + c, 게임 %s)" % [P["name"], results.size(), seed_base, ProjectSettings.get_setting("application/config/version")])
	out.append("")
	out.append("| 캠페인 | 클리어 | 판 수 | 환생 | 시간 | 스킬 레벨 합 | 판마다 (도달 던전 · 분) |")
	out.append("|---|---|---|---|---|---|---|")
	for i in results.size():
		var r: Dictionary = results[i]
		if r["cleared"]:
			clears += 1
			reb.append(r["rebirths"])
			hrs.append(r["hours"])
		var runs := PackedStringArray()
		for x: Dictionary in r["log"]:
			runs.append("D%d%s·%.0f" % [x["dungeon"], "클리어" if x["result"] == "cleared" else "", float(x["sec"]) / 60.0])
		out.append("| %d | %s | %d | %d | %.2f h | %d | %s |" % [i + 1, "O" if r["cleared"] else "X", r["runs"], r["rebirths"], r["hours"], r["skill_levels"], ", ".join(runs)])
		for key in r["stats"]:
			agg[key] = int(agg.get(key, 0)) + int(r["stats"][key])
	out.append("")
	out.append("- 클리어 %d / %d, 클리어까지 환생 중앙값 %.1f, 시간 중앙값 %.2f h" % [clears, results.size(), _median(reb), _median(hrs)])
	var overs := PackedStringArray()
	for d in range(1, 11):
		overs.append("D%d %d" % [d, int(agg.get("over_d%d" % d, 0))])
	out.append("- 게임오버 던전별: %s" % " · ".join(overs))
	for t in ["normal", "midboss", "boss"]:
		var started := int(agg.get("q_%s" % t, 0))
		var ok := int(agg.get("%s_success" % t, 0))
		out.append("- 요청 %s: %d건, 성공 %d (%.0f%%), 물건 부족 (바로 쓰러짐) %d" % [{"normal": "일반", "midboss": "중간 보스", "boss": "보스"}[t], started, ok, 100.0 * ok / maxi(1, started), int(agg.get("short_%s" % t, 0))])
	var pr := PackedStringArray()
	for n in range(1, 8):
		pr.append("%d개 %d" % [n, int(agg.get("potion_req_%d" % n, 0))])
	out.append("- 요청의 회복약 줄 수량: %s" % " · ".join(pr))
	out.append("- 쓰러짐 %d회 (떨어진 아이템 %d), 찾기 실패로 포기 %d, 헷갈림 %d, 조작 실수 %d, 주문서 %d, 자동 줍기 %d, 자동 정리 %d, 판매 %d, 증강 %d" % [int(agg.get("collapse", 0)), int(agg.get("collapse_items", 0)), int(agg.get("gave_up", 0)), int(agg.get("confused", 0)), int(agg.get("mistakes", 0)), int(agg.get("scrolls", 0)), int(agg.get("auto_pick", 0)), int(agg.get("auto_sort", 0)), int(agg.get("sold", 0)), int(agg.get("augments", 0))])
	out.append_array(_augment_report(agg, results))
	var ef_hours := {}
	for res in results:
		for e in (res.get("endings_first", {}) as Dictionary).keys():
			if not ef_hours.has(e):
				ef_hours[e] = []
			(ef_hours[e] as Array).append(float(res["endings_first"][e]) / 3600.0)
	var ef_txt := []
	for e in ef_hours.keys():
		var hs: Array = ef_hours[e]
		hs.sort()
		ef_txt.append("%s %d/%d회 중앙 %.2f h" % [e, hs.size(), results.size(), float(hs[hs.size() / 2])])
	out.append("- 엔딩 최초 획득 (누적 모델 시간, 중앙값): %s" % (", ".join(PackedStringArray(ef_txt)) if not ef_txt.is_empty() else "없음"))
	var done_h: Array = []
	var cap_n := 0
	for res in results:
		if float(res.get("completed_hours", -1.0)) >= 0.0:
			done_h.append(float(res["completed_hours"]))
		elif bool(res.get("cap_reached", false)):
			cap_n += 1
	done_h.sort()
	var med_txt := "-" if done_h.is_empty() else "%.2f h" % float(done_h[done_h.size() / 2])
	var done_txt := "해당 없음 (MODE=first)" if results.is_empty() or str(results[0].get("mode", "first")) != "continue" else ("완료 %d/%d, 중앙 %s, 상한 미완료 %d (0시간으로 집계하지 않음)" % [done_h.size(), results.size(), med_txt, cap_n])
	out.append("- 대시: 조건 충족 판정 %d회, 발동 %d회 (경쾌한 발걸음 미보유 시에도 발동)" % [int(agg.get("dash_try", 0)), int(agg.get("dash_ok", 0))])
	out.append("- 전체 콘텐츠 완료 (엔딩 8종 + 스킬 %d종): %s" % [MetaService.SKILLS.size(), done_txt])
	out.append("")
	out.append("| 지표 (최초 달성) | 달성 | 중앙값 (h) | 25% (h) | 75% (h) | 중앙 도전 횟수 | 미달성 |")
	out.append("|---|---|---|---|---|---|---|")
	var labels := {"first_d10": "최초 D10 클리어", "hidden_all": "히든 H01–H05 전체", "true_end": "진엔딩 T00", "all_endings": "엔딩 8종 전체", "skills_all": "영구 스킬 %d종 전체 (1레벨 이상)" % MetaService.SKILLS.size(), "complete": "전체 콘텐츠 완료"}
	for key in ["first_d10", "hidden_all", "true_end", "all_endings", "skills_all", "complete"]:
		var mh: Array = []
		var mr: Array = []
		for res in results:
			var m: Dictionary = res.get("milestones", {})
			if m.has(key):
				mh.append(float(m[key]["sec"]) / 3600.0)
				mr.append(int(m[key]["runs"]))
		mh.sort()
		mr.sort()
		var n := results.size()
		var miss := n - mh.size()
		var q := func(a: Array, f: float) -> String: return "-" if a.is_empty() else "%.2f" % float(a[clampi(int(round(f * (a.size() - 1))), 0, a.size() - 1)])
		out.append("| %s | %d/%d | %s | %s | %s | %s | %d (%.0f%%) |" % [labels[key], mh.size(), n, q.call(mh, 0.5), q.call(mh, 0.25), q.call(mh, 0.75), "-" if mr.is_empty() else str(mr[mr.size() / 2]), miss, 100.0 * miss / max(n, 1)])
	out.append("- 미달성은 0시간이 아니다. 상한 도달 시 '상한 미완료'로 본다. 표의 중앙값은 달성 사례만 쓴다.")
	return "\n".join(out)
