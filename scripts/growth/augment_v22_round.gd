# 증강 V2.2 회차 상태 (순수 로직 + 직렬화). 던전 클리어 후 수면 전 선택 1회를 관리한다.
# 단계: idle (아직 없음) → pending (클리어 확정, 후보 미생성) → offered (후보 제시 중) → done (고르거나 넘김)
# 후보는 상태에 저장된 ID 로 복원하고, 리롤 때만 새로 뽑는다. 추첨 RNG 는 (런 번호, 회차, 리롤 번호)로 결정적이다.
class_name AugmentV22Round
extends RefCounted

const CARDS_PATH := "res://data/augments/augments_v22.json"
const MAX_REROLLS_PER_ROUND := 2
## 회차별 등급 확률 (노말 · 레어 · 에픽 %). 기획 V2.2 표
const RARITY_TABLE := {
	1: [0, 100, 0], 2: [100, 0, 0], 3: [60, 40, 0], 4: [0, 0, 100], 5: [100, 0, 0],
	6: [40, 60, 0], 7: [0, 100, 0], 8: [0, 0, 100], 9: [20, 60, 20],
}
const RARITY_NAMES := ["normal", "rare", "epic"]
const PAID_BASE := 3

static var _cards_cache: Array = []

var stage := "idle"
var dungeon_no := 0
var rarity := ""
var offer_ids: Array = []
var seen_ids: Array = []
## 이번 회차에 쓴 리롤 (무료 포함, 최대 2)
var rerolls_used := 0
## 이번 회차에 쓴 유료 리롤 (가격 단계: 3 → 6)
var paid_used := 0
## 리롤 번호 (추첨 시드에 쓴다, 저장된다)
var reroll_index := 0


static func cards() -> Array:
	if _cards_cache.is_empty():
		_cards_cache = JSON.parse_string(FileAccess.get_file_as_string(CARDS_PATH))
	return _cards_cache


static func card_by_id(id: String) -> Dictionary:
	for c: Dictionary in cards():
		if c["id"] == id:
			return c
	return {}


## 클리어 확정: 후보를 아직 뽑지 않고 대기 상태로 둔다
func mark_pending(no: int) -> void:
	if stage == "offered":
		return
	stage = "pending"
	dungeon_no = no
	offer_ids = []
	seen_ids = []
	rerolls_used = 0
	paid_used = 0
	reroll_index = 0


## 후보를 준비한다. 이미 제시 중이면 저장된 후보를 그대로 돌려준다 (다시 뽑지 않는다)
func open(no: int, run_seed: int, held: Array, blocked: Array = []) -> Array:
	if stage == "offered":
		return _offers_from_ids()
	if stage == "done" or stage == "idle":
		return []
	dungeon_no = no
	var rng := _rng(run_seed, dungeon_no, 0)
	rarity = _roll_rarity(rng)
	var res := AugmentV22Draw.draw(cards(), rarity, {"held": held, "blocked": blocked, "first": dungeon_no == 1}, rng)
	offer_ids = _ids_of(res["offers"])
	_remember_offers()
	stage = "offered"
	return res["offers"]


## 리롤 결과. 반환: {ok, reason, offers}. 무료 · 유료 차감은 호출한 쪽이 한다 (ok 일 때만)
func reroll(run_seed: int, held: Array, blocked: Array = []) -> Dictionary:
	if stage != "offered":
		return {"ok": false, "reason": "not_offered", "offers": []}
	if rerolls_used >= MAX_REROLLS_PER_ROUND:
		return {"ok": false, "reason": "round_limit", "offers": []}
	var next_index := reroll_index + 1
	var rng := _rng(run_seed, dungeon_no, next_index)
	var res := AugmentV22Draw.draw(cards(), rarity, {"held": held, "blocked": blocked, "previous": offer_ids, "seen": seen_ids, "first": false}, rng)
	var new_ids := _ids_of(res["offers"])
	if new_ids.is_empty() or _same_set(new_ids, offer_ids):
		return {"ok": false, "reason": "no_new_set", "offers": _offers_from_ids()}
	return {"ok": true, "reason": "", "offers": res["offers"], "next_index": next_index, "new_ids": new_ids}


## 리롤 확정 (차감 후 호출). 새 후보를 저장한다
func commit_reroll(next_index: int, new_ids: Array, paid: bool) -> void:
	reroll_index = next_index
	offer_ids = new_ids
	_remember_offers()
	rerolls_used += 1
	if paid:
		paid_used += 1


func _remember_offers() -> void:
	for id in offer_ids:
		if not seen_ids.has(id):
			seen_ids.append(id)


## 다음 유료 리롤 가격 (회차 안에서 3 → 6)
func next_paid_price() -> int:
	return PAID_BASE * (paid_used + 1)


func pick_done() -> void:
	stage = "done"
	offer_ids = []


func skip_done() -> void:
	stage = "done"
	offer_ids = []


func is_active() -> bool:
	return stage == "pending" or stage == "offered"


func to_dict() -> Dictionary:
	return {
		"stage": stage, "dungeon_no": dungeon_no, "rarity": rarity, "offer_ids": offer_ids.duplicate(), "seen_ids": seen_ids.duplicate(),
		"rerolls_used": rerolls_used, "paid_used": paid_used, "reroll_index": reroll_index,
	}


static func from_dict(d: Dictionary) -> AugmentV22Round:
	var r := AugmentV22Round.new()
	r.stage = str(d.get("stage", "idle"))
	r.dungeon_no = int(d.get("dungeon_no", 0))
	r.rarity = str(d.get("rarity", ""))
	r.offer_ids = d.get("offer_ids", []).duplicate()
	r.seen_ids = d.get("seen_ids", r.offer_ids).duplicate()
	r.rerolls_used = int(d.get("rerolls_used", 0))
	r.paid_used = int(d.get("paid_used", 0))
	r.reroll_index = int(d.get("reroll_index", 0))
	return r


func _offers_from_ids() -> Array:
	var out: Array = []
	for id in offer_ids:
		var c := card_by_id(str(id))
		if not c.is_empty():
			out.append(c)
	return out


static func _ids_of(offers: Array) -> Array:
	var out: Array = []
	for c: Dictionary in offers:
		out.append(c["id"])
	return out


static func _same_set(a: Array, b: Array) -> bool:
	var x := a.duplicate()
	var y := b.duplicate()
	x.sort()
	y.sort()
	return x == y


static func _rng(run_seed: int, no: int, index: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash([run_seed, no, index])
	return r


func _roll_rarity(rng: RandomNumberGenerator) -> String:
	var w: Array = RARITY_TABLE.get(dungeon_no, [100, 0, 0])
	var roll := rng.randf() * 100.0
	for i in 3:
		roll -= float(w[i])
		if roll < 0.0:
			return RARITY_NAMES[i]
	return "normal"
