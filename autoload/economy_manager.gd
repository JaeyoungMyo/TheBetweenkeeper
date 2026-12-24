# EconomyManager (오토로드). 판 포인트(SP) · 증강 상점 · 판매 가치의 단일 창구 (레벨 · EXP · 골드 없음)
extends Node

var config: Dictionary
var augment_table: Array
## 증강 등급별 추첨 가중치 (data/augments/rarity.json)
var rarity_weights: Dictionary = {}
var augments: Dictionary = {}
## 선반이 최대(6개)인지: storage_room 이 선반을 늘릴 때 갱신한다. 최대면 선반 추가 후보를 뽑지 않는다
var shelves_full := false
## 모든 선반의 칸이 최대(6)인지 (D2): storage_room 이 칸 구성을 바꿀 때 갱신한다. 최대면 칸 증강 후보를 내놓지 않는다
var slots_full := false
## 이번 판에 남은 무료 리롤 (스킬 리롤 무료 레벨만큼 시작한다)
var free_rerolls := 0
## 이번 판에서 얻은 환생 포인트 (증강 등급마다 다르다, economy.json rebirth_by_rarity). 판이 끝나면 영구 환생 포인트로 옮겨진다
var run_rebirth := 0
## 이번 판의 스킬 포인트 (판이 끝나면 MetaService 로 옮겨진다). 증강 구매와 리롤에도 쓴다
var run_sp := 0
## 이번 판의 통계 (엔딩 크레딧에 보여 준다): intake 입고, stored 정리(선반에 넣기), sold 판매, quest_success · quest_failed 긴급 요청
var run_stats: Dictionary = {}
## 멀티 엔딩 1단계: 이번 판의 엔딩 판정용 통계 (판 안에서만 쓴다, EndingStats)
var ending: EndingStats = EndingStats.new()
## 히든 선택 대기 (정산 전). {"ev": 판정 결과, "sel": 확정한 ID 또는 ""}. 비어 있으면 대기 없음
var ending_choice: Dictionary = {}
## 정산이 끝난 뒤 엔딩 진입부에 넘기는 최종 엔딩 ID (T00 등 미구현 엔딩은 임시 처리)
var final_ending := ""
## 진엔딩 진행 단계 (TrueEnding.NONE · INTRO · REQUEST · CONFIRMED). 판 저장 키 true_ending 에 남는다
var true_phase := "NONE"
## 진엔딩 고정 정산 계획 (INTRO 에서 고정, CONFIRMED 에서 지급). 판 저장 키 true_plan. 비어 있으면 없음
var true_plan: Dictionary = {}
## END-QA-07: 런 시작 때 고정한 진엔딩 자격 (저장 키 true_eligible, 없으면 false)
var true_eligible := false
## R3 QA-02: INTRO 저장 실패 · 재시도 동안 일반 정산 잠금 (실행 중에만 유지, 저장하지 않음)
var true_locked := false
## 주문서 정리처럼 자동으로 적재되는 경로가 출처를 덮어쓸 때만 쓴다 ("auto"). 빈 문자열이면 ItemManager.action_source 를 본다
var ending_source_override := ""
## 판 번호 (저장 복사로 같은 판의 포인트를 두 번 받지 않도록 MetaService 가 기억한다). 0 이면 아직 없음
var run_id := 0
## 증강 상점의 현재 후보 3개
var offers: Array = []
## 증강 V2.2 (플레이테스트) 사용 여부. 켜면 42종 · 무료 선택 · 회차 상태를 쓴다. 꺼져 있으면 기존 증강 상점 그대로
var v22_mode := false
var v22: AugmentV22Round = AugmentV22Round.new()
## 새 판에서 V2.2 를 켤지 (기본 꺼짐: 플레이테스트 빌드에서만 켠다)
var rng := RandomNumberGenerator.new()


func _init() -> void:
	config = JSON.parse_string(FileAccess.get_file_as_string("res://data/economy/economy.json"))
	augment_table = JSON.parse_string(FileAccess.get_file_as_string("res://data/augments/augments.json"))
	rarity_weights = JSON.parse_string(FileAccess.get_file_as_string("res://data/augments/rarity.json"))["weights"]
	rng.randomize()


## 새 게임: 증강 · 포인트 · 상점을 처음으로 되돌린다
func reset_run(enable_v22 := false) -> void:
	true_phase = "NONE"
	true_plan = {}
	true_locked = false
	true_eligible = TrueEnding.pin_at_run_start(MetaService.codex_endings, DebugPlay.active)  # END-QA-07: 런 시작 때 자격 고정
	ending_choice = {}
	final_ending = ""
	augments = {}
	shelves_full = false
	slots_full = false
	run_rebirth = 0
	free_rerolls = MetaService.free_rerolls()
	run_sp = 0
	run_stats = {}
	ending = EndingStats.new()
	offers = []
	v22 = AugmentV22Round.new()
	v22_mode = enable_v22
	v22_walk_sec = 0.0
	v22_counts = {"pick": 0, "store": 0}
	v22_timers = {}
	v22_o02_charge = false
	v22_a02_charge = false
	_v22_reset_run_state()
	v22_last_shelf = ""
	v22_streak = 0
	run_id = rng.randi_range(1, 2147483646)


