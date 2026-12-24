# 주문서 지속 효과 (오토로드). 발동 · 남은 시간 · 배율 조회. design.md 3절 · SCR-05, SCR-08 ~ SCR-13
extends Node

signal triggered(effect: Dictionary)
## 가방 칸 보너스 등 목록 표시에 영향이 있는 변화 (시작 · 끝)
signal changed
## 지속 효과가 자연 만료됐다 (발동 중 교체 · 던전 종료 · 해제는 제외). 가벼운 짐 만료 처리에 쓴다 (DEC-06)
signal expired(effect: Dictionary)

## 그룹별 현재 지속 효과: {"id": String, "left": float, "effect": Dictionary}
var _active := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	DungeonManager.dungeon_completed.connect(func(_no: int) -> void: clear())
	DungeonManager.village_visit_ready.connect(clear)
	DungeonManager.run_cleared.connect(clear)


## 주문서를 발동한다. 지속 효과는 여기서 등록하고, 즉시 효과는 호출한 쪽이 처리한다
func cast(rng: RandomNumberGenerator, forced_id: String = "") -> Dictionary:
	# forced_id: F1 디버그 전용 (특정 효과 직접 적용). 비어 있으면 실제 추첨
	var e := ScrollEffects.find(forced_id) if forced_id != "" else ScrollEffects.roll(rng)
	if e.is_empty():
		e = ScrollEffects.roll(rng)
	MetaService.record_scroll(str(e["id"]))  # 도감: 처음 발동한 효과 기록
	if e["kind"] == "timed":
		_apply_timed(e)
	triggered.emit(e)
	changed.emit()
	return e


func _apply_timed(e: Dictionary) -> void:
	var group: String = e["group"]
	var seconds: float = e["seconds"]
	var cur: Dictionary = _active.get(group, {})
	if not cur.is_empty() and cur["id"] == e["id"]:
		# 같은 효과 재발동: 남은 시간에 더하되 상한을 넘지 않는다 (SCR-09)
		cur["left"] = minf(float(cur["left"]) + seconds, ScrollEffects.MAX_REMAIN)
		cur["max"] = maxf(float(cur["max"]), float(cur["left"]))
		return
	# 다른 효과가 같은 그룹이면 마지막 것만 남긴다 (SCR-10)
	var left := minf(seconds, ScrollEffects.MAX_REMAIN)
	_active[group] = {"id": e["id"], "left": left, "max": left, "effect": e}


func _process(delta: float) -> void:
	if _active.is_empty() or LastRequestMode.running:  # 창이 열려 있어도 효과 시간은 흐른다 (INV-15, SCR-12 시간 정지 폐지)
		return
	for group in _active.keys():
		var cur: Dictionary = _active[group]
		cur["left"] = float(cur["left"]) - delta
		if float(cur["left"]) <= 0.0:
			_active.erase(group)
			expired.emit(cur["effect"])
			changed.emit()


## 지속 효과 하나를 해제한다 (F1 디버그). 해제했으면 true. 즉시 효과는 해제 대상이 아니다 (기록에서 역산하지 않는다)
func remove_effect(id: String) -> bool:
	for group in _active.keys():
		if str(_active[group]["id"]) == id:
			_active.erase(group)
			changed.emit()
			return true
	return false


func is_active_effect(id: String) -> bool:
	for group in _active.keys():
		if str(_active[group]["id"]) == id:
			return true
	return false


## 던전 종료 · 마을 방문 · 런 종료: 지속 효과를 모두 끊는다 (SCR-11, SCR-13)
func clear() -> void:
	_active.clear()


func speed_mul() -> float:
	return _mul("speed")


func pickup_mul() -> float:
	return _mul("pickup")


## 가방 칸 보너스 (가벼운 짐)
func bag_bonus() -> int:
	var cur: Dictionary = _active.get("bag", {})
	if cur.is_empty():
		return 0
	return int(cur["effect"].get("bag", 0))


func _mul(group: String) -> float:
	var cur: Dictionary = _active.get(group, {})
	if cur.is_empty():
		return 1.0
	return float(cur["effect"]["mul"])


## HUD 용 목록: 남은 초와 좋음 여부
func active_list() -> Array:
	var out: Array = []
	for group in _active.keys():
		var cur: Dictionary = _active[group]
		var mx := maxf(float(cur["max"]), 0.001)
		out.append({"id": cur["id"], "name": cur["effect"]["name"], "left": cur["left"], "frac": clampf(float(cur["left"]) / mx, 0.0, 1.0), "good": cur["effect"]["good"]})
	return out
