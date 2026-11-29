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

## 스킬 목록. kind: passive (항상 적용) / active (키로 사용). costs: 레벨마다 드는 포인트
const SKILLS := [
	{"id": "speed", "name": "이동 속도", "kind": "passive", "costs": [10, 10, 10], "desc": "이동 속도 +10% (레벨마다)"},
	{"id": "fail_limit", "name": "실패 가능 횟수 +1", "kind": "passive", "costs": [10, 10, 10], "desc": "판 전체 실패 한도 +1 (레벨마다)"},
	{"id": "dash", "name": "대시 (Shift)", "kind": "active", "costs": [10, 10], "desc": "짧게 빠르게 달린다. 레벨 2 부터 쿨타임이 줄어든다"},
	{"id": "find_same", "name": "같은 아이템 찾기 (Q)", "kind": "active", "costs": [10], "desc": "들고 있는 아이템과 같은 아이템을 맵에서 잠깐 밝게 보여 준다"},
]
const DASH_COOLDOWN := [4.0, 2.5]
const REBIRTH_START_GOLD := 50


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


func can_upgrade(id: String) -> bool:
	return next_cost(id) >= 0 and points >= next_cost(id)


func upgrade(id: String) -> bool:
	if not can_upgrade(id):
		return false
	points -= next_cost(id)
	levels[id] = level(id) + 1
	save_meta()
	return true


## 판이 끝났을 때 (게임오버 · 환생) 판의 스킬 포인트를 쌓는다
## run_id 가 있으면 판당 한 번만 받는다 (저장 파일을 복사해 되돌려도 두 번 받지 않는다)
## 반환: 새로 받았으면 true. 판 번호가 없으면 (옛 저장) 적립하지 않는다 (복사로 무제한 적립 방지)
func bank(run_sp: int, run_id: int = 0) -> bool:
	if run_sp <= 0 or run_id == 0 or banked_runs.has(run_id):
		return false
	banked_runs.append(run_id)
	if banked_runs.size() > 50:
		banked_runs.pop_front()
	points += run_sp
	save_meta()
	return true


## 환생: 판을 끝내고 횟수를 늘린다
func rebirth() -> void:
	rebirths += 1
	save_meta()


func speed_bonus() -> float:
	return 0.1 * level("speed")


func failure_bonus() -> int:
	return level("fail_limit")


func has_dash() -> bool:
	return level("dash") >= 1


func dash_cooldown() -> float:
	return DASH_COOLDOWN[clampi(level("dash"), 1, DASH_COOLDOWN.size()) - 1]


func has_find_same() -> bool:
	return level("find_same") >= 1


## D3: 시작 골드 보너스는 4번째 환생까지만 늘어난다 (+200 상한)
func start_gold_bonus() -> int:
	return REBIRTH_START_GOLD * mini(rebirths, 4)


## 테스트용: 모든 진행을 지운다
func reset_all() -> void:
	points = 0
	levels = {}
	rebirths = 0
	banked_runs = []
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


func save_meta() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "points", points)
	cfg.set_value("meta", "rebirths", rebirths)
	cfg.set_value("meta", "levels", levels)
	cfg.set_value("meta", "banked_runs", banked_runs)
	cfg.save(path)


func load_meta() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return
	points = int(cfg.get_value("meta", "points", 0))
	rebirths = int(cfg.get_value("meta", "rebirths", 0))
	levels = cfg.get_value("meta", "levels", {})
	banked_runs = cfg.get_value("meta", "banked_runs", [])