## 판 안에서 스킬 포인트를 얻는다 (skills.json point_rules: 전투 1, 던전 클리어 5). 퀘스트 · 판매 보상도 SP 로 준다
## 판 SP 를 정해진 값으로 맞춘다 (저장 불러오기 · 적립 후 비우기). SP 를 바꾸는 곳은 이 파일뿐이다 (NFR-03)
func set_run_sp(value: int) -> void:
	run_sp = maxi(0, value)


## 판 통계를 한 칸 올린다 (엔딩 크레딧용)
func stat_add(key: String, n: int = 1) -> void:
	run_stats[key] = int(run_stats.get(key, 0)) + n


func stat(key: String) -> int:
	return int(run_stats.get(key, 0))


func add_run_sp(value: int) -> void:
	run_sp += value


## 증강 한 장의 구매 가격: 등급별 고정 가격 (economy.json augment_price_by_rarity: 노말 0, 레어 10, 에픽 20)
func price_of(a: Dictionary) -> int:
	if v22_mode:
		return 0
	var price :=int(config.get("augment_price_by_rarity", {}).get(a.get("rarity", "normal"), 0))
	# 가방 확장: 손에 드는 칸이 늘어날 때마다 가격이 오른다 (기본 2칸 기준, economy.json bag_price_per_slot)
	if str(a.get("id", "")).begins_with("bag_add"):
		price += int(config.get("bag_price_per_slot", 0)) * maxi(0, ItemManager.bag_size - 2)
	return price


func reroll_price() -> int:
	if v22_mode:
		return v22.next_paid_price()
	return int(config["augment_reroll_price"])


## V2.2: 보유 증강 ID 목록 (추첨 제외용)
func held_ids() -> Array:
	return augments.keys()


## V2.2: 걸은 시간 (초). 플레이어가 매 틱 갱신한다 (정지 0.25초 뒤 0). 저장하지 않는다
var v22_walk_sec := 0.0


## V2.2 이동 보너스 (V2.2 꺼져 있으면 0)
func v22_move_bonus() -> float:
	if not v22_mode:
		return 0.0
	return AugmentV22Effects.move_bonus(held_ids(), {
		"carried_count": ItemManager.carried_ids.size(),
		"c02_active": v22_c02_on(),
		"o03_active": v22_timers.has("O03"),
		"d01_active": v22_timers.has("D01"),
		"m02_active": v22_timers.has("M02"),
		"m05_active": v22_timers.has("M05"),
		"d05_active": v22_d05_active(),
		"floor_high": v22_floor_high(),
	})


## C02 만차 출발: 보자기가 가득 찬 동안 (타이머 · 재무장 없음)
func v22_c02_on() -> bool:
	return not ItemManager.has_room()


## R01 판정: 바닥 물건이 한계의 70% 이상
func v22_floor_high() -> bool:
	return DungeonManager.floor_count() * 10 >= DungeonManager.floor_limit() * 7


## V2.2 적재 거리 배율 (V2.2 꺼져 있으면 1)
func v22_store_range_mul() -> float:
	if not v22_mode:
		return 1.0
	return AugmentV22Effects.store_range_mul(held_ids(), {"carried_count": ItemManager.carried_ids.size()})


## V2.2 O02 진열 완료 충전 (이번 판). 보관 (경로 무관) 으로 선반이 가득 차면 켜지고, 다음 직접 줍기 뒤 2개를 더 줍고 꺼진다
var v22_o02_charge := false


## O02 전용: 선반에 보관된 적 있는 물건 (개별 ID, 직접 · 자동 구분 없음). 다른 증강의 직접 보관 집계 (v22_first_store) 와 별개다
var v22_stored_ever := {}


## 보관에 성공할 때마다 부른다. O02: 선반이 가득 차지 않은 상태에서 가득 찬 상태가 됐다. 보관된 적 있는 물건으로는 다시 충전하지 않는다
func v22_on_shelf_filled(item_id: int, was_full: bool, state: FacilityState) -> void:
	var again := v22_stored_ever.has(item_id) or v22_first_store.has(item_id)
	v22_stored_ever[item_id] = true
	if not again and not was_full and state.total_items() >= state.max_items():
		v22_on_shelves_full()


func v22_on_shelves_full() -> void:
	if v22_mode and augments.has("O02"):
		v22_o02_charge = true


## 다음 직접 줍기 뒤 더 주울 개수 (충전이 없으면 0)
func v22_o02_pending() -> int:
	return AugmentV22Effects.O02_EXTRA if v22_o02_charge else 0


func v22_o02_done() -> void:
	v22_o02_charge = false


## V2.2 A02: 수동 액티브 사용 시 충전 (보유 중일 때만)
func v22_a02_arm() -> void:
	if v22_mode and augments.has("A02"):
		v22_a02_charge = true


