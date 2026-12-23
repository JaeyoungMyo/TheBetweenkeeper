# DungeonManager (오토로드, U3). 던전 흐름 · 퀘스트 · 전달 공간 · 실패 누적을 묶는 창구
extends Node

signal intake_ready(count: int, kinds: Array)
signal quest_result(result: Dictionary)
## 긴급 요청 실패: 용사가 쓰러진다 (쓰러진 횟수)
signal hero_collapsed(count: int)
## 바닥에 정리되지 않은 아이템이 이 개수를 넘으면 게임오버 (35개 초과, 바닥 아이템 기준. 쓰러짐과 무관)
const FLOOR_OVERFLOW := 35
## 이 던전을 클리어하면 판이 끝난다 (FR-31)
const LAST_DUNGEON := 10
signal floor_overflow_reached(count: int)
## V2.2 R06 최후의 야근 시작 / 끝 (생존 여부)
signal last_chance_started(seconds: float)
signal last_chance_ended(survived: bool)
signal village_visit_ready()
## 마지막 던전 (LAST_DUNGEON) 을 클리어해 판이 끝났다 (FR-31). 엔딩 연출은 미정 (D-17)
signal run_cleared()
## 던전 하나가 끝나 수면으로 넘어갔다 (마지막 던전 제외). 증강 제안을 여는 자리
signal dungeon_completed(dungeon_no: int)
signal delivery_changed()
signal quest_started()
## quest_started 를 받은 쪽이 모두 처리한 뒤 1회 (V2.2 D02 · D07 자동 전달: 시작과 동시에 완료돼도 신호 순서가 맞게)
signal quest_opened()
## 보스전 (던전의 마지막 전투) 이 시작됐다
signal boss_started()
## 중간 보스전이 시작될 때 (0.10.0)
signal midboss_started()
## 요청이 시작될 때 판매 (전달) 영역에 있던 아이템: 맵에 무작위로 흩어진다
signal delivery_scattered(items: Array)
signal sp_granted(amount: int)  # 전투 종료 · 던전 클리어 SP 가 실제 지급될 때 (STEP-04-R01 연출용, 지급 로직 아님)

var flow := DungeonFlow.new()
var delivery := DeliverySpace.new()
var quests := QuestController.new(delivery)
var failures := FailureCounter.new()
## 튜토리얼에서 켠다: 실패가 쌓여도 게임오버가 되지 않는다
var no_failures := false
## 걸린 시간 (ms) 의 소수점 이하를 모아 두었다가 정수로 더한다 (프레임마다 버리면 오차가 쌓인다)
var _play_ms_acc := 0.0
var rng := RandomNumberGenerator.new()
## 이번 보스전에서 아직 나오지 않은 요청 시각 (보스전 시작부터 초)
var boss_queue: Array = []
## 발생 조건은 됐지만 아직 몬스터와 마주치지 않아 미뤄 둔 일반 요청 수 (ADD01)
var held_requests := 0
## 이번 전투에서 몬스터와 마주쳤는가: 긴급 요청 (자동 · 대기) 은 이때부터만 시작한다
var engaged := false


func _init() -> void:
	quests.before_start = _scatter_delivery


func _ready() -> void:
	rng.randomize()


## 새 게임: 던전 진행 값을 처음으로 되돌린다
func reset_run() -> void:
	quests.clear_pending()
	quests.quest = null
	held_requests = 0
	engaged = false
	delivery.items.clear()
	failures.reset()
	stop_left = 0.0
	stop_cd = 0.0
	guard_used = false
	temp_ids.clear()
	temp_left = 0.0
	temp_cd = 0.0
	intake_lag = 0.0
	intake_due.clear()


## 지정한 퀘스트를 바로 발생 (튜토리얼용)
func spawn_quest_now(spec: Dictionary) -> void:
	if flow.state == DungeonFlow.State.GAME_OVER:
		return
	var r := quests.spawn(spec, _quest_items(), rng)
	if r["status"] == "started":
		_begin_quest()
	_handle(_outcome(r))


