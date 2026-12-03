# EconomyManager (오토로드). 판 포인트(SP) · 증강 상점 · 판매 가치의 단일 창구 (레벨 · EXP · 골드 없음)
extends Node

var config: Dictionary
var augment_table: Array
## 증강 등급별 추첨 가중치 (data/augments/rarity.json)
var rarity_weights: Dictionary = {}
var augments: Dictionary = {}
## 선반이 최대(6개)인지: storage_room 이 선반을 늘릴 때 갱신한다. 최대면 선반 추가 후보를 뽑지 않는다
var shelves_full := false
## 이번 판에 남은 무료 리롤 (스킬 리롤 무료 레벨만큼 시작한다)
var free_rerolls := 0
## 레벨: 증강을 고를 때마다 오른다 (1에서 시작)
## 증강을 고른 횟수 (화면의 "증강 Lv." 표시). 레벨 · EXP 가 아니다
var augment_level := 1
## 이번 판에서 얻은 환생 포인트 (증강 등급마다 다르다, economy.json rebirth_by_rarity). 판이 끝나면 영구 환생 포인트로 옮겨진다
var run_rebirth := 0
## 이번 판의 스킬 포인트 (판이 끝나면 MetaService 로 옮겨진다). 증강 구매와 리롤에도 쓴다
var run_sp := 0
## 판 번호 (저장 복사로 같은 판의 포인트를 두 번 받지 않도록 MetaService 가 기억한다). 0 이면 아직 없음
var run_id := 0
## 증강 상점의 현재 후보 3개
var offers: Array = []
## 남은 증강 선택 횟수. 던전을 마치고 수면에 들어갈 때 1회 생기고, 한 장 사거나 다음 던전이 시작되면 사라진다
var augment_picks := 0
var rng := RandomNumberGenerator.new()


func _init() -> void:
	config = JSON.parse_string(FileAccess.get_file_as_string("res://data/economy/economy.json"))
	augment_table = JSON.parse_string(FileAccess.get_file_as_string("res://data/augments/augments.json"))
	rarity_weights = JSON.parse_string(FileAccess.get_file_as_string("res://data/augments/rarity.json"))["weights"]
	rng.randomize()


## 새 게임: 증강 · 포인트 · 상점을 처음으로 되돌린다
func reset_run() -> void:
	augments = {}
	shelves_full = false
	augment_level = 1
	run_rebirth = 0
	free_rerolls = MetaService.free_rerolls()
	run_sp = 0
	offers = []
	augment_picks = 0
	run_id = rng.randi_range(1, 2147483646)


## 판 안에서 스킬 포인트를 얻는다 (전투 3, 던전 클리어 9). 퀘스트 · 판매 보상도 SP 로 준다
## 판 SP 를 정해진 값으로 맞춘다 (저장 불러오기 · 적립 후 비우기). SP 를 바꾸는 곳은 이 파일뿐이다 (NFR-03)
func set_run_sp(value: int) -> void:
	run_sp = maxi(0, value)


func add_run_sp(value: int) -> void:
	run_sp += roundi(value * (1.0 + augment_bonus("sp_bonus")))


## 증강 구매 가격: 기본 + 구매 횟수마다 증가
func augment_price() -> int:
	return int(config["augment_price_base"]) + int(config["augment_price_step"]) * bought_count()


## 증강 한 장의 구매 가격: 기본 가격 x 등급 배수 (economy.json augment_price_by_rarity)
func price_of(a: Dictionary) -> int:
	var mult: float = float(config.get("augment_price_by_rarity", {}).get(a.get("rarity", "normal"), 1))
	var price := roundi(augment_price() * mult)
	# 가방 확장: 손에 드는 칸이 늘어날 때마다 가격이 오른다 (기본 2칸 기준, economy.json bag_price_per_slot)
	if str(a.get("id", "")).begins_with("bag_add"):
		price += int(config.get("bag_price_per_slot", 0)) * maxi(0, ItemManager.bag_size - 2)
	return price


func reroll_price() -> int:
	return int(config["augment_reroll_price"])


## 이번 판에 산 증강 수 (증강 값의 합이 아니라 고른 횟수)
func bought_count() -> int:
	var n := 0
	for id in augments:
		n += int(augments[id])
	return n


## 증강을 고른 횟수
func aug_count(id: String) -> int:
	return int(augments.get(id, 0))