func v22_a02_pending() -> int:
	return AugmentV22Effects.A02_EXTRA if v22_a02_charge else 0


func v22_a02_done() -> void:
	v22_a02_charge = false


## V2.2 직접 행동 집계 (이번 판). 자동 줍기 · 자동 정리는 들어오지 않는다
var v22_counts := {"pick": 0, "store": 0}
## 남은 시간(초)이 있는 효과 (예: A03 콤보, R05 입고 정지). 판 저장에는 v22_run_to_dict 에 적은 것만 남는다
var v22_timers: Dictionary = {}
var v22_a02_charge := false
var v22_clock := 0.0
var v22_path: Array = []  # [시각, 위치] (3초 경로, 저장하지 않는다)
var v22_first_pick := {}
var v22_first_store := {}
var v22_new_store := false
## A05 마법진 각인: 신규 직접 적재 8개마다 발동 (보관한 물건이 없으면 횟수를 쓰지 않는다, DEC-16). fire 는 방금 한 직접 적재가 8번째였는지 (바로 쓰고 이월 · 저장하지 않는다)
var v22_a05_progress := 0
var v22_a05_fire := false
## A06 마법 도서관: 신규 직접 적재 10개마다 원격 줍기 시작. 남은 시간은 v22_timers["A06"] (활성 중에는 세지 않는다)
const A06_SECONDS := 5.0
var v22_a06_progress := 0
var v22_a06_hold := false  # 선반창을 연 채 발동하면 그 창을 닫을 때까지 시간을 줄이지 않는다 (저장하지 않는다)
var v22_a04_last := ""
## D03 업무 복귀: 배달 성공으로 준비되고, 다음 직접 줍기에서 1개 이상 더 주우면 소모한다 (누적 없음)
var v22_d03_ready := false
## D07 단골 용사: 연속 배달 성공 횟수 (실패하면 0)
var v22_d07_streak := 0
## A07 아공간 공명: 성공한 마법 사용 횟수 (대시 제외, 5회마다 발동. 보관한 물건이 없으면 횟수를 쓰지 않는다, DEC-16)
var v22_a07_casts := 0
var v22_m07_shelf := ""
## M07 공간 도약: 원격 창이 열려 있는지 (저장하지 않는다)
var v22_m07_remote := false
var v22_r06_used := false
var v22_r06_active := false
var v22_r06_left := 0.0
const R06_SECONDS := 15.0
## R05 비상 정리반: 바닥이 한계의 80% 에 닿으면 10초간 신규 입고 정지. v22_timers["R05"] = 남은 정지 시간, ["R05_CD"] = 재사용 대기 (발동부터 60초)
const R05_SECONDS := 10.0
const R05_COOLDOWN := 60.0
## R07 재난 복구 매뉴얼: 쓰러짐을 막은 때부터 60초 대기. 선반 전체가 v22_timers["R07_CD"] 하나를 같이 쓴다
const R07_COOLDOWN := 60.0
## A01 마력 회수: 신규 적재 5개마다 보너스 1 (대상 스킬이 없으면 버린다)
var v22_a01_progress := 0
var v22_a01_bonus := 0
## A03 마법 자석: 신규 직접 수거 6개마다 콤보 시작. 콤보 남은 시간은 v22_timers["A03"] (신규 직접 수거마다 다시 채움)
const A03_SECONDS := 3.0
var v22_a03_progress := 0


## 직접 줍기 1회. full_now: 줍고 나서 가방이 찼는지
func v22_on_direct_pick(item_id: int, full_now: bool) -> void:
	v22_counts["pick"] += 1
	var first := not v22_first_pick.has(item_id)
	if first:
		v22_first_pick[item_id] = true  # 아이템별 첫 직접 수거만 '신규'
	if first and v22_mode and augments.has("A03"):  # 내려놓았다 다시 주운 물건은 발동에도 갱신에도 세지 않는다
		if v22_timers.has("A03"):
			v22_timers["A03"] = A03_SECONDS  # 콤보 중에는 갱신만 하고 다음 발동 횟수로 세지 않는다
		else:
			v22_a03_progress += 1
			if v22_a03_progress >= 6:
				v22_a03_progress = 0
				v22_timers["A03"] = A03_SECONDS
	if full_now:
		v22_on_bag_full()


## M07 공간 도약: 보자기가 가득 차는 순간 (획득 경로 무관) 마지막 직접 적재 선반을 대상으로 잡는다. 원격 창 사용 중에는 바꾸지 않는다
func v22_on_bag_full() -> void:
	if v22_mode and augments.has("M07") and not v22_m07_remote:
		v22_m07_shelf = v22_last_direct_shelf


## 직접 적재 1회. sid: 적재한 선반 ID (같은 선반 연속 적재 판정에 쓴다)
var v22_last_direct_shelf := ""  # M07: 마지막 직접 적재 선반 (신규 여부와 무관)
var v22_last_shelf := ""
var v22_streak := 0


