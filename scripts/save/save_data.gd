# 저장 데이터 조립 · 복원 (U5 BR-U5-06, 08; FD-U5-11 A). 진행 중 퀘스트는 저장하지 않는다
class_name SaveData
extends RefCounted

const VERSION := 5
const REQUIRED := ["version", "point", "dungeon_no", "failures", "augments", "bag_size", "tutorial_done", "village_visits", "items", "shelves", "run_sp", "run_rebirth"]


## 옛 아이템 id → 지금 id (ITEM-ASSET-01-STEP05 아이템 전면 교체). 저장 파일은 고치지 않고 불러올 때만 바꾼다.
## 개수 · 위치 · 상태는 그대로이고 종류만 같은 분류 (옛 재료는 음식 · 광물 · 자연물 · 전리품) 로 1:1 대체한다
const LEGACY_ITEM_IDS := {
	"acorn": "herb", "armor": "iron_armor", "arrow": "wolf_fang", "axe": "battle_hammer",
	"black_armor": "black_iron_armor", "blue_crystal": "ice_crystal", "boots": "fur_leather_armor", "bow": "curved_sword",
	"bread": "traveler_bread", "candle": "imp_horn", "carrot": "camp_stew", "chicken_leg": "dried_jerky",
	"coal": "iron_ore", "crown": "demon_king_crown", "crystal_ball": "dark_crystal", "cursed_book": "imp_horn",
	"dagger": "wooden_sword", "dark_orb": "dark_crystal", "demon_key": "imp_horn", "demon_ring": "ruby_ring",
	"demon_sword": "black_iron_sword", "dry_bone": "wolf_fang", "egg": "camp_stew", "eyeball": "dark_slime_gel",
	"fire_feather": "flame_flower", "fire_orb": "flame_crystal", "frost_crystal": "ice_crystal", "frozen_fish": "camp_stew",
	"gold_ore": "copper_ore", "grave_piece": "imp_horn", "helmet": "iron_helmet", "hide": "boar_hide",
	"ice_cube": "ice_crystal", "icicle": "ice_crystal", "jam": "traveler_bread", "jerky": "dried_jerky",
	"lava_rock": "flame_crystal", "leather_gloves": "leather_armor", "long_sword": "flame_greatsword", "meat_chunk": "dried_jerky",
	"medal": "copper_ring", "milk": "traveler_bread", "mushroom": "grilled_mushroom_skewer", "necklace": "ruby_ring",
	"obsidian": "dark_crystal", "old_coin": "copper_ring", "ore_box": "copper_ore", "pickaxe": "battle_hammer",
	"potato": "camp_stew", "purple_crystal": "dark_crystal", "rattlesnake": "scorpion_tail", "raw_meat": "dried_jerky",
	"rusty_chain": "gargoyle_wing", "sand_bag": "sandworm_carapace", "sausage": "dried_jerky", "scorpion": "scorpion_tail",
	"shield": "iron_armor", "short_blade": "wooden_sword", "sickle": "curved_sword", "skull": "wolf_fang",
	"snowball": "ice_crystal", "spear": "curved_sword", "spellbook": "imp_horn", "spider": "dark_slime_gel",
	"staff": "curved_sword", "sulfur": "flame_crystal", "sword": "iron_sword", "toadstool": "grilled_mushroom_skewer",
	"torn_banner": "boar_hide", "volcanic_stone": "flame_crystal"}


static func current_item_id(kind: String) -> String:
	return str(LEGACY_ITEM_IDS.get(kind, kind))


## 옛 저장 (버전 1) 을 새 형식으로 옮긴다: shop_visits → village_visits, point shop_clear → village_clear
static func migrate(d: Dictionary) -> Dictionary:
	if int(d.get("version", -1)) != 1:
		return d
	if d.has("shop_visits"):
		d["village_visits"] = d["shop_visits"]
		d.erase("shop_visits")
	if d.get("point", "") == "shop_clear":
		d["point"] = "village_clear"
	d["version"] = VERSION
	return d


## 형식 검사: 버전과 필수 키가 모두 있어야 한다 (잘못된 저장은 새 게임으로 처리)
static func is_valid(d: Dictionary) -> bool:
	if int(d.get("version", -1)) != VERSION:
		return false
	for key in REQUIRED:
		if not d.has(key):
			return false
	# 5-4-R5 QA-03: 값을 int() 로 바꾸기 전에 원시 자료형을 본다. 문자열 · bool · 소수 · 비유한 값은 거부 (JSON 정수 실수형은 허용)
	for key in ["run_sp", "run_rebirth", "run_id"]:
		if d.has(key) and not _raw_whole(d[key]):
			return false
	return d["items"] is Array and d["shelves"] is Array