## F1 디버그: 전투 중이면 긴급 요청을 바로 발생시킨다. 불가능하면 사유를 돌려준다 (빈 문자열 = 발생)
func debug_spawn_quest() -> String:
	if flow.state != DungeonFlow.State.IN_BATTLE:
		return "전투 중에만 요청을 발생시킬 수 있습니다"
	if quests.is_active():
		return "긴급 요청이 이미 진행 중입니다 (중복 발생 차단)"
	spawn_quest_now(flow.quest_spec())
	return ""


## F1 디버그: 진행 중 요청의 결과 연출만 확인한다 (실제 전달 판정 · 물건 이동은 하지 않는다). kind: "success" | "failed"
func debug_force_quest(kind: String) -> String:
	if not quests.is_active():
		return "진행 중인 요청이 없습니다"
	if kind == "failed":
		_handle(quests.fail_active())
	else:
		var q := quests.quest
		q.status = Quest.Status.SUCCESS
		_handle({"result": "success", "sp": q.reward_sp})
	return ""


## 요청이 시작될 때: 알림 (흩기는 판정 전에 QuestController.before_start 로 먼저 한다)
func _begin_quest() -> void:
	EconomyManager.v22_on_quest_started()  # V2.2 D01: 요청 시작 시 1회
	quest_started.emit()
	quest_opened.emit()


## 전달 영역 아이템을 맵에 흩뿌린다 (미리 가져다 둔 물건 · 앞 요청에 넣고 남은 물건으로 요청을 채우지 못하게)
func _scatter_delivery() -> void:
	var scattered: Array = delivery.remove_all()
	if scattered.is_empty():
		return
	for item: ItemInstance in scattered:
		item.state = ItemInstance.State.INCOMING
	delivery_scattered.emit(scattered)
	delivery_changed.emit()


func start_dungeon(no: int) -> void:
	quests.clear_pending()
	held_requests = 0
	engaged = false
	flow.start(no, rng)


func start_battle() -> void:
	if flow.state == DungeonFlow.State.GAME_OVER:
		return
	var due := flow.begin_battle()
	if DebugClock.auto_blocked():
		due = 0  # 디버그 던전: 자동 요청은 막는다 (수동 요청만 발생)
	engaged = false
	boss_queue = []
	if flow.is_any_boss_battle():
		quests.clear_pending()  # 보스전 · 중간 보스전에는 일반 요청을 내지 않는다: 미뤄 둔 일반 요청은 버린다
		held_requests = 0
		boss_queue = flow.boss_quest_times()
		if flow.is_boss_battle():
			boss_started.emit()
		else:
			midboss_started.emit()
	held_requests += due


## 전투 진행 (전투 시작부터 elapsed 초). 몬스터와 마주치면 미뤄 둔 일반 요청을 내고, 보스전은 보스 요청 시각을 본다
func battle_tick(elapsed: float) -> void:
	if flow.state != DungeonFlow.State.IN_BATTLE:
		return
	if not engaged and elapsed >= DungeonFlow.ENCOUNTER_SECONDS:
		engaged = true
		if not DebugClock.auto_blocked():
			_start_held()
			# 물건이 모자라 미뤄 둔 요청은 전투에서 다시 본다 (QuestController.activate_pending)
			if flow.can_start_regular_quest():
				_try_pending()
	boss_tick(elapsed)


func _start_held() -> void:
	var due := held_requests
	held_requests = 0
	for i in due:
		if flow.state == DungeonFlow.State.GAME_OVER:
			return
		var spec := flow.quest_spec()
		spec["keep_potions"] = due - 1 - i  # 이 전투에서 뒤에 나올 요청 몫의 회복약은 남긴다 (0.12.5)
		var r := quests.spawn(spec, _quest_items(), rng)
		if r["status"] == "started":
			_begin_quest()
		_handle(_outcome(r))


