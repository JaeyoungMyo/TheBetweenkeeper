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
signal village_visit_ready()
## 마지막 던전 (LAST_DUNGEON) 을 클리어해 판이 끝났다 (FR-31). 엔딩 연출은 미정 (D-17)
signal run_cleared()
## 던전 하나가 끝나 수면으로 넘어갔다 (마지막 던전 제외). 증강 제안을 여는 자리
signal dungeon_completed(dungeon_no: int)
signal delivery_changed()
signal quest_started()
## 보스전 (던전의 마지막 전투) 이 시작됐다
signal boss_started()
## 중간 보스전이 시작될 때 (0.10.0)
signal midboss_started()
## 요청이 시작될 때 판매 (전달) 영역에 있던 아이템: 맵에 무작위로 흩어진다
signal delivery_scattered(items: Array)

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


func _init() -> void:
	quests.before_start = _scatter_delivery


func _ready() -> void:
	rng.randomize()


## 새 게임: 던전 진행 값을 처음으로 되돌린다
func reset_run() -> void:
	quests.clear_pending()
	quests.quest = null
	delivery.items.clear()
	failures.reset()


## 지정한 퀘스트를 바로 발생 (튜토리얼용)
func spawn_quest_now(spec: Dictionary) -> void:
	if flow.state == DungeonFlow.State.GAME_OVER:
		return
	var r := quests.spawn(spec, _quest_items(), rng)
	if r["status"] == "started":
		_begin_quest()
	_handle(_outcome(r))


## F1 디버그: 전투 중이면 퀘스트를 바로 발생시킨다
func debug_spawn_quest() -> void:
	if flow.state == DungeonFlow.State.IN_BATTLE:
		_handle(_outcome(quests.spawn(flow.quest_spec(), _quest_items(), rng)))


## 요청이 시작될 때: 알림 (흩기는 판정 전에 QuestController.before_start 로 먼저 한다)
func _begin_quest() -> void:
	quest_started.emit()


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
	flow.start(no, rng)


func start_battle() -> void:
	if flow.state == DungeonFlow.State.GAME_OVER:
		return
	var due := flow.begin_battle()
	boss_queue = []
	if flow.is_any_boss_battle():
		quests.clear_pending()  # 보스전 · 중간 보스전에는 일반 요청을 내지 않는다: 미뤄 둔 일반 요청은 버린다
		boss_queue = flow.boss_quest_times()
		if flow.is_boss_battle():
			boss_started.emit()
		else:
			midboss_started.emit()
	for i in due:
		var spec := flow.quest_spec()
		spec["keep_potions"] = due - 1 - i  # 이 전투에서 뒤에 나올 요청 몫의 회복약은 남긴다 (0.12.5)
		var r := quests.spawn(spec, _quest_items(), rng)
		if r["status"] == "started":
			_begin_quest()
		_handle(_outcome(r))
	# 물건이 모자라 미뤄 둔 요청은 전투가 시작될 때 다시 본다 (QuestController.activate_pending)
	if flow.can_start_regular_quest():
		_try_pending()


## 미뤄 둔 요청을 다시 본다 (물건이 모였으면 시작)
func _try_pending() -> void:
	if quests.is_active() or quests.pending.is_empty():
		return
	var ended: Array = quests.activate_pending(_quest_items(), rng)
	if quests.is_active() or not ended.is_empty():
		_begin_quest()
	for e in ended:
		_handle(e)


## 보스전 진행: 보스전 시계 (요청 중에는 멈춤) 를 받아, 시각이 된 보스 요청을 낸다
func boss_tick(elapsed: float) -> void:
	if flow.state != DungeonFlow.State.IN_BATTLE or not flow.is_any_boss_battle():
		return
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
	if flow.is_any_boss_battle():
		quests.clear_pending()  # 보스 · 중간 보스 요청이 다음 전투로 넘어가지 않게
	var r := flow.finish_battle()
	intake_ready.emit(int(r["intake"]), r["fixed_kinds"])
	EconomyManager.add_run_sp(MetaService.point_rule("battle_finished"))
	if r["completed"]:
		EconomyManager.add_run_sp(MetaService.point_rule("dungeon_clear"))
		# 대기열을 먼저 비운다: 던전 끝의 진행 중 퀘스트만 실패하고, 대기 퀘스트는 다음 던전으로 넘어가지 않는다
		quests.clear_pending()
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
		SaveService.save_point("dungeon_clear")
		dungeon_completed.emit(flow.dungeon_no)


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
	# 걸린 시간 (엔딩 크레딧): 게임이 멈춘 동안에는 이 함수가 돌지 않으므로 메뉴 · 증강 창 시간은 빠진다
	_add_play_ms(delta)
	if not no_failures and flow.state != DungeonFlow.State.GAME_OVER and floor_count() > floor_limit():
		flow.game_over()
		floor_overflow_reached.emit(floor_count())
	if flow.is_ticking_quests() and quests.is_active():
		_handle(quests.tick(delta))
	if flow.tick_sleep(delta):
		village_visit_ready.emit()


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
	elif r["result"] == "failed":
		EconomyManager.stat_add("quest_failed")
		# 긴급 요청 실패는 게임오버가 아니라 용사가 쓰러진다 (선반 아이템 절반이 바닥에 떨어진다)
		if not no_failures:
			failures.add_failure()  # 쓰러짐 횟수만 센다 (게임오버와 무관)
			hero_collapsed.emit(failures.count)
	quest_result.emit(r)
	# 게임오버 뒤에는 대기 중인 퀘스트를 시작하지 않는다
	if flow.state == DungeonFlow.State.GAME_OVER:
		return
	if flow.state == DungeonFlow.State.IN_BATTLE or flow.state == DungeonFlow.State.READY:
		_try_pending()


## 긴급 요청 후보: 지금 선반 · 바닥 · 손 · 전달 영역 (포탈) 에 있는 아이템 (실제 개체).
## 포탈 아이템은 요청 판정 전에 맵으로 흩으므로 (before_start) 후보에 넣는다 (0.12.2)
func _quest_items() -> Array:
	var out: Array = []
	for item: ItemInstance in ItemManager.items.values():
		if item.state == ItemInstance.State.STORED or item.state == ItemInstance.State.INCOMING or item.state == ItemInstance.State.CARRIED or item.state == ItemInstance.State.DELIVERED:
			out.append(item)
	return out
