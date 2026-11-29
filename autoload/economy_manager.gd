# EconomyManager (오토로드). EXP · 증강 · 판매 가치의 단일 창구 (골드 없음: 선반 · 칸 · 가방도 증강으로 얻는다)
extends Node

signal exp_changed(level: int, exp: int)
signal level_up(level: int)

var config: Dictionary
var augment_table: Array
## 증강 등급별 추첨 가중치 (data/augments/rarity.json)
var rarity_weights: Dictionary = {}
var level := 1
var exp_points := 0
var pending_choices := 0
## 증강 선택 허용 여부 (튜토리얼 중에는 끈다)
var choices_enabled := true
var augments: Dictionary = {}
## 이번 판의 스킬 포인트 (판이 끝나면 MetaService 로 옮겨진다)
var run_sp := 0
## 판 번호 (저장 복사로 같은 판의 포인트를 두 번 받지 않도록 MetaService 가 기억한다). 0 이면 아직 없음
var run_id := 0
var rng := RandomNumberGenerator.new()


func _init() -> void:
	config = JSON.parse_string(FileAccess.get_file_as_string("res://data/economy/economy.json"))
	augment_table = JSON.parse_string(FileAccess.get_file_as_string("res://data/augments/augments.json"))
	rarity_weights = JSON.parse_string(FileAccess.get_file_as_string("res://data/augments/rarity.json"))["weights"]
	rng.randomize()


func _ready() -> void:
	ItemManager.item_stored.connect(func(item: ItemInstance) -> void: grant_exp(item))


## 새 게임: EXP · 증강을 처음으로 되돌린다
func reset_run() -> void:
	level = 1
	exp_points = 0
	pending_choices = 0
	choices_enabled = true
	augments = {}
	run_sp = 0
	run_id = rng.randi_range(1, 2147483646)


## 판 안에서 스킬 포인트를 얻는다: 전투 1, 던전 클리어 3, 긴급 요청 성공 2, 판매 성공 2
func add_run_sp(value: int) -> void:
	run_sp += value


func augment_bonus(id: String) -> float:
	for a: Dictionary in augment_table:
		if a["id"] == id:
			return float(a["value"]) * augments.get(id, 0)
	return 0.0


func exp_to_next() -> int:
	return ExpCalculator.to_next(level, int(config["level_base"]), int(config["level_step"]))


## 아이템마다 최초 1회만 지급 (FR-10)
func grant_exp(item: ItemInstance) -> bool:
	if item.is_exp_claimed:
		return false
	item.is_exp_claimed = true
	var base: int = item.data.exp_value if item.data.exp_value > 0 else item.weight() * int(config["exp_per_weight"])
	add_exp(roundi(base * (1.0 + augment_bonus("exp"))))
	return true


func add_exp(amount: int) -> void:
	var r := ExpCalculator.apply(level, exp_points, amount, int(config["level_base"]), int(config["level_step"]))
	level = r["level"]
	exp_points = r["exp"]
	if choices_enabled:
		pending_choices += r["gained"]
	exp_changed.emit(level, exp_points)
	if r["gained"] > 0:
		level_up.emit(level)


func draw_choices() -> Array:
	return AugmentPool.draw(augment_table, augments, 3, rng, rarity_weights)


## 증강 고르기. room 이 있으면 선반 · 칸 증강을 실제 선반에 적용한다
func choose_augment(id: String, items: Node, room: Node = null) -> bool:
	if pending_choices <= 0:
		return false
	for a: Dictionary in augment_table:
		if a["id"] == id and augments.get(id, 0) < int(a["max"]):
			augments[id] = augments.get(id, 0) + 1
			pending_choices -= 1
			match id:
				"carry":
					items.upgrade_multiplier()
				"bag_add":
					items.upgrade_bag()
				"shelf_add":
					if room != null:
						room.grant_shelf()
				"slot_add":
					if room != null:
						room.add_slot_to_all()
			return true
	return false


## 판매 가치: 기본 가격 x (판매 증강) x 분류 비율. 판매는 마을 방문의 판매 퀘스트로만 한다 (직접 판매 없음)
## 분류 비율: 무기 · 방어구 (장비) 90%, 재료 · 주문서 (잡템) 100%. 물약은 마을 판매에서 제외 (village.json)
func sell_price(data: ItemData) -> int:
	var base: int = data.base_price if data.base_price > 0 else data.weight * int(config["price_per_weight"])
	var rates: Dictionary = config.get("sell_rate_by_category", {})
	var rate: float = float(rates.get(data.category, 1.0))
	return roundi(base * (1.0 + augment_bonus("sell")) * rate)


## 판매 퀘스트 한 개의 가치 → EXP (골드 대신). 비율은 economy.json sell_exp_rate
func sell_exp_value(data: ItemData) -> int:
	return roundi(sell_price(data) * float(config.get("sell_exp_rate", 0.2)))