## 미뤄 둔 요청을 다시 본다 (물건이 모였으면 시작)
func _try_pending() -> void:
	if flow.state != DungeonFlow.State.IN_BATTLE or not engaged:
		return  # 이동 · 조우 전 · 휴식 · 판매 중에는 다음 전투에서 마주칠 때까지 보류
	if quests.is_active() or quests.pending.is_empty():
		return
	var ended: Array = quests.activate_pending(_quest_items(), rng)
	for e in ended:
		_handle(e)
	if quests.is_active():
		_begin_quest()


## 보스전 진행: 보스전 시계 (요청 중에는 멈춤) 를 받아, 시각이 된 보스 요청을 낸다
func boss_tick(elapsed: float) -> void:
	if flow.state != DungeonFlow.State.IN_BATTLE or not flow.is_any_boss_battle():
		return
	if DebugClock.auto_blocked():
		return  # 디버그 던전: 보스 요청 시각 (자동) 은 자동 이벤트를 켜기 전까지 멈춘다
	_try_pending()  # 물건이 모자라 미뤄 둔 보스 요청
	while not quests.is_active() and not boss_queue.is_empty() and elapsed >= float(boss_queue[0]):
		boss_queue.pop_front()
		var spec := flow.boss_quest_spec()
		spec["keep_potions"] = boss_queue.size()  # 이번 보스전에 남은 보스 요청 몫의 회복약은 남긴다 (0.12.5)
		var r := quests.spawn(spec, _quest_items(), rng)
		if r["status"] == "started":
			_begin_quest()
		_handle(_outcome(r))


func finish_battle() -> void:
	boss_queue = []
	engaged = false
	if flow.is_any_boss_battle():
		quests.clear_pending()  # 보스 · 중간 보스 요청이 다음 전투로 넘어가지 않게
	# 멀티 엔딩 F05: 마지막 던전은 전투가 끝날 때마다 입고 직전 상태를 덮어쓴다 (마지막 전투의 값이 남는다)
	if flow.dungeon_no >= LAST_DUNGEON:
		var before := _count_states()
		EconomyManager.ending.record_final_tail(before.floor, before.bag, before.temp, before.portal)
	var r := flow.finish_battle()
	request_intake(int(r["intake"]), r["fixed_kinds"])
	var battle_sp: int = MetaService.point_rule("battle_finished")
	EconomyManager.add_run_sp(battle_sp)
	if battle_sp > 0:
		sp_granted.emit(battle_sp)
	if r["completed"]:
		var clear_sp: int = MetaService.point_rule("dungeon_clear")
		EconomyManager.add_run_sp(clear_sp)
		if clear_sp > 0:
			sp_granted.emit(clear_sp)
		# 대기열을 먼저 비운다: 던전 끝의 진행 중 퀘스트만 실패하고, 대기 퀘스트는 다음 던전으로 넘어가지 않는다
		quests.clear_pending()
		held_requests = 0
		_handle(quests.fail_active())
		# 마지막 전투의 퀘스트 실패로 게임오버가 났다면 수면·저장으로 덮어쓰지 않는다
		if flow.state == DungeonFlow.State.GAME_OVER:
			return
		quests.clear_pending()
		# 마지막 던전: 수면 · 마을 없이 판을 끝낸다 (FR-31)
		if flow.dungeon_no >= LAST_DUNGEON:
			run_cleared.emit()
			return
		flow.begin_sleep()
		# V2.2: 클리어 확정을 저장에 남겨 두면 복원 때 선택 화면을 다시 연다 (후보는 아직 뽑지 않음)
		EconomyManager.v22_mark_pending(flow.dungeon_no)
		SaveService.save_point("dungeon_clear")
		dungeon_completed.emit(flow.dungeon_no)