func v22_on_direct_store(item_id: int, sid: String = "") -> void:
	v22_counts["store"] += 1
	v22_last_direct_shelf = sid
	v22_a05_fire = false
	var first := not v22_first_store.has(item_id)
	v22_new_store = first
	if first:
		v22_first_store[item_id] = true  # 아이템별 첫 직접 적재만 '신규'
		if v22_mode:
			_v22_store_new(sid)


## 신규 직접 적재 1회 (UNIQUE 는 호출 전에 걸러진다)
func _v22_store_new(sid: String) -> void:
	if augments.has("A01"):
		v22_a01_progress += 1
		if v22_a01_progress >= 5:
			v22_a01_progress = 0
			v22_a01_bonus += 1
	if augments.has("A05"):
		v22_a05_progress += 1
		if v22_a05_progress >= 8:
			v22_a05_progress = 0
			v22_a05_fire = true
	if augments.has("A06") and not v22_timers.has("A06"):
		v22_a06_progress += 1
		if v22_a06_progress >= 10:
			v22_a06_progress = 0
			v22_timers["A06"] = A06_SECONDS
			v22_a06_hold = false
			v22_a06_check_full()
	# M02 가벼운 발걸음: 새 물건을 적재하면 2초간 +20%
	if augments.has("M02"):
		v22_timers["M02"] = 2.0
	# M05 황금 동선: 직전과 다른 선반에 적재하면 4초간 +40% (첫 선반은 기록만)
	if augments.has("M05") and v22_last_shelf != "" and sid != v22_last_shelf:
		v22_timers["M05"] = 4.0
	if sid != "" and sid == v22_last_shelf:
		v22_streak += 1
	else:
		v22_streak = 1
		v22_last_shelf = sid
	# O03 정리의 리듬: 같은 선반에 연이어 적재한 2번째부터 3초간 +25%
	if augments.has("O03") and v22_streak >= 2:
		v22_timers["O03"] = 3.0


## V2.2: 배달 성공 시 1회 (D03 준비, D07 연속 성공). D04 는 완료 직후 DungeonUi 가 처리한다
func v22_on_delivery_success() -> void:
	if not v22_mode:
		return
	if augments.has("D03"):
		v22_d03_ready = true  # D03 업무 복귀: 다음 직접 줍기 때 보자기를 채운다
	if augments.has("D07"):
		v22_d07_streak += 1


## 요청이 올 때 1회 (D01 긴급 출동: 4초간 +35%). D02 자동 전달은 DungeonUi 가 quest_opened 에서 처리한다
func v22_on_quest_started() -> void:
	if v22_mode and augments.has("D01"):
		v22_timers["D01"] = 4.0


## D07: 지금 시작하는 요청에 선반에서 자동 전달할 수 있는 개수 (연속 성공 - 1, 상한 없음)
func v22_d07_allowance() -> int:
	return maxi(v22_d07_streak - 1, 0) if v22_mode and augments.has("D07") else 0


## V2.2 요청 실패: 연속 배달 기록을 끊는다
func v22_on_quest_failed() -> void:
	v22_d07_streak = 0


## 매 틱: 남은 시간을 줄인다 (선택 · 메뉴 정지는 플레이어 틱이 멈출 때 같이 멈춘다)
func v22_tick(delta: float) -> void:
	for k in v22_timers.keys():
		if k == "A06" and v22_a06_hold:
			continue
		v22_timers[k] = float(v22_timers[k]) - delta
		if float(v22_timers[k]) <= 0.0:
			v22_timers.erase(k)
	v22_a06_check_full()


## A06 원격 줍기 남은 비율 (0 이면 꺼짐)
func v22_a06_frac() -> float:
	return clampf(float(v22_timers.get("A06", 0.0)) / A06_SECONDS, 0.0, 1.0) if v22_mode and augments.has("A06") else 0.0


## A06: 보자기가 가득 차면 바로 끝난다 (다시 비워도 돌아오지 않는다)
func v22_a06_check_full() -> void:
	if v22_timers.has("A06") and not ItemManager.has_room():
		v22_timers.erase("A06")


## A07: 마법 (대시 제외) 을 성공적으로 쓸 때마다 1회. 5회째면 true (횟수는 0 으로)
func v22_a07_on_cast() -> bool:
	if not (v22_mode and augments.has("A07")):
		return false
	v22_a07_casts += 1
	if v22_a07_casts < 5:
		return false
	v22_a07_casts = 0
	return true


## DEC-16: 발동했지만 실제로 보관한 물건이 없으면 쓴 횟수를 돌려놓는다. 다음 신규 직접 보관 (A05) · 마법 (A07) 에서 다시 발동한다.
## 못 쓴 발동은 한 번분까지만 남는다
func v22_a05_refund() -> void:
	v22_a05_progress = mini(v22_a05_progress + 8, 8)


func v22_a07_refund() -> void:
	v22_a07_casts = mini(v22_a07_casts + 5, 5)


## A03 콤보 남은 비율 (0 이면 꺼짐, 1 이면 막 시작했거나 갱신됨)
func v22_a03_frac() -> float:
	return clampf(float(v22_timers.get("A03", 0.0)) / A03_SECONDS, 0.0, 1.0) if v22_mode and augments.has("A03") else 0.0


