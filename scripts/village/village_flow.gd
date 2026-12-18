# 마을 판매 (v1.3): 판매가 열릴 때 분류별 판매 목록 (가진 수 - 보관 최소치) 을 고정한다.
# 전달 영역에 넣은 아이템은 목록에 그 분류가 남아 있으면 바로 팔리고 목록이 하나 준다.
# 목록에 없는 아이템은 용사가 "이건 아니잖아!" 하며 맵 아무 곳에 던진다. 목록을 다 비우면 바로 끝난다.
class_name VillageFlow
extends RefCounted

signal sell_finished(result: Dictionary)
signal sp_granted(amount: int)  # 판매로 SP 가 실제 지급될 때마다 (STEP-04 연출용, 지급 로직 아님)
## 목록에 없는 아이템을 맵으로 던졌을 때
signal rejected(item: ItemInstance)

enum State { CLOSED, SELL, DONE }

var state: State = State.CLOSED
var output: DeliverySpace
var config: Dictionary
## 아이템을 맵에 놓는 콜백. 인자: ItemInstance (위치는 콜백이 정한다)
var _place: Callable
var time_left := 0.0
var sold := 0
var sp := 0
## 판매 목록: 분류 -> 남은 개수 (판매가 열릴 때 고정, 팔 때마다 줄어든다)
var sell_list: Dictionary = {}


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
	sell_list = build_list()
	# 방문 전에 이미 전달 선반에 있던 아이템도 판정한다. 팔 것이 없으면 바로 끝난다
	_sell_ready()
	if state == State.SELL and sell_list.is_empty():
		_end()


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


## 지금 가진 아이템 (팔지 않은 것 전부) 으로 판매 목록을 만든다: 분류별 (가진 수 - 보관 최소치) 가 1 이상인 것
func build_list() -> Dictionary:
	var counts := {}
	var reserve := {}
	for item: ItemInstance in ItemManager.items.values():
		if item.state == ItemInstance.State.SOLD:
			continue
		var cat: String = VillageRules.sell_key(config, item)
		counts[cat] = int(counts.get(cat, 0)) + 1
		reserve[cat] = VillageRules.reserve_for(config, item)
	var out := {}
	for cat in counts:
		var n: int = int(counts[cat]) - int(reserve[cat])
		if n > 0:
			out[cat] = n
	return out


## 튜토리얼처럼 판매 도중 아이템을 다시 깔았을 때 목록을 새로 만든다
func rebuild_list() -> void:
	if state == State.SELL:
		sell_list = build_list()


## 전달 선반의 아이템을 판정한다. 목록에 남은 분류면 팔고, 아니면 맵으로 던진다
func _sell_ready() -> void:
	for item: ItemInstance in output.items.duplicate():
		var cat: String = VillageRules.sell_key(config, item)
		output.items.erase(item)
		if int(sell_list.get(cat, 0)) <= 0:
			item.state = ItemInstance.State.INCOMING
			_place.call(item)
			rejected.emit(item)
			continue
		sell_list[cat] = int(sell_list[cat]) - 1
		if int(sell_list[cat]) <= 0:
			sell_list.erase(cat)
		item.state = ItemInstance.State.SOLD
		sold += 1
		# 판매 아이템 N개마다 SP 1 (economy 설정 sell_items_per_sp)
		if sold % int(config["sell_items_per_sp"]) == 0:
			sp += 1
			EconomyManager.add_run_sp(1)
			sp_granted.emit(1)
	if state == State.SELL and sell_list.is_empty():
		_end()


## 판매 창 목록: 한 줄에 분류 하나 ("무기 ×2"). 분류 이름 순
func list_lines() -> PackedStringArray:
	var out := PackedStringArray()
	var keys := sell_list.keys()
	keys.sort()
	for cat in keys:
		out.append("%s ×%d" % [cat, int(sell_list[cat])])
	return out


func _end() -> void:
	state = State.DONE
	# 남은 아이템 (판매 제외 품목 포함) 은 맵으로 옮긴다
	for item in output.remove_all():
		item.state = ItemInstance.State.INCOMING
		_place.call(item)
	EconomyManager.stat_add("sold", sold)
	sell_finished.emit({"result": "done", "sold": sold, "sp": sp})