## ---- V2.2 R05: 신규 입고만 멈춘다 ----
## 입고는 전투가 끝날 때 들어온다. 전투는 그대로 두고 입고 시계만 멈추므로, 멈춘 시간만큼 (intake_lag) 그 입고가 전투 종료보다 늦게 들어온다
var intake_lag := 0.0
var intake_due: Array = []  # 늦춰진 입고 [{count, kinds, left}], 앞에서부터 한 번에 하나


## 자동 입고 1회 (전투 종료 · 던전 시작). 멈춰 있거나 밀린 시간이 있으면 그만큼 늦춘다
func request_intake(count: int, kinds: Array) -> void:
	if intake_lag > 0.0 or EconomyManager.v22_r05_left() > 0.0:
		intake_due.append({"count": count, "kinds": kinds, "left": intake_lag})
		intake_lag = 0.0
	else:
		intake_ready.emit(count, kinds)


## 입고 시계 (DungeonUi 가 전투 · 휴식 시계와 같은 조건에서 부른다: 요청 · 시간 정지 · R06 중에는 부르지 않는다)
func intake_tick(delta: float) -> void:
	var held := EconomyManager.v22_r05_left() > 0.0
	if intake_due.is_empty():
		if held and (flow.state == DungeonFlow.State.IN_BATTLE or flow.state == DungeonFlow.State.READY):
			intake_lag += delta
		return
	if held:
		return
	intake_due[0]["left"] = float(intake_due[0]["left"]) - delta
	if float(intake_due[0]["left"]) <= 0.0:
		var due: Dictionary = intake_due.pop_front()
		if not intake_due.is_empty():
			intake_due[0]["left"] = maxf(float(intake_due[0]["left"]), 2.0)  # 두 입고가 한꺼번에 쏟아지지 않게
		intake_ready.emit(int(due["count"]), due["kinds"])


## 전달 공간에 아이템을 올린다 (선반 · 바닥에서 빼는 처리는 UI 단계에서 연결)
## 전달 영역에서 아이템을 꺼낸다 (다시 들기). 요청 진행도 다시 계산한다
func take_from_delivery(item: ItemInstance) -> void:
	delivery.items.erase(item)
	_handle(quests.on_delivery_changed())
	delivery_changed.emit()


func put_in_delivery(item: ItemInstance) -> void:
	delivery.put(item)
	_handle(quests.on_delivery_changed())
	delivery_changed.emit()


## 바닥 게임오버 기준: 35 (FLOOR_OVERFLOW) + 게임오버 완화 증강 (+5, augments.json max 회) + 게임오버 완화 스킬 (+10 레벨마다)
func floor_limit() -> int:
	return FLOOR_OVERFLOW + 5 * int(EconomyManager.augments.get("floor_add", 0)) + MetaService.floor_limit_bonus()


## 바닥 (정리되지 않은) 아이템 개수
func floor_count() -> int:
	var n := 0
	for item: ItemInstance in ItemManager.items.values():
		if item.state == ItemInstance.State.INCOMING:
			n += 1
	return n


## 걸린 시간 누적 (정수 ms 만 더하고 나머지는 다음 프레임으로 넘긴다)
func _add_play_ms(delta: float) -> void:
	_play_ms_acc += delta * 1000.0
	var whole := int(_play_ms_acc)
	if whole > 0:
		EconomyManager.stat_add("play_ms", whole)
		_play_ms_acc -= whole