## V2.2 A03: 줍기 범위 배율 (콤보 중이면 3배, 아니면 1)
func v22_pickup_mul() -> float:
	return 3.0 if v22_a03_frac() > 0.0 and ItemManager.action_source == "direct" else 1.0


## V2.2 줍기 보너스 (V2.2 꺼져 있으면 0)
func v22_pickup_bonus() -> float:
	if not v22_mode:
		return 0.0
	return AugmentV22Effects.pickup_bonus(held_ids(), {"walk_sec": v22_walk_sec})


## V2.2: 클리어 확정 (수면 전 저장 직전에 부른다). 후보는 아직 뽑지 않는다
func v22_mark_pending(dungeon_no: int) -> void:
	if v22_mode:
		v22.mark_pending(dungeon_no)


## V2.2: 선택 화면을 끝낸다 (고르거나 넘김). 제시 중이던 회차는 완료로 바꾼다
func v22_close() -> void:
	if v22_mode and v22.is_active():
		v22.skip_done()


## V2.2 리롤: 무료 먼저 (런 잔여 무료 소진), 그다음 유료 (회차 안에서 3 → 6). 새 집합이 없으면 아무것도 차감하지 않는다
var v22_reroll_error := ""


func _reroll_v22() -> bool:
	v22_reroll_error = ""
	if v22.rerolls_used >= AugmentV22Round.MAX_REROLLS_PER_ROUND:
		v22_reroll_error = "round_limit"
		return false
	var free := free_rerolls > 0
	var cost := 0 if free else v22.next_paid_price()
	if not free and run_sp < cost:
		v22_reroll_error = "insufficient_sp"
		return false
	var r := v22.reroll(run_id, held_ids(), v22_blocked())
	if not bool(r["ok"]):
		v22_reroll_error = str(r["reason"])
		return false
	if free:
		free_rerolls -= 1
	else:
		run_sp -= cost
	v22.commit_reroll(int(r["next_index"]), r["new_ids"], not free)
	offers = r["offers"]
	return true


## 이번 판에 산 증강 수 (증강 값의 합이 아니라 고른 횟수)
func bought_count() -> int:
	var n := 0
	for id in augments:
		n += int(augments[id])
	return n


## 증강을 고른 횟수
func aug_count(id: String) -> int:
	return int(augments.get(id, 0))


## 증강 공통 검사 (제안 · 리롤 · 구매 직전이 같이 쓴다). 적용하면 효과가 생기는지 본다.
## 무효면 구매가 막히고 SP · 횟수 · 환생 보상이 바뀌지 않는다 (명세 3)
func augment_valid(id: String) -> bool:
	match id:
		"bag_add", "bag_add_rare", "bag_add_epic":
			return ItemManager.bag_size < CarryRules.MAX_BAG
		"collapse_add":
			return MetaService.collapse_drop_ratio() > MetaService.COLLAPSE_DROP_MIN  # 최소 낙하율에 닿으면 더 줄일 수 없다
		"pickup_range", "pickup_range_rare":
			return StorageService.pickup_multiplier() < StorageService.PICKUP_MAX_MUL
		"quest_time_add", "boss_time_add":
			# 일반 요청은 상한이 없고, 보스 요청만 dungeon_flow 에서 35초로 자른다
			return true
		"slot_add":
			# D2: 모든 선반이 6칸이면 칸 증강은 더 줄 곳이 없어 후보로 내놓지 않는다 (옛 저장 포함)
			return not slots_full
	return true


func augment_bonus(id: String) -> float:
	for a: Dictionary in augment_table:
		if a["id"] == id:
			return float(a["value"]) * augments.get(id, 0)
	return 0.0


## 상점 후보를 새로 뽑는다. must 에 든 증강은 가능하면 먼저 넣는다 (튜토리얼 안내용)
## 가방이 최대 (CarryRules.MAX_BAG, 15) 면 가방 확장 후보는 뽑지 않는다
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
	if v22_mode:
		# V2.2: 회차 후보는 한 번만 뽑고 저장된 ID 로 복원한다 (다시 뽑지 않음)
		offers = v22.open(DungeonManager.flow.dungeon_no, run_id, held_ids(), v22_blocked())
		return
	offers = []
	for id in must:
		var a := _find(id)
		if not a.is_empty() and augments.get(id, 0) < int(a["max"]) and augment_valid(id):
			offers.append(a)
	var rest := AugmentPool.draw(augment_table, _draw_taken(), 3, rng, rarity_weights)
	for a: Dictionary in rest:
		if offers.size() >= 3:
			break
		# 무효 후보는 내놓지 않는다 (유효한 대체가 없으면 있는 만큼만 보인다)
		if not _has_offer(a["id"]) and augment_valid(a["id"]):
			offers.append(a)


