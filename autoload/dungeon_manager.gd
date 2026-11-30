# DungeonManager (오토로드, U3). 던전 흐름 · 퀘스트 · 전달 공간 · 실패 누적을 묶는 창구
extends Node

signal intake_ready(count: int, kinds: Array)
signal quest_result(result: Dictionary)
signal game_over_reached(failures: int)
## 긴급 요청 실패: 용사가 쓰러진다 (쓰러진 횟수)
signal hero_collapsed(count: int)
## 바닥에 정리되지 않은 아이템이 이 개수 이상 쌓이면 게임오버 (사용자 결정: 40개, 바닥 아이템 기준)
const FLOOR_OVERFLOW := 40
signal floor_overflow_reached(count: int)
signal village_visit_ready()
signal delivery_changed()
signal quest_started()

var flow := DungeonFlow.new()
var delivery := DeliverySpace.new()
var quests := QuestController.new(delivery)
var failures := FailureCounter.new()
## 튜토리얼에서 켠다: 실패가 쌓여도 게임오버가 되지 않는다
var no_failures := false
var rng := RandomNumberGenerator.new()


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
	var r := quests.spawn(spec, _stored_kinds(), rng)
	if r["status"] == "started":
		quest_started.emit()
	_handle(_outcome(r))


## F1 디버그: 전투 중이면 퀘스트를 바로 발생시킨다
func debug_spawn_quest() -> void:
	if flow.state == DungeonFlow.State.IN_BATTLE:
		_handle(_outcome(quests.spawn(flow.quest_spec(), _stored_kinds(), rng)))


func start_dungeon(no: int) -> void:
	quests.clear_pending()
	flow.start(no, rng)


func start_battle() -> void:
	if flow.state == DungeonFlow.State.GAME_OVER:
		return
	var due := flow.begin_battle()
	for i in due:
		var r := quests.spawn(flow.quest_spec(), _stored_kinds(), rng)
		if r["status"] == "started":
			quest_started.emit()
		_handle(_outcome(r))


func finish_battle() -> void:
	var r := flow.finish_battle()
	intake_ready.emit(int(r["intake"]), r["fixed_kinds"])
	# 전투 보상 SP 증강: 전투 한 번에 +1 씩
	EconomyManager.add_run_sp(MetaService.point_rule("battle_finished") + EconomyManager.aug_count("battle_sp_add"))
	if r["completed"]:
		EconomyManager.add_run_sp(MetaService.point_rule("dungeon_clear"))
		# 대기열을 먼저 비운다: 던전 끝의 진행 중 퀘스트만 실패하고, 대기 퀘스트는 다음 던전으로 넘어가지 않는다
		quests.clear_pending()
		_handle(quests.fail_active())
		# 마지막 전투의 퀘스트 실패로 게임오버가 났다면 수면·저장으로 덮어쓰지 않는다
		if flow.state == DungeonFlow.State.GAME_OVER:
			return
		quests.clear_pending()
		flow.begin_sleep()
		SaveService.save_point("dungeon_clear")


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


## 바닥 게임오버 기준: 40 + 게임오버 완화 증강 (+5, 최대 2회) + 게임오버 완화 스킬 (+10 레벨마다)
func floor_limit() -> int:
	return FLOOR_OVERFLOW + 5 * int(EconomyManager.augments.get("floor_add", 0)) + MetaService.floor_limit_bonus()


## 바닥 (정리되지 않은) 아이템 개수
func floor_count() -> int:
	var n := 0
	for item: ItemInstance in ItemManager.items.values():
		if item.state == ItemInstance.State.INCOMING:
			n += 1
	return n


func _process(delta: float) -> void:
	if flow.state != DungeonFlow.State.GAME_OVER and floor_count() >= floor_limit():
		flow.game_over()
		floor_overflow_reached.emit(floor_count())
	if flow.is_ticking_quests() and quests.is_active():
		_handle(quests.tick(delta))
	if flow.tick_sleep(delta):
		village_visit_ready.emit()


## spawn 결과 중 끝난 퀘스트 결과만 꺼낸다
func _outcome(r: Dictionary) -> Dictionary:
	return r.get("result", {}) if r.get("status") == "started" else {}


## 끝난 퀘스트를 처리하고, 대기 중인 다음 퀘스트를 시작한다
func _handle(r: Dictionary) -> void:
	if r.is_empty():
		return
	if r["result"] == "success":
		# 요청 보상 SP 증강: 성공 한 번에 +2 씩
		EconomyManager.add_run_sp(int(r["sp"]) + 2 * EconomyManager.aug_count("quest_sp_add"))
	elif r["result"] == "failed":
		# 긴급 요청 실패는 게임오버가 아니라 용사가 쓰러진다 (선반 아이템 절반이 바닥에 떨어진다)
		if not no_failures:
			failures.add_failure()
			hero_collapsed.emit(failures.count)
	quest_result.emit(r)
	# 게임오버 뒤에는 대기 중인 퀘스트를 시작하지 않는다
	if flow.state == DungeonFlow.State.GAME_OVER:
		return
	for ended in quests.activate_pending(_stored_kinds(), rng):
		_handle(ended)


## 퀘스트 후보 종류: 선반, 바닥, 들고 있는 아이템 (사용자 확정)
func _stored_kinds() -> Array:
	var kinds: Array = []
	var kept := VillageRules.kept_kinds(VillageRules.load_config())
	for item: ItemInstance in ItemManager.items.values():
		var usable: bool = item.state == ItemInstance.State.STORED or item.state == ItemInstance.State.INCOMING or item.state == ItemInstance.State.CARRIED
		if usable and kept.has(item.data.item_id) and not kinds.has(item.data.item_id):
			kinds.append(item.data.item_id)
	return kinds
