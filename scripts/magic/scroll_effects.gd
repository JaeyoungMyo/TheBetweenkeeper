# 주문서 효과 표와 추첨 (순수 로직, 노드 없음). design.md 4절 · requirements SCR-01 ~ SCR-08
class_name ScrollEffects
extends RefCounted

## 입고 아이템 한 개마다 주문서가 나올 확률 (SCR-01)
const SCROLL_CHANCE := 0.015
const SCROLL_ITEM_ID := "scroll"
## 같은 지속 효과가 다시 발동하면 남은 시간을 더하되 이 값을 넘지 않는다 (SCR-09)
const MAX_REMAIN := 60.0

## kind: "timed" (지속) 또는 "instant" (즉시). group: 같은 그룹은 마지막 효과 하나만 적용 (SCR-10)
## mul: 지속 효과의 배율 (속도 · 줍기 범위), bag: 가방 칸 보너스, good: 좋은 효과 여부
const EFFECTS := [
	{"id": "speed_x2", "name": "질풍", "kind": "timed", "group": "speed", "mul": 2.0, "seconds": 30.0, "weight": 20, "good": true},
	{"id": "pickup_range_x2", "name": "날쌘 손", "kind": "timed", "group": "pickup", "mul": 2.0, "seconds": 20.0, "weight": 15, "good": true},
	{"id": "bag_light", "name": "가벼운 짐", "kind": "timed", "group": "bag", "bag": 3, "seconds": 30.0, "weight": 12, "good": true},
	{"id": "floor_clear", "name": "정리", "kind": "instant", "weight": 5, "good": true},
	{"id": "sp_gain", "name": "지혜", "kind": "instant", "sp": 3, "weight": 10, "good": true},
	{"id": "sp_random", "name": "영감", "kind": "instant", "sp_min": 1, "sp_max": 10, "weight": 20, "good": true},
	{"id": "shelf_sort", "name": "정돈", "kind": "instant", "weight": 8, "good": true},
	{"id": "speed_half", "name": "둔화", "kind": "timed", "group": "speed", "mul": 0.5, "seconds": 30.0, "weight": 5, "good": false},
	{"id": "slow_pickup", "name": "무거운 손", "kind": "timed", "group": "pickup", "mul": 0.5, "seconds": 20.0, "weight": 5, "good": false},
]


static func find(id: String) -> Dictionary:
	for e in EFFECTS:
		if e["id"] == id:
			return e
	return {}


static func total_weight() -> int:
	var sum := 0
	for e in EFFECTS:
		sum += int(e["weight"])
	return sum


## 입고 한 개가 주문서인지 추첨한다 (SCR-01)
static func is_scroll_roll(rng: RandomNumberGenerator) -> bool:
	return rng.randf() < SCROLL_CHANCE


## 주문서 효과 하나를 가중치로 고른다 (SCR-03, SCR-04). 불발은 없다
static func roll(rng: RandomNumberGenerator) -> Dictionary:
	var pick := rng.randi_range(1, total_weight())
	var acc := 0
	for e in EFFECTS:
		acc += int(e["weight"])
		if pick <= acc:
			return e
	return EFFECTS[EFFECTS.size() - 1]
