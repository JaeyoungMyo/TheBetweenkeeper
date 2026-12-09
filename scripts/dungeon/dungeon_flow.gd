# 던전 상태 머신 (U3 DungeonFlow). READY → IN_BATTLE ↔ READY → DUNGEON_COMPLETE → SLEEP → VILLAGE_HANDOFF (BR-U3-01, 02, 20, 22)
class_name DungeonFlow
extends RefCounted

enum State { READY, IN_BATTLE, DUNGEON_COMPLETE, SLEEP, VILLAGE_HANDOFF, GAME_OVER }

var state: State = State.READY
var dungeon_no := 0
var config: Dictionary = {}
var battle_total := 0
var battle_index := 0
var rng: RandomNumberGenerator
var quest_battles: Array[int] = []
var sleep_left := 0.0
var village_handoffs := 0
## 긴급 요청이 나올 수 있는 첫 전투 (0.7.4: 1번째 전투부터. 던전 1 은 fixed_quest_battle 1 로 고정)
const QUEST_FIRST_BATTLE := 1


func start(no: int, rng: RandomNumberGenerator) -> void:
	dungeon_no = no
	config = DungeonTable.get_config(no)
	battle_total = DungeonRules.roll_battle_count(rng, int(config["battle_min"]), int(config["battle_max"]))
	self.rng = rng
	# 요청은 1번째 전투부터, 던전이 끝나기 전에 끝날 수 있는 전투까지만 고른다 (BR-R03)
	# 제한 시간이 전투 + 쉬는 시간 (20초) 보다 길면 (스킬 · 증강) 요청 사이를 그만큼 띄운다 (앞 요청과 겹쳐 대기열에서 버려지지 않게)
	var spacing := ceili(float(quest_spec()["time_limit"]) / (BATTLE_SECONDS + BATTLE_GAP_SECONDS))
	quest_battles = DungeonRules.spawn_battles_spaced(quest_last_battle(), int(config["quest_count"]), rng, QUEST_FIRST_BATTLE, spacing)
	if config.has("fixed_quest_battle"):
		quest_battles = [int(config["fixed_quest_battle"])]  # 고정 퀘스트 (던전 1)
	battle_index = 0
	village_handoffs = 0
	state = State.READY


## 전투 길이 (초). 화면의 전투 시간과 같다 (FD3-Q2 A)
const BATTLE_SECONDS := 16.0
## 전투 사이 쉬는 시간 (초). 요청 시간은 이때도 흐른다
const BATTLE_GAP_SECONDS := 4.0
## 보스 요청 사이 최소 쉬는 틈 (초)
const BOSS_QUEST_GAP := 4.0


## 요청이 던전 끝나기 전에 끝날 수 있는지 (BR-R03, FD3-Q1 A).
## 현재 전투의 남은 시간 + 남은 전투 수 × (쉬는 시간 + 전투 길이) ≥ 제한 시간 이면 true (같을 때도 true)
func quest_fits(current_battle_remaining: float, time_limit: float) -> bool:
	return _fits_at(battle_index, current_battle_remaining, time_limit)


## 일반 요청은 보스전 (마지막 전투) 이 시작되기 전에 끝나야 한다 (0.8.0): 남은 일반 전투 + 쉬는 시간 + 보스전 앞 쉬는 시간
func _fits_at(index: int, current_battle_remaining: float, time_limit: float) -> bool:
	if index >= battle_total:
		return false  # 보스전에서는 일반 요청을 내지 않는다
	var later := battle_total - 1 - index
	return current_battle_remaining + float(later) * (BATTLE_GAP_SECONDS + BATTLE_SECONDS) + BATTLE_GAP_SECONDS >= time_limit


## 일반 요청을 낼 수 있는 마지막 전투 (전투가 시작될 때 낸 요청이 보스전 전에 끝나는 마지막 전투)
func quest_last_battle() -> int:
	var limit := float(quest_spec()["time_limit"])
	var last := battle_total - 1
	while last > 0 and not _fits_at(last, BATTLE_SECONDS, limit):
		last -= 1
	return last


## 보스전: 던전의 마지막 전투 (0.8.0)
func is_boss_battle() -> bool:
	return battle_total > 0 and battle_index == battle_total


## 이번 전투 길이 (초): 보스전은 boss_seconds, 아니면 16초
func battle_seconds() -> float:
	return float(config.get("boss_seconds", BATTLE_SECONDS)) if is_boss_battle() else BATTLE_SECONDS


## 보스전 요청이 나올 시각 (보스전 시작부터 초). 2 ~ 3번을 (보스전 - 2초) 에 고르게 나눈다.
## 앞 요청이 끝나고 다음 요청까지 쉬는 틈 (BOSS_QUEST_GAP 이상) 을 두어, 쓰러져도 정리할 시간이 있다 (0.8.1)
func boss_quest_times() -> Array:
	var span: Array = config.get("boss_quest_count", [2, 3])
	var n := rng.randi_range(int(span[0]), int(span[1]))
	var limit := boss_quest_time_limit()
	var usable := battle_seconds() - 2.0
	var seg := usable / float(maxi(1, n))
	while n > 1 and seg < limit + BOSS_QUEST_GAP:
		n -= 1
		seg = usable / float(n)
	var out: Array = []
	for i in n:
		out.append(i * seg + 2.0)
	return out