func augment_bonus(id: String) -> float:
	for a: Dictionary in augment_table:
		if a["id"] == id:
			return float(a["value"]) * augments.get(id, 0)
	return 0.0


## 상점 후보를 새로 뽑는다. must 에 든 증강은 가능하면 먼저 넣는다 (튜토리얼 안내용)
## 가방이 최대(12)면 가방 확장 후보는 뽑지 않는다
func _draw_taken() -> Dictionary:
	var taken := augments.duplicate()
	if shelves_full:
		taken["shelf_add"] = 99
	if ItemManager.bag_size >= CarryRules.MAX_BAG:
		for a: Dictionary in augment_table:
			if a["id"].begins_with("bag_add"):
				taken[a["id"]] = int(a["max"])
	return taken


func refresh_offers(must: Array = []) -> void:
	offers = []
	for id in must:
		var a := _find(id)
		if not a.is_empty() and augments.get(id, 0) < int(a["max"]):
			offers.append(a)
	var rest := AugmentPool.draw(augment_table, _draw_taken(), 3, rng, rarity_weights)
	for a: Dictionary in rest:
		if offers.size() >= 3:
			break
		if not _has_offer(a["id"]):
			offers.append(a)


## 후보 한 개를 산다. SP 가 모자라면 아무 일도 없다. 산 뒤에는 후보를 새로 뽑는다
func buy_offer(index: int, items: Node, room: Node = null) -> bool:
	if index < 0 or index >= offers.size():
		return false
	var a: Dictionary = offers[index]
	var price := price_of(a)  # 구매 전 가격으로 낸다 (구매하면 가격이 오른다)
	if run_sp < price or not choose_augment(a["id"], items, room):
		return false
	run_sp -= price
	# 증강을 고르면 레벨이 오르고, 증강 등급만큼 환생 포인트를 얻는다
	augment_level += 1
	run_rebirth += int(config.get("rebirth_by_rarity", {}).get(a.get("rarity", "normal"), 1))
	refresh_offers()
	return true


## 수면 진입: 증강 선택 1회를 주고 후보를 새로 뽑는다 (must: 튜토리얼 안내용 후보)
func open_augment_pick(must: Array = []) -> void:
	augment_picks = 1
	refresh_offers(must)


## 다음 던전 시작: 쓰지 않은 선택은 사라진다
func close_augment_pick() -> void:
	augment_picks = 0


## 지금 증강을 고를 수 있는지 (상점을 열 수 있는지)
func can_pick_augment() -> bool:
	return augment_picks > 0


## 선택 1회를 써서 후보 한 장을 산다. 선택이 없거나 SP 가 모자라면 아무 일도 없다
func buy_pick(index: int, items: Node, room: Node = null) -> bool:
	if augment_picks <= 0 or not buy_offer(index, items, room):
		return false
	augment_picks -= 1
	return true


## 리롤: SP 를 내고 후보를 다시 뽑는다
func reroll(items: Node = null, room: Node = null) -> bool:
	if free_rerolls > 0:
		free_rerolls -= 1
		refresh_offers()
		return true
	if run_sp < reroll_price():
		return false
	run_sp -= reroll_price()
	refresh_offers()
	return true


## 증강 적용. room 이 있으면 선반 · 칸 증강을 실제 선반에 적용한다 (SP 는 buy_offer 가 낸다)
func choose_augment(id: String, items: Node, room: Node = null) -> bool:
	for a: Dictionary in augment_table:
		if a["id"] == id and augments.get(id, 0) < int(a["max"]):
			# 효과가 실제로 적용될 때만 횟수를 올린다 (최대 선반 · 칸이면 구매가 실패하고 SP 도 나가지 않는다)
			if id.begins_with("bag_add"):
				if not items.upgrade_bag(int(a["value"])):
					return false
			elif id == "shelf_add" and room != null:
				if not room.grant_shelf():
					return false
			elif id == "slot_add" and room != null:
				if not room.add_slot_next():
					return false
			augments[id] = augments.get(id, 0) + 1
			MetaService.record_augment(id)
			return true
	return false


func _find(id: String) -> Dictionary:
	for a: Dictionary in augment_table:
		if a["id"] == id:
			return a
	return {}


func _has_offer(id: String) -> bool:
	for a: Dictionary in offers:
		if a["id"] == id:
			return true
	return false