func _process(delta: float) -> void:
	if LastRequestMode.running:
		return  # 용사의 마지막 요청 (진엔딩 5-2): 던전 진행 · 요청 · 수면 · 바닥 한도 판정 정지
	# 걸린 시간 (엔딩 크레딧): 게임이 멈춘 동안에는 이 함수가 돌지 않으므로 메뉴 · 증강 창 시간은 빠진다
	_add_play_ms(delta)
	# 자체 지속시간과 쿨타임은 실제 플레이 시간으로 흐른다 (시간 정지 중에도)
	_tick_skill_timers(delta)
	# 바닥 한도 판정 직전 임시 보관함 (한 번만). 분리 후 바닥 수가 줄면 게임오버 없이 진행
	if EconomyManager.v22_r06_active:
		_r06_tick(delta)
	elif not no_failures and flow.state != DungeonFlow.State.GAME_OVER and floor_count() > floor_limit():
		if not (try_temp_store() and floor_count() <= floor_limit()):
			if EconomyManager.v22_r06_start():  # V2.2 R06: 판당 1회, 15초 유예
				last_chance_started.emit(EconomyManager.v22_r06_left)
			else:
				flow.game_over()
				floor_overflow_reached.emit(floor_count())
	if flow.state == DungeonFlow.State.IN_BATTLE:
		EconomyManager.v22_r05_check(floor_count(), floor_limit())  # V2.2 R05: 전투 중에만 새로 발동 (휴식 · 마을에서는 대기도 쓰지 않는다)
	# 시간 정지 중에는 요청 시간 · 수면 (정리 시간) 도 멈춘다. 디버그 던전은 요청 제한시간만 따로 흐르게 할 수 있다 (D06)
	if time_stopped():
		if DebugClock.quest_running() and flow.is_ticking_quests() and quests.is_active():
			_handle(quests.tick(delta))
		# 수면 중 Enter 로 깨운 것 (sleep_left 0) 은 수동 동작이라 정지 중에도 마을로 넘어간다
		if flow.state == DungeonFlow.State.SLEEP and flow.sleep_left <= 0.0 and flow.tick_sleep(0.0):
			_on_sleep_finished()
			village_visit_ready.emit()
		return
	if EconomyManager.v22_r06_active:
		return  # 최후의 야근 동안 요청 시간 · 수면을 멈춘다
	if flow.is_ticking_quests() and quests.is_active():
		_handle(quests.tick(delta))
	if (not DebugClock.auto_blocked() or flow.sleep_left <= 0.0) and flow.tick_sleep(delta):  # 디버그 던전: 쉬는 시간 자동 종료도 자동 이벤트로 막는다
		_on_sleep_finished()
		village_visit_ready.emit()


## 멀티 엔딩 1단계: 수면 종료 (다음 입고 · 마을 방문 이전). 완벽 정리 (H03 · F01) 와 체크포인트 (F02 · F03 · F04) 를 남긴다
func _on_sleep_finished() -> void:
	var c := _count_states()
	EconomyManager.ending.record_perfect(flow.dungeon_no, c.floor, c.bag, c.temp, c.portal)
	var s: Dictionary = EconomyManager.run_stats
	EconomyManager.ending.checkpoint(flow.dungeon_no, int(s.get("quest_success", 0)), int(s.get("quest_failed", 0)), int(s.get("scroll", 0)))


## 미정리 아이템 수: 바닥 (INCOMING) · 임시 보관 (TEMP) · 포탈 대기 (DELIVERED, 플레이어가 회수 가능) · 가방 (들고 있는 개수).
## 아이템 하나는 상태가 하나뿐이라 중복 집계되지 않는다. 정상 배달되어 소비된 아이템 (SOLD) 과 선반 (STORED) 은 세지 않는다
func _count_states() -> Dictionary:
	var floor_n := 0
	var temp_n := 0
	var portal_n := 0
	for it: ItemInstance in ItemManager.items.values():
		if it.state == ItemInstance.State.INCOMING:
			floor_n += 1
		elif it.state == ItemInstance.State.TEMP:
			temp_n += 1
		elif it.state == ItemInstance.State.DELIVERED:
			portal_n += 1
	return {"floor": floor_n, "bag": ItemManager.carried_ids.size(), "temp": temp_n, "portal": portal_n}


## V2.2 R06: 15초를 끝까지 준 뒤, 끝나는 순간의 바닥 수로만 판정한다 (한계 이하면 생존, 넘으면 패배)
func _r06_tick(delta: float) -> void:
	var E := EconomyManager
	E.v22_r06_left -= delta
	if E.v22_r06_left <= 0.0:
		E.v22_r06_active = false
		var survived := floor_count() <= floor_limit()
		last_chance_ended.emit(survived)
		if survived:
			return
		flow.game_over()
		floor_overflow_reached.emit(floor_count())


