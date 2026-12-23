# 퀘스트 진행 관리 (U3 BR-U3-05~07, 09~15, 21). 한 번에 1건만 진행, 나머지는 대기열
class_name QuestController
extends RefCounted

var quest: Quest = null
var delivery: DeliverySpace
var pending: Array[Dictionary] = []
## 요청을 판정하기 직전에 부른다 (DungeonManager: 전달 영역에 남은 아이템을 먼저 흩는다)
var before_start: Callable = Callable()


func _init(space: DeliverySpace) -> void:
	delivery = space


func is_active() -> bool:
	return quest != null and quest.status == Quest.Status.ACTIVE


## 진행 중이고 경보 대상인 요청 (사이렌 · 긴급 BGM 기준). 명시적 spec["alarm"] 값만 본다
func alarm_active() -> bool:
	return is_active() and quest.alarm


## spec: {quantity, time_limit, sp, potion}. 진행 중이면 대기열에 넣는다 (BR-U3-07)
func spawn(spec: Dictionary, items: Array, rng: RandomNumberGenerator) -> Dictionary:
	if is_active():
		pending.append(spec)
		return {"status": "queued"}
	return _start(spec, items, rng)


func _start(spec: Dictionary, items: Array, rng: RandomNumberGenerator) -> Dictionary:
	var lines: Array = spec["fixed_lines"].duplicate(true) if spec.has("fixed_lines") else QuestRules.build_lines_from_items(items, int(spec["quantity"]), rng, str(spec.get("potion", "")), int(spec.get("keep_potions", 0)), spec.get("categories", []))
	if lines.is_empty():
		# 고정 요청은 버린다. 일반 · 보스 요청은 물건이 모자라면 요청을 내지 않고 바로 실패 (용사가 쓰러진다, 0.11.0)
		return {"status": "skipped"} if spec.has("fixed_lines") else {"status": "short"}
	quest = Quest.new(lines, float(spec["time_limit"]), int(spec["sp"]), bool(spec.get("alarm", true)))
	quest.start()
	if before_start.is_valid():
		before_start.call()  # 앞 요청에 넣고 남은 아이템으로 새 요청이 바로 성공하지 않게, 판정 전에 흩는다
	return {"status": "started", "result": _evaluate()}


## 전달 공간이 바뀔 때마다 호출. 끝났으면 결과 (빈 딕셔너리 = 변화 없음)
func on_delivery_changed() -> Dictionary:
	if not is_active():
		return {}
	return _evaluate()


func tick(delta: float) -> Dictionary:
	if not is_active():
		return {}
	if quest.tick(delta):
		quest.status = Quest.Status.FAILED
		return {"result": "failed"}
	return {}


## 던전 완료 시 진행 중 퀘스트 실패 처리 (BR-U3-21). 전달 공간은 건드리지 않는다
func fail_active() -> Dictionary:
	if not is_active():
		return {}
	quest.status = Quest.Status.FAILED
	return {"result": "failed"}


## 끝난 뒤 대기 중인 퀘스트를 차례로 시작한다. 시작 결과 중 끝난 것만 돌려준다 (물건이 모자란 요청은 실패로 끝남)
func activate_pending(items: Array, rng: RandomNumberGenerator) -> Array:
	var ended: Array = []
	while not is_active() and not pending.is_empty():
		var r: Dictionary = _start(pending.pop_front(), items, rng)
		var inner: Dictionary = {"result": "failed", "short": true} if r["status"] == "short" else r.get("result", {})
		if not inner.is_empty():
			ended.append(inner)
	return ended


func clear_pending() -> void:
	pending.clear()


func _evaluate() -> Dictionary:
	quest.apply_counts(delivery.counts())
	if not quest.all_complete():
		return {}
	var taken := delivery.take(quest.consume_plan())  # BR-U3-12: 필요 개수만 꺼낸다
	quest.status = Quest.Status.SUCCESS
	return {"result": "success", "sp": quest.reward_sp}
