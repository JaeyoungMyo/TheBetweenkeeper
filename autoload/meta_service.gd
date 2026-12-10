# 환생 · 스킬 (오토로드). 영구 진행: 스킬 포인트와 찍은 스킬, 환생 횟수는 새 게임을 해도 남는다
# 판 안의 스킬 포인트 (EconomyManager.run_sp) 는 판이 끝나거나 환생할 때 여기에 쌓인다
extends Node

## 테스트에서는 다른 파일을 쓴다
var path := "user://meta.cfg"

var points := 0
var levels: Dictionary = {}
var rebirths := 0
## 포인트를 이미 받은 판 번호 (최근 것만 보관)
var banked_runs: Array = []
## 도감: 한 번이라도 얻은 아이템 · 스킬 · 증강 id (판이 바뀌어도 남는다)
var codex_items: Array = []
var codex_skills: Array = []
var codex_augments: Array = []
var codex_scrolls: Array = []

## 스킬 목록. kind: passive (항상 적용) / active (키로 사용). costs: 레벨마다 드는 포인트
## 값은 data/skills/skills.json 에서 읽는다 (수정은 그 파일에서)
var SKILLS: Array = []
var DASH_COOLDOWN: Array = []
var POINT_RULES: Dictionary = {}
## 이동 속도 스킬 레벨당 더하는 비율 (skills.json speed_per_level, 0.2 = 레벨마다 +20%)
var SPEED_PER_LEVEL := 0.2


func _init() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/skills/skills.json"))
	SKILLS = d["skills"]
	DASH_COOLDOWN = d["dash_cooldown"]
	POINT_RULES = d["point_rules"]
	SPEED_PER_LEVEL = float(d.get("speed_per_level", SPEED_PER_LEVEL))


func _ready() -> void:
	load_meta()


func skill(id: String) -> Dictionary:
	for s in SKILLS:
		if s["id"] == id:
			return s
	return {}


func level(id: String) -> int:
	return int(levels.get(id, 0))


## 다음 레벨에 드는 포인트 (최대면 -1)
func next_cost(id: String) -> int:
	var s := skill(id)
	if s.is_empty() or level(id) >= (s["costs"] as Array).size():
		return -1
	return int(s["costs"][level(id)])


## 선행 스킬 조건 (skills.json requires / req_level) 을 만족했는지
func requirement_met(id: String) -> bool:
	var s := skill(id)
	if s.is_empty() or s.get("requires") == null:
		return true
	return level(str(s["requires"])) >= int(s.get("req_level", 0))


## 스킬 초기화: 찍은 포인트를 모두 돌려받고, 초기화 비용 (fee) 을 낸다. 비용이 모자라면 실패
func reset_skills(fee: int = 20) -> bool:
	if points < fee:
		return false
	var spent := 0
	for s in SKILLS:
		var lv := level(s["id"])
		for i in lv:
			spent += int((s["costs"] as Array)[i])
	levels.clear()
	points += spent - fee
	save_meta()
	return true


func can_upgrade(id: String) -> bool:
	return next_cost(id) >= 0 and points >= next_cost(id) and requirement_met(id)


func upgrade(id: String) -> bool:
	if not can_upgrade(id):
		return false
	points -= next_cost(id)
	levels[id] = level(id) + 1
	record_skill(id)
	save_meta()
	return true


## 판이 끝났을 때 (게임오버 · 환생) 판의 스킬 포인트를 쌓는다
## run_id 가 있으면 판당 한 번만 받는다 (저장 파일을 복사해 되돌려도 두 번 받지 않는다)
## 반환: 새로 받았으면 true. 판 번호가 없으면 (옛 저장) 적립하지 않는다 (복사로 무제한 적립 방지)
## 환생 포인트 (rebirth_pts) 도 스킬 포인트로 함께 쌓는다 (재화 하나로 통합)
func bank(run_sp: int, run_id: int = 0, rebirth_pts: int = 0) -> bool:
	if (run_sp <= 0 and rebirth_pts <= 0) or run_id == 0 or banked_runs.has(run_id):
		return false
	banked_runs.append(run_id)
	if banked_runs.size() > 50:
		banked_runs.pop_front()
	points += run_sp + sp_gain_bonus(run_sp) + rebirth_pts
	save_meta()
	return true


## 환생: 판을 끝내고 횟수를 늘린다
func rebirth() -> void:
	rebirths += 1
	save_meta()


func speed_bonus() -> float:
	return SPEED_PER_LEVEL * level("speed")


## 줍기 범위 보너스 (비율): 스킬 레벨 x 25%
func pickup_bonus() -> float:
	return 0.25 * level("pickup_skill")


## 긴급 요청 제한 시간 보너스 (초): 스킬 레벨 x quest_time_per_level (skills.json, 5초)
func quest_time_bonus() -> float:
	return float(_skill_cfg("quest_time_per_level", 5.0)) * level("time_bonus")


## 보스전 요청 제한 시간 보너스 (초): 스킬 레벨 x boss_time_per_level (skills.json, 2초)
func boss_time_bonus() -> float:
	return float(_skill_cfg("boss_time_per_level", 2.0)) * level("boss_time")


## 판마다 무료 리롤 횟수 (스킬 레벨과 같다: 0 · 1 · 2 · 3)
func free_rerolls() -> int:
	return level("reroll_free")


