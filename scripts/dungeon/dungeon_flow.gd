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
## 긴급 요청이 나올 수 있는 첫 전투 (0.12.0: 모든 던전 2번째 전투부터. 1번째 전투의 입고로 물건을 모은다. 던전 1 은 fixed_quest_battle 2 로 고정)
const QUEST_FIRST_BATTLE := 2
## 중간 보스전 번호 (전투 6회 이상 1개, 9회 이상 2개)
var midboss_battles: Array[int] = []


func start(no: int, rng: RandomNumberGenerator) -> void:
	dungeon_no = no
	config = DungeonTable.get_config(no)
	battle_total = DungeonRules.roll_battle_count(rng, int(config["battle_min"]), int(config["battle_max"]))
	self.rng = rng
	midboss_battles = DungeonRules.midboss_battles(battle_total)
	# 요청은 1번째 전투부터 보스전 앞 전투까지, 중간 보스전은 빼고 고른다. 요청 중에는 시간이 멈추므로 제한 시간과 상관없다 (0.9.0)
	var eligible: Array[int] = []
	for b in range(QUEST_FIRST_BATTLE, quest_last_battle() + 1):
		if not midboss_battles.has(b):
			eligible.append(b)
	quest_battles = DungeonRules.spawn_battles_in(eligible, int(config["quest_count"]), rng)
	if config.has("fixed_quest_battle"):
		quest_battles = [int(config["fixed_quest_battle"])]  # 고정 퀘스트 (던전 1)
	battle_index = 0
	village_handoffs = 0
	state = State.READY


## 전투 길이 (초). 화면의 전투 시간과 같다 (FD3-Q2 A)
const BATTLE_SECONDS := 12.0
## 보스 요청 제한 시간 상한 (명세 3): 35초. 일반 요청 상한 (34초) 은 없앴다 (SKILL-BALANCE-01-FINAL-QA)
const BOSS_TIME_CAP := 35.0
## 전투 사이 쉬는 시간 (초). 요청 중에는 전투 · 쉬는 시간이 멈춘다 (0.9.0)
const BATTLE_GAP_SECONDS := 4.0
## 전투 시작부터 몬스터와 마주치기까지 (초). 그 전 (다가가는 중) 에는 긴급 요청을 내지 않는다 (ADD01). 용사 패널의 접근 연출도 이 값을 쓴다
const ENCOUNTER_SECONDS := 1.0


## 일반 요청을 낼 수 있는가: 보스전 (마지막 전투) 이 아니면 된다.
## 요청 중에는 전투 · 쉬는 시간이 멈추므로 (0.9.0), 요청이 전투 끝 · 보스전 시작과 겹치지 않는다
func can_start_regular_quest() -> bool:
	return battle_index < battle_total and not is_midboss_battle()


## 일반 요청을 낼 수 있는 마지막 전투 = 보스전 바로 앞 전투
func quest_last_battle() -> int:
	return battle_total - 1


## 보스전: 던전의 마지막 전투 (0.8.0)
func is_boss_battle() -> bool:
	return battle_total > 0 and battle_index == battle_total


## 중간 보스전: 전투 6회 이상 던전은 1번, 9회 이상은 2번 (0.10.0, DungeonRules.midboss_battles)
func is_midboss_battle() -> bool:
	return midboss_battles.has(battle_index)


## 보스전 또는 중간 보스전 (보스 요청이 나오고, 일반 요청은 나오지 않는 전투)
func is_any_boss_battle() -> bool:
	return is_boss_battle() or is_midboss_battle()


## 이번 전투 길이 (초): 보스전은 boss_seconds, 중간 보스전은 midboss_seconds, 아니면 BATTLE_SECONDS (12초, 0.11.0)
func battle_seconds() -> float:
	if is_boss_battle():
		return float(config.get("boss_seconds", BATTLE_SECONDS))
	if is_midboss_battle():
		return float(config.get("midboss_seconds", BATTLE_SECONDS))
	return BATTLE_SECONDS


## 보스전 요청이 나올 시각 (보스전 시계 기준 초). 2 ~ 3번을 (보스전 - 2초) 에 고르게 나눈다.
## 요청 중에는 보스전 시계가 멈추므로 (0.9.0), 요청이 끝난 뒤 다음 요청까지 한 구간 (3번이면 약 12.7초) 이 정리 시간으로 남는다
func boss_quest_times() -> Array:
	var span: Array = config.get("midboss_quest_count", [1, 2]) if is_midboss_battle() else config.get("boss_quest_count", [2, 3])
	var n := maxi(1, rng.randi_range(int(span[0]), int(span[1])))
	var seg := (battle_seconds() - 2.0) / float(n)
	var out: Array = []
	for i in n:
		out.append(i * seg + 2.0)
	return out


## 보스전 요청 제한 시간 = 던전 기본 + 스킬 "보스 요청 시간 +" (표 값 5/10/15초) + 증강 "보스 요청 시간" (+5초). 보통 요청 시간 스킬 · 증강은 붙지 않는다.
## 중간 보스가 있는 던전의 마지막 보스는 늘어난 수량만큼 boss_time_per_midboss (4초) 씩 더 준다 (0.11.0)
func boss_quest_time_limit() -> float:
	var t := float(config.get("boss_quest_time_limit_sec", 15)) + MetaService.boss_time_bonus() + EconomyManager.augment_bonus("boss_time_add")
	if is_boss_battle():
		t += midboss_battles.size() * int(config.get("boss_quantity_per_midboss", 0)) * float(config.get("boss_time_per_midboss", 0))
	return minf(t, BOSS_TIME_CAP)