## 시간 정지 (4): 던전 진행 · 입고 · 요청 시간 · 다른 스킬 쿨타임을 멈춘다. 보스전에서는 지속시간이 절반
const TIME_STOP_DEFAULT_COOLDOWN := 60.0
const TEMP_SECONDS := 20.0
var stop_left := 0.0
var stop_cd := 0.0
var guard_used := false
var temp_ids: Array[int] = []
var temp_left := 0.0
var temp_cd := 0.0


func time_stopped() -> bool:
	return stop_left > 0.0 or DebugClock.frozen()  # 디버그 던전 정지 (F1 시간 정지) 도 같은 경로로 시계를 멈춘다


## 플레이어 쿨타임 (대시 · 스킬) 이 멈추는가: 시간 정지 스킬 (실제 게임 규칙) 중에만. 디버그 던전 정지는 쿨타임을 멈추지 않는다 (D01)
func player_cooldown_frozen() -> bool:
	return stop_left > 0.0


func time_stop_cooldown() -> float:
	return float(MetaService.skill("time_stop").get("cooldown", TIME_STOP_DEFAULT_COOLDOWN))


## 발동: 배웠고, 쿨타임이 없고, 이미 멈춰 있지 않을 때만. 반환: 발동했는지
func use_time_stop() -> bool:
	if MetaService.level("time_stop") <= 0 or stop_cd > 0.0 or stop_left > 0.0:
		return false
	var dur := MetaService.value("time_stop")
	if flow.is_any_boss_battle():
		dur *= 0.5
	stop_left = dur
	stop_cd = time_stop_cooldown()
	return true


## 기적의 보호막: 판당 최초 긴급 실패 낙하 무효 1회
func try_guard() -> bool:
	if MetaService.level("guard") <= 0 or guard_used:
		return false
	guard_used = true
	return true


## 보호 대상: 지금 진행 중인 긴급 요청에 필요한 물건 (자동 줍기 · 자동 판매 · 임시 보관에서 제외)
func is_protected(item: ItemInstance) -> bool:
	if not quests.is_active():
		return false
	for line in quests.quest.lines:
		if line["item_kind"] == item.data.item_id:
			return true
	return false


## 임시 보관함: 바닥 한도 직전에 일반 아이템을 레벨 한도만큼 분리한다. 보호 대상 (현재 요청 물건) 은 뺀다
func temp_ready() -> bool:
	return MetaService.level("temp_store") > 0 and temp_cd <= 0.0 and temp_ids.is_empty()


func try_temp_store() -> bool:
	if not temp_ready():
		return false
	var protected := {}
	if quests.is_active():
		for line in quests.quest.lines:
			protected[line["item_kind"]] = true
	var cands: Array[ItemInstance] = []
	for item: ItemInstance in ItemManager.items.values():
		if item.state == ItemInstance.State.INCOMING and not protected.has(item.data.item_id):
			cands.append(item)
	cands.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.instance_id < b.instance_id)
	var n := mini(int(MetaService.value("temp_store")), cands.size())
	if n <= 0:
		return false
	for i in n:
		cands[i].state = ItemInstance.State.TEMP
		temp_ids.append(cands[i].instance_id)
	temp_left = TEMP_SECONDS
	temp_cd = MetaService.skill("temp_store").get("cooldown", 120.0)
	return true


## 보관 시간이 끝나면 원위치로 돌린다 (빈 자리가 없으면 바닥에 그대로 둔다: 소실 없음)
func _return_temp() -> void:
	for id in temp_ids:
		var item: ItemInstance = ItemManager.items.get(id)
		if item != null and item.state == ItemInstance.State.TEMP:
			item.state = ItemInstance.State.INCOMING
	temp_ids.clear()
	temp_left = 0.0