static func _raw_whole(v: Variant) -> bool:
	if v is int:
		return true
	return v is float and is_finite(v) and v == floor(v)


## 아이템 상태 저장값. 전달 선반 · 들고 있는 아이템은 바닥 (incoming) 으로 되돌린다 (BR-U5-06)
static func _saved_state(state: ItemInstance.State) -> String:
	match state:
		ItemInstance.State.STORED:
			return "stored"
		ItemInstance.State.SOLD:
			return "sold"
		ItemInstance.State.TEMP:
			return "temp"
		ItemInstance.State.CARRIED:
			return "carried"
		ItemInstance.State.DELIVERED:
			return "delivered"
		_:
			return "incoming"


static func capture(shelves: Array, point: String, tutorial_done: bool, village_visits: int) -> Dictionary:
	var items := []
	for item: ItemInstance in ItemManager.items.values():
		if item.state == ItemInstance.State.SOLD:
			continue
		items.append({
			"id": item.instance_id,
			"kind": item.data.item_id,
			"stage": item.stage_id,
			"state": _saved_state(item.state),
			"facility": item.facility_id,
			"slot": item.slot_index,
			"inc": item.incident_id,
			"orf": item.origin_facility,
			"ors": item.origin_slot,
			"pos": [item.world_position.x, item.world_position.y],
		})
	return {
		"version": VERSION,
		"point": point,
		"dungeon_no": DungeonManager.flow.dungeon_no,
		"failures": DungeonManager.failures.count,
		"run_sp": EconomyManager.run_sp,
		"run_rebirth": EconomyManager.run_rebirth,
		"run_stats": EconomyManager.run_stats,
		"ending": EconomyManager.ending.to_dict(),
		"free_rerolls": EconomyManager.free_rerolls,
		"v22_mode": EconomyManager.v22_mode,
		"v22": EconomyManager.v22.to_dict(),
		"v22_run": EconomyManager.v22_run_to_dict(),
		"run_id": EconomyManager.run_id,
		"augments": EconomyManager.augments.duplicate(),
		"bag_size": ItemManager.bag_size,
		"tutorial_done": tutorial_done,
		"village_visits": village_visits,
		"items": items,
		"carried": ItemManager.carried_ids.duplicate(),  # R3 QA-01: 가방 소속 · 순서 (선택 키, 없으면 빈 가방)
		"next_item_id": ItemManager._next_id,
		"sleep_left": _sleep_checkpoint(),
		"shelves": shelves,
		"ext": DungeonManager.ext_capture(),
		"ending_choice": EconomyManager.ending_choice.duplicate(true),
		"true_ending": EconomyManager.true_phase,
		"true_plan": EconomyManager.true_plan.duplicate(true),
		"true_eligible": EconomyManager.true_eligible,
	}


static func _sleep_checkpoint() -> Variant:
	var flow := DungeonManager.flow
	if flow.state == DungeonFlow.State.SLEEP:
		return flow.sleep_left
	if flow.state == DungeonFlow.State.VILLAGE_HANDOFF:
		return 0.0
	return null


## 저장값을 자동 로드 (아이템 · SP · 실패 · 던전 번호 · 가방). 선반 배치는 StorageRoom 이 맡는다
static func _restored_state(saved: String) -> ItemInstance.State:
	match saved:
		"stored":
			return ItemInstance.State.STORED
		"sold":
			return ItemInstance.State.SOLD
		"temp":
			return ItemInstance.State.TEMP
		"carried":
			return ItemInstance.State.CARRIED
		"delivered":
			return ItemInstance.State.DELIVERED
	return ItemInstance.State.INCOMING