## 후보 한 개를 산다. SP 가 모자라면 아무 일도 없다. 산 뒤에는 후보를 새로 뽑는다
func buy_offer(index: int, items: Node, room: Node = null) -> bool:
	if index < 0 or index >= offers.size():
		return false
	var a: Dictionary = offers[index]
	if v22_mode:
		# V2.2: 무료 선택 1장. 환생 포인트 보상 없음
		if not choose_augment(a["id"], items, room):
			return false
		v22.pick_done()
		offers = []
		return true
	var price := price_of(a)
	if run_sp < price or not choose_augment(a["id"], items, room):
		return false
	run_sp -= price
	# 증강 등급만큼 환생 포인트를 얻는다
	run_rebirth += int(config.get("rebirth_by_rarity", {}).get(a.get("rarity", "normal"), 1))
	refresh_offers()
	return true


## 리롤: SP 를 내고 후보를 다시 뽑는다
func reroll(items: Node = null, room: Node = null) -> bool:
	if v22_mode:
		return _reroll_v22()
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
## 멀티 엔딩 1단계: 아이템 최초 적재 출처를 판 통계에 남긴다 (auto · augment = 자동, direct = 직접)
func ending_on_store(instance_id: int) -> void:
	var src := ending_source_override if ending_source_override != "" else ItemManager.action_source
	ending.record_store(instance_id, "auto" if src in ["auto", "augment"] else "manual")


func choose_augment(id: String, items: Node, room: Node = null, record := true) -> bool:
	if v22_mode:
		# V2.2 카드: 한 판에 한 번만. 효과 처리기는 계열별로 붙인다 (아직 없는 카드는 보유 기록만)
		if AugmentV22Round.card_by_id(id).is_empty() or augments.get(id, 0) >= 1:
			return false
		augments[id] = 1
		ending.record_family(String(AugmentV22Round.card_by_id(id).get("family", "")))
		if record:
			MetaService.record_augment(id)
		return true
	for a: Dictionary in augment_table:
		if a["id"] == id and augments.get(id, 0) < int(a["max"]) and augment_valid(id):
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
			ending.record_family(String(a.get("family", "")))
			if record:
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


## 이번 판 상태 (저장 · 복원). 중복 방지 기록과 충전을 잇는다. 경로(M06)는 저장하지 않는다
func _v22_reset_run_state() -> void:
	v22_a01_progress = 0
	v22_a01_bonus = 0
	v22_a03_progress = 0
	v22_timers.erase("A03")
	v22_first_pick = {}
	v22_first_store = {}
	v22_stored_ever = {}
	v22_new_store = false
	v22_a05_progress = 0
	v22_a05_fire = false
	v22_a06_progress = 0
	v22_a06_hold = false
	v22_timers.erase("A06")
	v22_a04_last = ""
	v22_d03_ready = false
	v22_d07_streak = 0
	v22_a07_casts = 0
	v22_m07_shelf = ""
	v22_m07_remote = false
	v22_r06_used = false
	v22_r06_active = false
	v22_r06_left = 0.0
	v22_timers.erase("R05")
	v22_timers.erase("R05_CD")
	v22_timers.erase("R07_CD")
	v22_last_direct_shelf = ""
	v22_clock = 0.0
	v22_path = []


func v22_run_to_dict() -> Dictionary:
	return {
		"first_pick": v22_first_pick.keys(), "first_store": v22_first_store.keys(), "stored_ever": v22_stored_ever.keys(),
		"a01_progress": v22_a01_progress, "a01_bonus": v22_a01_bonus,
		"a03_progress": v22_a03_progress, "a03_left": v22_timers.get("A03", 0.0),
		"a05_progress": v22_a05_progress,
		"a06_progress": v22_a06_progress, "a06_left": v22_timers.get("A06", 0.0),
		"a04_last": v22_a04_last,
		"d03_ready": v22_d03_ready, "d07_streak": v22_d07_streak,
		"a07_casts": v22_a07_casts, "m07_shelf": v22_m07_shelf, "r06_used": v22_r06_used,
		"r06_active": v22_r06_active, "r06_left": v22_r06_left,
		"r05_left": v22_timers.get("R05", 0.0), "r05_cd": v22_timers.get("R05_CD", 0.0), "r07_cd": v22_timers.get("R07_CD", 0.0),
		"d01_left": v22_timers.get("D01", 0.0),
		"o02_charge": v22_o02_charge, "a02_charge": v22_a02_charge,
		"streak": v22_streak, "last_shelf": v22_last_shelf, "last_direct_shelf": v22_last_direct_shelf,
	}


