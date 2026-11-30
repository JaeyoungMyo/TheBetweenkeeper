# 마을 판매 (v1.1 6차): 시간 안에 전달 선반에 넣은 판매 가능 아이템은 바로 팔린다 (N개마다 SP 1).
# 성공 · 실패는 없다. 시간이 끝나면 남은 것은 맵으로 돌아간다. 아이템을 많이 비울수록 다음 던전을 더 채울 수 있다.
class_name VillageFlow
extends RefCounted

signal sell_finished(result: Dictionary)

enum State { CLOSED, SELL, DONE }

var state: State = State.CLOSED
var output: DeliverySpace
var config: Dictionary
## 아이템을 맵에 놓는 콜백. 인자: ItemInstance (위치는 콜백이 정한다)
var _place: Callable
var time_left := 0.0
var sold := 0
var sp := 0


func _init(space: DeliverySpace, place: Callable) -> void:
	output = space
	_place = place
	config = VillageRules.load_config()


## override.time_limit 이 있으면 그 시간 (튜토리얼), 없으면 던전 번호에 맞춘 시간
func open(override: Dictionary = {}, dungeon_no: int = 1) -> void:
	config = VillageRules.load_config(dungeon_no)
	state = State.SELL
	sold = 0
	sp = 0
	time_left = float(override["time_limit"]) if override.has("time_limit") else VillageRules.time_limit(config, DungeonManager.flow.dungeon_no)
	# 방문 전에 이미 전달 선반에 있던 판매 가능 아이템도 판다
	_sell_ready()


## 매 프레임: 남은 시간이 끝나면 마친다
func tick(delta: float) -> void:
	if state != State.SELL:
		return
	time_left -= delta
	if time_left <= 0.0:
		time_left = 0.0
		_end()


## 전달 선반이 바뀔 때마다: 판매 가능한 것은 바로 판다
func on_output_changed() -> void:
	if state == State.SELL:
		_sell_ready()


## 플레이어가 판매를 일찍 끝낸다 (Enter): 지금까지 넣은 것만 팔고, 남은 것은 맵으로 돌아간다
func finish_now() -> void:
	if state == State.SELL:
		_end()


func close() -> void:
	state = State.CLOSED


## 전달 선반의 아이템을 판다. 분류별 보관 최소치 (reserve) 를 넘는 만큼만 판다
func _sell_ready() -> void:
	for item: ItemInstance in output.items.duplicate():
		if _holding_category(item.data.category) <= VillageRules.reserve_for(config, item):
			continue
		output.items.erase(item)
		item.state = ItemInstance.State.SOLD
		sold += 1
		# 판매 아이템 N개마다 SP 1 (economy 설정 sell_items_per_sp)
		if sold % int(config["sell_items_per_sp"]) == 0:
			sp += 1
			EconomyManager.add_run_sp(1)


## 판매 퀘스트 목록: 지금 팔 수 있는 종류와 개수 (가진 수 - 보관 최소치). 없으면 "없음"
func pending_sales() -> String:
	var counts := {}
	var reserve := {}
	for item: ItemInstance in ItemManager.items.values():
		if item.state == ItemInstance.State.SOLD:
			continue
		var cat: String = item.data.category
		counts[cat] = int(counts.get(cat, 0)) + 1
		reserve[cat] = VillageRules.reserve_for(config, item)
	var parts := PackedStringArray()
	for cat in counts:
		var n: int = int(counts[cat]) - int(reserve[cat])
		if n > 0:
			parts.append("%s %d개" % [cat, n])
	return ", ".join(parts) if not parts.is_empty() else "없음"


## 같은 분류로 아직 팔지 않고 가진 아이템 수 (보관 · 바닥 · 손 · 전달 선반)
func _holding_category(cat: String) -> int:
	var n := 0
	for item: ItemInstance in ItemManager.items.values():
		if item.data.category == cat and item.state != ItemInstance.State.SOLD:
			n += 1
	return n


func _end() -> void:
	state = State.DONE
	# 남은 아이템 (판매 제외 품목 포함) 은 맵으로 옮긴다
	for item in output.remove_all():
		item.state = ItemInstance.State.INCOMING
		_place.call(item)
	sell_finished.emit({"result": "done", "sold": sold, "sp": sp})