static func restore(d: Dictionary) -> void:
	ItemManager.items.clear()
	ItemManager.carried_ids.clear()
	ItemManager.bag_size = int(d["bag_size"])
	var max_id := 0
	for row: Dictionary in d["items"]:
		var data: ItemData = load("res://data/items/%s.tres" % current_item_id(str(row["kind"])))
		var item := ItemInstance.new(int(row["id"]), data, int(row["stage"]))
		item.state = _restored_state(str(row["state"]))
		item.facility_id = row["facility"]
		item.slot_index = int(row["slot"])
		item.incident_id = int(row.get("inc", 0))
		item.origin_facility = str(row.get("orf", ""))
		item.origin_slot = int(row.get("ors", -1))
		item.world_position = Vector2(float(row["pos"][0]), float(row["pos"][1]))
		ItemManager.items[item.instance_id] = item
		max_id = maxi(max_id, item.instance_id)
	var actions: Dictionary = d.get("v22_run", {})
	for key in ["first_pick", "first_store"]:
		for id in actions.get(key, []):
			max_id = maxi(max_id, int(id))
	ItemManager._next_id = maxi(max_id + 1, int(d.get("next_item_id", 1)))
	# R3 QA-01: 가방 순서를 그대로 되살린다. 없는 · 팔린 아이템 id 는 버린다 (옛 저장은 키가 없어 빈 가방)
	for raw in d.get("carried", []):
		var cid := int(raw)
		if ItemManager.items.has(cid) and ItemManager.items[cid].state != ItemInstance.State.SOLD and ItemManager.items[cid].state != ItemInstance.State.STORED and cid not in ItemManager.carried_ids:
			ItemManager.carried_ids.append(cid)
			ItemManager.items[cid].state = ItemInstance.State.CARRIED  # QA-01: 가방 소속은 상태로도 남긴다
	# QA-01: 진엔딩 판은 전달 공간 소속 (DELIVERED · 포털 목록) 을 그대로 되살린다.
	# 일반 판은 기존 정책대로 전달품을 바닥(INCOMING)으로 회수한다 (복원 시 DELIVERED → INCOMING).
	var true_run: bool = d.get("true_eligible", false) is bool and bool(d.get("true_eligible", false))
	for it: ItemInstance in ItemManager.items.values():
		if it.state == ItemInstance.State.DELIVERED:
			if true_run:
				DungeonManager.delivery.items.append(it)
			else:
				it.state = ItemInstance.State.INCOMING
	# 증강 · SP (EconomyManager 한 곳으로만 바꾼다, NFR-04)
	EconomyManager.reset_run()
	EconomyManager.augments = d["augments"]
	EconomyManager.set_run_sp(int(d.get("run_sp", 0)))
	# 옛 저장은 "level" 키를 썼다 (이름만 바뀜)
	EconomyManager.run_rebirth = int(d.get("run_rebirth", 0))
	EconomyManager.run_stats = d.get("run_stats", {}) if d.get("run_stats", {}) is Dictionary else {}
	# 멀티 엔딩 1단계: 옛 저장에는 판 안 엔딩 통계가 없다 → 조각 · H03 · H04 판정을 하지 않는다 (허위 달성 방지)
	# 히든 선택 대기 (없으면 빈 값): 저장 지점 "ending_choice" 에서만 채워진다
	EconomyManager.ending_choice = d.get("ending_choice", {}).duplicate(true) if d.get("ending_choice") is Dictionary else {}
	# 진엔딩 단계 (없으면 NONE: 구형 저장 호환). 허용 목록 밖의 값은 NONE 으로 둔다
	var phase := str(d.get("true_ending", "NONE"))
	EconomyManager.true_phase = phase if (phase == "NONE" or TrueEnding.is_pending(phase)) else "NONE"
	# 고정 정산 계획: 형식이 맞지 않으면 버린다 (지급 판정은 TrueEnding.plan_valid 가 다시 확인)
	EconomyManager.true_plan = TrueEnding.sanitize_plan(d.get("true_plan", {}))
	EconomyManager.true_eligible = d.get("true_eligible", false) is bool and bool(d.get("true_eligible", false))
	if d.has("ending"):
		EconomyManager.ending = EndingStats.from_dict(d["ending"])
	else:
		EconomyManager.ending = EndingStats.from_dict({})
		EconomyManager.ending.mark_incomplete()
	EconomyManager.free_rerolls = int(d.get("free_rerolls", 0))
	# V2.2 회차 상태 (옛 저장에는 없다 → 꺼진 채로 복원: 기존 증강 규칙 그대로)
	EconomyManager.v22_mode = bool(d.get("v22_mode", false))
	EconomyManager.v22 = AugmentV22Round.from_dict(d.get("v22", {}))
	EconomyManager.v22_run_from_dict(d.get("v22_run", {}))
	EconomyManager.run_id = int(d.get("run_id", 0))
	DungeonManager.failures.count = int(d["failures"])
	DungeonManager.ext_restore(d.get("ext", {}))
	DungeonManager.flow.dungeon_no = int(d["dungeon_no"])