func v22_run_from_dict(d: Dictionary) -> void:
	_v22_reset_run_state()
	v22_first_pick = {}
	for id in d.get("first_pick", []):
		v22_first_pick[int(id)] = true
	v22_first_store = {}
	for id in d.get("first_store", []):
		v22_first_store[int(id)] = true
	v22_stored_ever = {}
	for id in d.get("stored_ever", []):
		v22_stored_ever[int(id)] = true
	for it: ItemInstance in ItemManager.items.values():
		if it.state == ItemInstance.State.STORED:
			v22_stored_ever[it.instance_id] = true  # 이력이 없는 옛 저장: 선반에 있는 물건은 보관된 적이 있다
	v22_a01_progress = int(d.get("a01_progress", 0))
	v22_a01_bonus = int(d.get("a01_bonus", 0))
	v22_a03_progress = int(d.get("a03_progress", 0))
	var a03_left := float(d.get("a03_left", 0.0))  # 옛 저장의 a03_armed 는 읽지 않는다
	if a03_left > 0.0 and augments.has("A03"):
		v22_timers["A03"] = minf(a03_left, A03_SECONDS)
	v22_a05_progress = int(d.get("a05_progress", 0))
	v22_a06_progress = int(d.get("a06_progress", 0))
	var a06_left := float(d.get("a06_left", 0.0))  # 옛 저장의 a05_armed · a06_armed · a07_charge 는 읽지 않는다
	if a06_left > 0.0 and augments.has("A06"):
		v22_timers["A06"] = minf(a06_left, A06_SECONDS)
	v22_a04_last = str(d.get("a04_last", ""))
	v22_d03_ready = bool(d.get("d03_ready", false))  # 옛 저장의 d02_charge · d02_pending · d03_left 는 읽지 않는다
	v22_d07_streak = int(d.get("d07_streak", 0))  # 옛 저장의 d04_charge · d07_pick · d07_store 는 읽지 않는다
	v22_a07_casts = int(d.get("a07_casts", 0))
	v22_m07_shelf = str(d.get("m07_shelf", ""))
	v22_r06_used = bool(d.get("r06_used", false))
	v22_r06_active = bool(d.get("r06_active", false))
	v22_r06_left = minf(float(d.get("r06_left", 0.0)), R06_SECONDS)  # 옛 저장의 r06_stored · r07_count 는 읽지 않는다
	for e in [["R05", "R05", "r05_left", R05_SECONDS], ["R05", "R05_CD", "r05_cd", R05_COOLDOWN], ["R07", "R07_CD", "r07_cd", R07_COOLDOWN]]:
		var left := float(d.get(e[2], 0.0))
		if left > 0.0 and augments.has(e[0]):
			v22_timers[e[1]] = minf(left, e[3])
	var d01_left := float(d.get("d01_left", 0.0))
	if d01_left > 0.0 and augments.has("D01"):
		v22_timers["D01"] = d01_left
	v22_o02_charge = bool(d.get("o02_charge", false))
	v22_a02_charge = bool(d.get("a02_charge", false))
	v22_streak = int(d.get("streak", 0))
	v22_last_shelf = str(d.get("last_shelf", ""))
	v22_last_direct_shelf = str(d.get("last_direct_shelf", ""))


## V2.2 바닥 · 가방 상태로 막는 증강 (A01: 쿨타임 스킬 없음 (대시 제외), A04: 수동 스킬 2종 미만, A07: 마법 없음 (대시 제외))
func v22_blocked() -> Array:
	var skills := 0
	if MetaService.has_find_same():
		skills += 1
	if MetaService.has_auto_pick():
		skills += 1
	if MetaService.has_auto_sort():
		skills += 1
	if MetaService.has_time_stop():
		skills += 1
	var out: Array = []
	if skills < 1:
		out.append("A01")
		out.append("A07")
	if skills < 2:
		out.append("A04")
	return out


## ---- V2.2 후속 카드 상태 판정 ----

func v22_quest():
	return DungeonManager.quests.quest if DungeonManager.quests.is_active() else null


func _v22_line_kinds(q) -> Dictionary:
	var out := {}
	for l in q.lines:
		out[str(l["item_kind"])] = true
	return out


## D05: 진행 중 요청 물건을 들고 있는 동안
func v22_d05_active() -> bool:
	if not (v22_mode and augments.has("D05")):
		return false
	var q = v22_quest()
	if q == null:
		return false
	var kinds := _v22_line_kinds(q)
	for id in ItemManager.carried_ids:
		if kinds.has(QuestRules.line_kind(ItemManager.items[id].data)):
			return true
	return false


## R03 구조 신호: 요청 남은 시간 25% 이하, 해당 품목은 두 배 거리에서 꺼낸다
func v22_r03_mul(item: ItemInstance) -> float:
	if not (v22_mode and augments.has("R03")):
		return 1.0
	var q = v22_quest()
	if q == null or q.remaining > q.time_limit * 0.25:
		return 1.0
	for line in q.lines:
		if QuestRules.line_matches(str(line["item_kind"]), item.data):
			return 2.0
	return 1.0


## C04 묶음 배송: 가방에 이미 든 품목은 두 배 거리
func v22_item_pick_mul(item: ItemInstance) -> float:
	if not (v22_mode and augments.has("C04")) or ItemManager.bag_size < 2:
		return 1.0
	var kind := str(item.data.item_id)
	for id in ItemManager.carried_ids:
		if str(ItemManager.items[id].data.item_id) == kind:
			return 2.0
	return 1.0