func _tick_skill_timers(delta: float) -> void:
	stop_left = maxf(0.0, stop_left - delta)
	stop_cd = maxf(0.0, stop_cd - delta)
	temp_cd = maxf(0.0, temp_cd - delta)
	if temp_left > 0.0:
		temp_left = maxf(0.0, temp_left - delta)
		if temp_left <= 0.0:
			_return_temp()


## 저장 (SaveData) 에 함께 쓰는 판 추가 상태
func ext_capture() -> Dictionary:
	return {"stop_left": stop_left, "stop_cd": stop_cd, "guard_used": guard_used,
		"temp_ids": temp_ids.duplicate(), "temp_left": temp_left, "temp_cd": temp_cd,
		"intake_lag": intake_lag, "intake_due": intake_due.duplicate(true)}


func ext_restore(d: Dictionary) -> void:
	stop_left = float(d.get("stop_left", 0.0))
	stop_cd = float(d.get("stop_cd", 0.0))
	guard_used = bool(d.get("guard_used", false))
	temp_ids.clear()
	for id in d.get("temp_ids", []):
		temp_ids.append(int(id))
	temp_left = float(d.get("temp_left", 0.0))
	temp_cd = float(d.get("temp_cd", 0.0))
	intake_lag = float(d.get("intake_lag", 0.0))
	intake_due.clear()
	for e in d.get("intake_due", []):
		if e is Dictionary:
			intake_due.append({"count": int(e.get("count", 0)), "kinds": e.get("kinds", []), "left": float(e.get("left", 0.0))})


## spawn 결과 중 끝난 퀘스트 결과만 꺼낸다. 물건이 모자라 요청을 못 낸 것 (short) 은 실패 (0.11.0)
func _outcome(r: Dictionary) -> Dictionary:
	if r.get("status") == "short":
		return {"result": "failed", "short": true}
	return r.get("result", {}) if r.get("status") == "started" else {}


## 끝난 퀘스트를 처리하고, 대기 중인 다음 퀘스트를 시작한다
func _handle(r: Dictionary) -> void:
	if r.is_empty():
		return
	if r["result"] == "success":
		EconomyManager.stat_add("quest_success")
		EconomyManager.add_run_sp(int(r["sp"]))
		var q: Quest = quests.quest
		r["fast"] = q != null and q.remaining >= q.time_limit * 0.5  # V2.2 D04: 제한시간이 절반 이상 남음 (정확히 절반 포함)
		EconomyManager.v22_on_delivery_success()
	elif r["result"] == "failed":
		EconomyManager.stat_add("quest_failed")
		EconomyManager.v22_on_quest_failed()
		# 긴급 요청 실패는 게임오버가 아니라 용사가 쓰러진다 (선반 아이템 절반이 바닥에 떨어진다)
		# no_failures 는 과적 게임오버만 막는다 (튜토리얼 실습 중에도 쓰러짐 페널티는 1회 적용)
		failures.add_failure()  # 쓰러짐 횟수만 센다 (게임오버와 무관)
		hero_collapsed.emit(failures.count)
	quest_result.emit(r)
	# 게임오버 뒤에는 대기 중인 퀘스트를 시작하지 않는다
	if flow.state == DungeonFlow.State.GAME_OVER:
		return
	_try_pending()


## 긴급 요청 후보: 지금 선반 · 바닥 · 손 · 전달 영역 (포탈) 에 있는 아이템 (실제 개체).
## 포탈 아이템은 요청 판정 전에 맵으로 흩으므로 (before_start) 후보에 넣는다 (0.12.2)
func _quest_items() -> Array:
	var out: Array = []
	for item: ItemInstance in ItemManager.items.values():
		if item.state == ItemInstance.State.STORED or item.state == ItemInstance.State.INCOMING or item.state == ItemInstance.State.CARRIED or item.state == ItemInstance.State.DELIVERED:
			out.append(item)
	return out