## 보스전 요청: 아이템 1 ~ 2개, 짧은 제한 시간.
## 중간 보스가 있는 던전의 마지막 보스는 중간 보스 하나마다 수량 +boss_quantity_per_midboss (0.10.0)
func boss_quest_spec() -> Dictionary:
	var span: Array = config.get("midboss_quest_quantity", [1, 2]) if is_midboss_battle() else config.get("boss_quest_quantity", [1, 2])
	var add := 0 if is_midboss_battle() else midboss_battles.size() * int(config.get("boss_quantity_per_midboss", 0))
	return {
		"quantity": rng.randi_range(int(span[0]) + add, int(span[1]) + add),
		"time_limit": boss_quest_time_limit(),
		"sp": int(config["quest_reward_sp"]),
		"potion": DungeonRules.potion_for(dungeon_no),
		"categories": DungeonTable.categories_for(dungeon_no),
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
	elif is_midboss_battle():
		intake = int(round(intake * float(config.get("midboss_intake_mul", 1.0))))
	var fixed := fixed_intake_kinds()
	if DungeonRules.is_complete(battle_total - battle_index):
		state = State.DUNGEON_COMPLETE
		return {"intake": intake, "completed": true, "fixed_kinds": fixed}
	state = State.READY
	return {"intake": intake, "completed": false, "fixed_kinds": fixed}


func begin_sleep() -> void:
	state = State.SLEEP
	sleep_left = sleep_total()


## 이번 휴식의 전체 길이 (초). 설정 없이 부르는 경우 (테스트)는 기본 60초, 수면 시간 스킬 레벨마다 +10초
func sleep_total() -> float:
	return float(config.get("sleep_sec", 60)) + 10.0 * MetaService.level("sleep_time")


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


## 지금 입고 (battle_index 전투가 끝난 입고, 던전 시작 때는 0) 뒤 다음 입고 전까지 나올 수 있는 요청 수 = 회복약이 필요한 수 (0.12.2).
## 다음 전투의 일반 요청 수 + 다음 전투가 보스 · 중간 보스면 그 보스 요청 최대 수
func potions_needed_next() -> int:
	var next := battle_index + 1
	if next > battle_total:
		return 0
	var n := quest_battles.count(next)
	if next == battle_total:
		n += int((config.get("boss_quest_count", [2, 3]) as Array)[1])
	elif midboss_battles.has(next):
		n += int((config.get("midboss_quest_count", [1, 2]) as Array)[1])
	return n


## 입고 size 개 중 무조건 회복약인 개수: 입고 수 x intake_potion_ratio (던전이 깊을수록 늘어난다, 올림) 와
## 다음 입고 전까지 나올 요청 수 (potions_needed_next) 중 큰 값, 최소 1 (0.12.5)
func intake_potions(size: int) -> int:
	var by_ratio := ceili(size * float(config.get("intake_potion_ratio", 0.0)) - 0.0001)
	return maxi(1, maxi(by_ratio, potions_needed_next()))


func fixed_intake_kinds() -> Array:
	if battle_index == 1 and config.has("fixed_intake_battle1"):
		return config["fixed_intake_battle1"]
	return []


## 던전을 시작할 때 맵에 먼저 던져 두는 아이템: 던전 1 의 시작 꾸러미 (회복약 · 무기 · 방어구) 만.
## 회복약 단계가 바뀔 때 (던전 4 · 7) 새 회복약을 던지던 것은 없앴다 (0.12.0, 요청이 2번째 전투부터라 1번째 전투 입고로 들어온다)
static func start_drop(no: int) -> Array:
	return START_KIT.duplicate() if no == 1 else []


const START_KIT := ["potion_hp", "wooden_sword", "leather_armor"]
## 던전 1 시작 때 던지는 아이템 수: START_KIT 3개 + 입고 풀에서 무작위 2개 (예전 시작 입고 5개와 같은 수)
const START_COUNT_FIRST := 5


## 던전 시작 때 던지는 아이템 수 (start_drop 의 고정 아이템 + 나머지는 무작위 입고)
static func start_drop_count(no: int) -> int:
	return START_COUNT_FIRST if no == 1 else start_drop(no).size()


func quest_spec() -> Dictionary:
	var spec := {
		"quantity": int(config["quest_quantity"]),
		# 기본 20초 고정 (0.7.3) + 요청 제한시간 스킬 + 증강
		"time_limit": float(config["quest_time_limit_sec"]) + MetaService.quest_time_bonus() + EconomyManager.augment_bonus("quest_time_add"),
		"sp": int(config["quest_reward_sp"]),
		"potion": DungeonRules.potion_for(dungeon_no),  # 요청의 물약 줄은 이 던전의 회복약만
		"categories": DungeonTable.categories_for(dungeon_no),  # 이 던전에 들어오지 않는 분류는 요청하지 않는다
	}
	if config.has("fixed_quest_lines"):
		spec["fixed_lines"] = config["fixed_quest_lines"]  # 고정 퀘스트 줄 (던전 1)
	return spec


func is_ticking_quests() -> bool:
	return state == State.IN_BATTLE or state == State.READY


func game_over() -> void:
	state = State.GAME_OVER