## 보스전 요청 제한 시간 = 던전 기본 (10초) + 스킬 "보스 요청 시간 +" (레벨당 1초). 보통 요청 시간 스킬 · 증강은 붙지 않는다
func boss_quest_time_limit() -> float:
	return float(config.get("boss_quest_time_limit_sec", 10)) + MetaService.boss_time_bonus()


## 보스전 요청: 아이템 1 ~ 2개, 짧은 제한 시간
func boss_quest_spec() -> Dictionary:
	var span: Array = config.get("boss_quest_quantity", [1, 2])
	return {
		"quantity": rng.randi_range(int(span[0]), int(span[1])),
		"line_max": 2,
		"time_limit": boss_quest_time_limit(),
		"sp": int(config["quest_reward_sp"]),
		"potion": DungeonRules.potion_for(dungeon_no),
		"boss": true,
	}


## 전투 시작. 이번 전투에서 발생할 퀘스트 수를 돌려준다
func begin_battle() -> int:
	if state != State.READY:
		return 0
	battle_index += 1
	state = State.IN_BATTLE
	return quest_battles.count(battle_index)


func finish_battle() -> Dictionary:
	if state != State.IN_BATTLE:
		return {"intake": 0, "completed": false, "fixed_kinds": []}  # 전투 중이 아니면 아무 일도 없다
	EconomyManager.stat_add("battles")
	var intake := DungeonRules.roll_intake(rng, int(config["intake_min"]), int(config["intake_max"]))
	if battle_index == 1 and config.has("fixed_intake_battle1"):
		intake = (config["fixed_intake_battle1"] as Array).size()  # 고정 입고 (던전 1, 첫 전투)
	elif is_boss_battle():
		intake = int(round(intake * float(config.get("boss_intake_mul", 1.0))))  # 보스전이 끝나면 평소보다 많이 들어온다
	var fixed := fixed_intake_kinds()
	if DungeonRules.is_complete(battle_total - battle_index):
		state = State.DUNGEON_COMPLETE
		return {"intake": intake, "completed": true, "fixed_kinds": fixed}
	state = State.READY
	return {"intake": intake, "completed": false, "fixed_kinds": fixed}


func begin_sleep() -> void:
	state = State.SLEEP
	sleep_left = float(config.get("sleep_sec", 60)) + 10.0 * MetaService.level("sleep_time")  # 설정 없이 부르는 경우 (테스트)는 기본 60초, 수면 시간 스킬 레벨마다 +10초


## 수면 건너뛰기: 다음 tick_sleep 에서 바로 마을 방문으로 넘어간다
func wake_up() -> void:
	if state == State.SLEEP:
		sleep_left = 0.0


## 수면이 끝나면 true. 상점 호출은 던전마다 정확히 한 번 (BR-U3-22)
func tick_sleep(delta: float) -> bool:
	if state != State.SLEEP:
		return false
	sleep_left = maxf(0.0, sleep_left - delta)
	if sleep_left > 0.0:
		return false
	state = State.VILLAGE_HANDOFF
	village_handoffs += 1
	return true


## 이번 전투의 고정 입고 품목 (없으면 빈 배열, 무작위)
## 이 던전에서 입고될 수 있는 종류 (던전이 깊을수록 늘어난다)
func intake_pool() -> Array:
	var list := DungeonTable.items_for(dungeon_no)
	var kinds := mini(int(config.get("intake_kinds", list.size())), list.size())
	return list.slice(0, kinds)


func fixed_intake_kinds() -> Array:
	if battle_index == 1 and config.has("fixed_intake_battle1"):
		return config["fixed_intake_battle1"]
	return []


## 던전을 시작할 때 맵에 먼저 던져 두는 아이템 (전투 1 의 긴급 요청을 채울 수 있게).
## 던전 1 = 회복약 · 무기 · 방어구 1개씩, 회복약 단계가 바뀌는 던전 (4 · 7) = 새 회복약 1개
static func start_drop(no: int) -> Array:
	if no == 1:
		return START_KIT.duplicate()
	var potion := DungeonRules.potion_for(no)
	if no > 1 and potion != DungeonRules.potion_for(no - 1):
		return [potion]
	return []


const START_KIT := ["potion_hp", "sword", "armor"]
## 던전 1 시작 때 던지는 아이템 수: START_KIT 3개 + 입고 풀에서 무작위 2개 (예전 시작 입고 5개와 같은 수)
const START_COUNT_FIRST := 5


## 던전 시작 때 던지는 아이템 수 (start_drop 의 고정 아이템 + 나머지는 무작위 입고)
static func start_drop_count(no: int) -> int:
	return START_COUNT_FIRST if no == 1 else start_drop(no).size()


func quest_spec() -> Dictionary:
	var spec := {
		"quantity": int(config["quest_quantity"]),
		"line_max": int(config["line_max"]),
		# 기본 20초 고정 (0.7.3) + 요청 제한시간 스킬 + 증강
		"time_limit": float(config["quest_time_limit_sec"]) + MetaService.quest_time_bonus() + EconomyManager.augment_bonus("quest_time_add"),
		"sp": int(config["quest_reward_sp"]),
		"potion": DungeonRules.potion_for(dungeon_no),  # 요청의 물약 줄은 이 던전의 회복약만
	}
	if config.has("fixed_quest_lines"):
		spec["fixed_lines"] = config["fixed_quest_lines"]  # 고정 퀘스트 줄 (던전 1)
	return spec


func is_ticking_quests() -> bool:
	return state == State.IN_BATTLE or state == State.READY


func game_over() -> void:
	state = State.GAME_OVER