## 쓰러짐 때 바닥으로 떨어지는 비율: 기본 50%, 쓰러짐 스킬 레벨마다 -10% (최소 20%)
func collapse_drop_ratio() -> float:
	return maxf(0.2, 0.5 - 0.07 * level("fail_limit") - 0.1 * EconomyManager.aug_count("collapse_add"))


## 바닥 게임오버 기준 보너스 (게임오버 완화 스킬: 레벨마다 +10)
func floor_limit_bonus() -> int:
	return 10 * level("floor_skill")


## 획득 SP 증가 (sp_gain): 판 SP 를 레벨 x 10% 만큼 더 받는다 (올림, 최소 1)
func sp_gain_bonus(run_sp: int) -> int:
	var lv := level("sp_gain")
	if lv <= 0 or run_sp <= 0:
		return 0
	return ceili(run_sp * 0.1 * lv)


## 판 포인트 규칙 (data/skills/skills.json point_rules)
func point_rule(name: String) -> int:
	return int(POINT_RULES.get(name, 0))


func has_dash() -> bool:
	return level("dash") >= 1


func dash_cooldown() -> float:
	return DASH_COOLDOWN[clampi(level("dash"), 1, DASH_COOLDOWN.size()) - 1]


## 같은 아이템 찾기 쿨타임 (초, skills.json find_same_cooldown)
func find_same_cooldown() -> float:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/skills/skills.json"))
	var base := float(d["find_same_cooldown"])
	return maxf(float(d["find_same_cooldown_min"]), base - float(d["find_same_cooldown_cut"]) * maxi(0, level("find_same") - 1))


func has_find_same() -> bool:
	return level("find_same") >= 1


## 자동 줍기 (액티브, 키 2): 배웠는지, 쿨타임 (초), 한 번에 줍는 개수. 값은 skills.json auto_pick_*
func has_auto_pick() -> bool:
	return level("auto_pick") >= 1


func auto_pick_cooldown() -> float:
	return float(_skill_cfg("auto_pick_cooldown", 30.0)) - float(_skill_cfg("auto_pick_cooldown_cut", 5.0)) * level("auto_pick_cd")


func auto_pick_count() -> int:
	return int(_skill_cfg("auto_pick_count", 1)) + int(_skill_cfg("auto_pick_count_add", 2)) * level("auto_pick_count")


## 자동 정리 (액티브, 키 3): 배웠는지, 쿨타임 (초). 값은 skills.json auto_sort_*
func has_auto_sort() -> bool:
	return level("auto_sort") >= 1


func auto_sort_cooldown() -> float:
	return float(_skill_cfg("auto_sort_cooldown", 40.0)) - float(_skill_cfg("auto_sort_cooldown_cut", 5.0)) * level("auto_sort_cd")


## skills.json 의 스킬 밖 설정값 하나
var _cfg_cache: Dictionary = {}


func _skill_cfg(key: String, fallback: Variant) -> Variant:
	if _cfg_cache.is_empty():
		_cfg_cache = JSON.parse_string(FileAccess.get_file_as_string("res://data/skills/skills.json"))
	return _cfg_cache.get(key, fallback)


## 판매 자동화: 마을 방문 때 자동으로 파는 개수 (레벨 x 2)
func sell_auto_count() -> int:
	return 2 * level("sell_auto")


## 요청 물건 표시: 찍었으면 필요한 바닥 아이템을 노랗게 표시
func quest_mark_on() -> bool:
	return level("quest_mark") >= 1


## 테스트용: 모든 진행을 지운다
func reset_all() -> void:
	points = 0
	levels = {}
	rebirths = 0
	banked_runs = []
	codex_items = []
	codex_skills = []
	codex_augments = []
	codex_scrolls = []
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


func save_meta() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "points", points)
	cfg.set_value("meta", "rebirths", rebirths)
	cfg.set_value("meta", "levels", levels)
	cfg.set_value("meta", "banked_runs", banked_runs)
	cfg.set_value("meta", "codex_items", codex_items)
	cfg.set_value("meta", "codex_skills", codex_skills)
	cfg.set_value("meta", "codex_augments", codex_augments)
	cfg.set_value("meta", "codex_scrolls", codex_scrolls)
	cfg.save(path)


func load_meta() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return
	points = int(cfg.get_value("meta", "points", 0))
	rebirths = int(cfg.get_value("meta", "rebirths", 0))
	levels = cfg.get_value("meta", "levels", {})
	banked_runs = cfg.get_value("meta", "banked_runs", [])
	codex_items = cfg.get_value("meta", "codex_items", [])
	codex_skills = cfg.get_value("meta", "codex_skills", [])
	codex_augments = cfg.get_value("meta", "codex_augments", [])
	codex_scrolls = cfg.get_value("meta", "codex_scrolls", [])


## 도감 기록: 처음 얻을 때 한 번만 적고 저장한다
func record_item(id: String) -> void:
	_record(codex_items, id)


func record_skill(id: String) -> void:
	_record(codex_skills, id)


func record_augment(id: String) -> void:
	_record(codex_augments, id)


## 주문서 효과 (ScrollEffects id) 를 처음 발동했을 때
func record_scroll(id: String) -> void:
	_record(codex_scrolls, id)


func _record(list: Array, id: String) -> void:
	if id == "" or id in list:
		return
	list.append(id)
	save_meta()