## O06 완벽한 진열: 선반 전체에 한 품목만 4개 이상이면 어디서든 같은 품목을 넣는다 (칸 용량 무관)
func v22_o06_ok(state: FacilityState, kind: String) -> bool:
	if not (v22_mode and augments.has("O06")):
		return false
	var kinds := {}
	var count := 0
	for slot in state.slot_items:
		for id in slot:
			kinds[str(ItemManager.items[id].data.item_id)] = true
			count += 1
	return kinds.size() == 1 and kinds.has(kind) and count >= 4


## M07 공간 도약: 표시 조건 (만차 또는 원격 창 사용 중)
func v22_m07_ready(facility_id: String) -> bool:
	return v22_mode and v22_m07_shelf != "" and facility_id == v22_m07_shelf and (v22_m07_remote or not ItemManager.has_room())


## M07: 원격 창을 연 동안 그 선반 (거리 무시, 꺼내기 가능)
func v22_m07_session(facility_id: String) -> bool:
	return v22_mode and v22_m07_remote and facility_id == v22_m07_shelf


## M07: 원격 창을 닫을 때 한 번 소모한다. 다시 가득 차면 재발동
func v22_m07_done() -> void:
	v22_m07_remote = false
	v22_m07_shelf = ""


## M04 / M06: 걸음 확인 (입력 직전 0.3초 이상 이동)
func v22_walking() -> bool:
	return v22_walk_sec >= 0.3


## M06: 최근 3초 경로 (최근 위치가 앞). 매 물리 틱에 기록한다
func v22_record_path(pos: Vector2, delta: float) -> void:
	if not v22_mode:
		return
	v22_clock += delta
	if v22_path.is_empty() or v22_clock - float(v22_path[-1][0]) >= 0.1:
		v22_path.append([v22_clock, pos])
	while not v22_path.is_empty() and v22_clock - float(v22_path[0][0]) > 3.0:
		v22_path.pop_front()


func v22_path_points() -> Array:
	var out: Array = []
	for i in range(v22_path.size() - 1, -1, -1):
		out.append(v22_path[i][1])
	return out


## R05 비상 정리반: 바닥 수가 한계의 80% 이상이고 대기가 끝났으면 바로 발동한다 (활성 중 · 대기 중에는 아무 일도 없다)
func v22_r05_check(floor_n: int, limit: int) -> bool:
	if not (v22_mode and augments.has("R05")) or v22_timers.has("R05") or v22_timers.has("R05_CD") or floor_n * 10 < limit * 8:
		return false
	v22_timers["R05"] = R05_SECONDS
	v22_timers["R05_CD"] = R05_COOLDOWN
	return true


## R05 로 신규 입고가 멈춘 남은 시간 (0 이면 정지 아님)
func v22_r05_left() -> float:
	return float(v22_timers.get("R05", 0.0)) if v22_mode and augments.has("R05") else 0.0


## R07 재난 복구 매뉴얼: 지금 쓰러짐을 막을 수 있으면 대기를 시작하고 true
func v22_r07_try() -> bool:
	if not (v22_mode and augments.has("R07")) or v22_timers.has("R07_CD"):
		return false
	v22_timers["R07_CD"] = R07_COOLDOWN
	return true


## V2.2 R06 최후의 야근: 판당 1회. 시작하면 true (패배 대신 15초)
func v22_r06_start() -> bool:
	if not (v22_mode and augments.has("R06")) or v22_r06_used:
		return false
	v22_r06_used = true
	v22_r06_active = true
	v22_r06_left = R06_SECONDS
	return true


## ---- V2.2 개발자 테스트 (디버그 빌드 전용) ----
## 디버그 빌드에서만 켜진다. 세이브 쓰기 · 영구 도감 기록을 건너뛰어 일반 세이브와 영구 데이터를 건드리지 않는다


## 증강 즉시 획득 (기존 choose_augment 의 V2.2 경로 재사용). {"ok": bool, "reason": String}
func debug_v22_grant(id: String) -> Dictionary:
	if not OS.is_debug_build():
		return {"ok": false, "reason": "디버그 빌드에서만 쓸 수 있습니다"}
	if AugmentV22Round.card_by_id(id).is_empty():
		return {"ok": false, "reason": "없는 증강: %s" % id}
	if augments.has(id):
		return {"ok": false, "reason": "이미 보유 중"}
	if v22_blocked().has(id):
		return {"ok": false, "reason": "필요 조건 미충족"}
	DebugPlay.enter()
	v22_mode = true
	var ok := choose_augment(id, ItemManager, null, false)
	return {"ok": ok, "reason": "" if ok else "획득 실패"}


## 테스트 증강 전부 해제 (이번 판 V2.2 상태 초기화). 영구 데이터는 건드리지 않는다
func debug_v22_clear() -> void:
	DebugPlay.enter()
	augments.clear()
	v22_timers = {}
	v22_o02_charge = false  # 지운 O02 · A02 의 추가 줍기 준비가 남아 다시 얻었을 때 발동하지 않게 한다
	v22_a02_charge = false
	_v22_reset_run_state()
