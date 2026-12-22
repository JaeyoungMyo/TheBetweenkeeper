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
## 멀티 엔딩 (2단계): 영구 획득 엔딩 ID · 아공간 조각 ID. 정산 확정 때만 바뀐다 (스킬 초기화와 무관)
var codex_endings: Array = []
var ending_fragments: Array = []
## 에필로그 감상 완료 (EPILOGUE-01-P03-R01). 최초 T00 후반부 뒤 자동 재생을 끝낸 뒤에만 true. 누락 키는 false
var epilogue_seen := false

## 스킬 목록. kind: passive (항상 적용) / active (키로 사용). costs: 레벨마다 드는 포인트
## values: 레벨별 최종 효과 값 (누적 합산 아님). 값은 data/skills/skills.json 에서 읽는다
var SKILLS: Array = []
var POINT_RULES: Dictionary = {}
## 정수 잔여분 (판 SP 보너스의 나머지, 0~99). 프로필에 저장한다
var sp_residual := 0
## 마지막 저장 실패 (v0.19.0 TECH-001). 정산은 이 값이 참이면 run 파일을 지우지 않는다
var save_error := false
## 메타 파일이 있으나 읽을 수 없다 (백업도 없음). 이때는 덮어쓰지 않는다 (0 포인트 프로필로 덮어쓰기 방지)
var unreadable := false


func _init() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/skills/skills.json"))
	SKILLS = d["skills"]
	POINT_RULES = d["point_rules"]


func _ready() -> void:
	load_meta()


func skill(id: String) -> Dictionary:
	for s in SKILLS:
		if s["id"] == id:
			return s
	return {}


func level(id: String) -> int:
	return int(levels.get(id, 0))


## 현재 레벨의 표 값 (없으면 fallback). 레벨 0 이면 fallback
func value(id: String, fallback: float = 0.0) -> float:
	var lv := level(id)
	var values: Array = skill(id).get("values", [])
	if lv <= 0 or values.is_empty():
		return fallback
	return float(values[clampi(lv, 1, values.size()) - 1])


## 다음 레벨에 드는 포인트 (최대면 -1)
func next_cost(id: String) -> int:
	var s := skill(id)
	if s.is_empty() or level(id) >= (s["costs"] as Array).size():
		return -1
	return int(s["costs"][level(id)])


## 선행 스킬 조건 (skills.json requires) 을 만족했는지. 선행 1레벨 이상이면 해금
func requirement_met(id: String) -> bool:
	var s := skill(id)
	if s.is_empty() or s.get("requires") == null:
		return true
	return level(str(s["requires"])) >= 1


## 스킬 초기화: 찍은 포인트를 모두 돌려받고, 초기화 비용 (fee) 을 낸다. 비용이 모자라면 실패
## 저장이 실패하면 포인트와 레벨을 되돌리고 false (save_error 로 저장 실패와 포인트 부족을 구분한다, P1-02)
func reset_skills(fee: int = 20) -> bool:
	if points < fee:
		return false
	var spent := 0
	for s in SKILLS:
		var lv := level(s["id"])
		for i in lv:
			spent += int((s["costs"] as Array)[i])
	var prev_points := points
	var prev_levels := levels.duplicate(true)
	levels.clear()
	points += spent - fee
	if not save_meta():
		points = prev_points
		levels = prev_levels
		return false
	return true


func can_upgrade(id: String) -> bool:
	return next_cost(id) >= 0 and points >= next_cost(id) and requirement_met(id)


## 구매. 저장이 실패하면 포인트 · 레벨 · 도감을 구매 전으로 되돌리고 false 를 돌려준다 (구매 성공으로 보이지 않는다, P1-02)
func upgrade(id: String) -> bool:
	if not can_upgrade(id):
		return false
	var prev_points := points
	var prev_levels := levels.duplicate(true)
	var prev_skills := codex_skills.duplicate()
	points -= next_cost(id)
	levels[id] = level(id) + 1
	if id != "" and not (id in codex_skills):
		codex_skills.append(id)
	if not save_meta():
		points = prev_points
		levels = prev_levels
		codex_skills = prev_skills
		return false
	return true


## 판이 끝났을 때 (게임오버 · 환생) 판의 스킬 포인트를 쌓는다
## run_id 가 있으면 판당 한 번만 받는다 (저장 파일을 복사해 되돌려도 두 번 받지 않는다)
## 반환: 새로 받았으면 true. 판 번호가 없으면 (옛 저장) 적립하지 않는다 (복사로 무제한 적립 방지)
## 판 SP 보너스는 원금에만 한 번 적용하고, 나머지는 sp_residual 에 남긴다 (sp_gain_bonus 와 같은 식)
## 환생 포인트 (rebirth_pts) 도 스킬 포인트로 함께 쌓는다 (재화 하나로 통합)
## add_rebirth: 환생 정산이면 같은 저장에서 환생 횟수도 올린다. 저장이 실패하면 메모리를 되돌리고 false
## grants: {"endings": [...], "fragments": [...]} 정산 확정 지급 (SP 와 같은 저장에서 한 번에 쓴다). run_id 당 한 번만 반영된다
func bank(run_sp: int, run_id: int = 0, rebirth_pts: int = 0, add_rebirth := false, grants: Dictionary = {}) -> bool:
	var g_end: Array = grants.get("endings", [])
	var g_frag: Array = grants.get("fragments", [])
	var has_grants := not g_end.is_empty() or not g_frag.is_empty()
	if (run_sp <= 0 and rebirth_pts <= 0 and not has_grants) or run_id == 0 or banked_runs.has(run_id):
		return false
	var snap := [points, sp_residual, banked_runs.duplicate(), rebirths, codex_endings.duplicate(), ending_fragments.duplicate()]
	banked_runs.append(run_id)
	if banked_runs.size() > 50:
		banked_runs.pop_front()
	var total := sp_gain_bonus(run_sp)
	var pct := int(value("sp_gain"))
	if pct > 0 and run_sp > 0:
		sp_residual = (run_sp * pct + sp_residual) % 100
	points += run_sp + total + rebirth_pts
	if add_rebirth:
		rebirths += 1
	for e in g_end:
		if not (e in codex_endings):
			codex_endings.append(e)
	for f in g_frag:
		if not (f in ending_fragments):
			ending_fragments.append(f)
	if not save_meta():
		points = snap[0]
		sp_residual = snap[1]
		banked_runs = snap[2]
		rebirths = snap[3]
		codex_endings = snap[4]
		ending_fragments = snap[5]
		return false
	return true


## 환생: 판을 끝내고 횟수를 늘린다
func rebirth() -> void:
	rebirths += 1
	save_meta()


## 획득 SP 증가 (sp_gain): 보너스 % (표 값) 를 원금에 적용한 추가 SP. 정수 잔여분 방식
## n = 원금 x 보너스% + 이전 잔여분, 추가 = n / 100 (내림), 잔여분 = n % 100
## 저장 (bank) 전에는 잔여분을 바꾸지 않는다 (미리 보기만)
func sp_gain_bonus(run_sp: int) -> int:
	var pct := int(value("sp_gain"))
	if pct <= 0 or run_sp <= 0:
		return 0
	return (run_sp * pct + sp_residual) / 100


## 이동 속도 보너스 (비율). 표 값 (15/30/45%) 을 0.01 단위로
func speed_bonus() -> float:
	return value("speed") / 100.0



## 이동 속도 스킬 보너스 합계 (비율): 이동 속도 + 경쾌한 발걸음 (대시 직후) + 신속한 배달 (긴급 요청 중)
## + 정리의 달인 (직접 적재 5초 가속). 합산 후 +80% 상한. ctx: dash_recent, quest, sort_fast (bool)
func move_bonus(ctx: Dictionary = {}) -> float:
	var total := speed_bonus()
	if ctx.get("dash_recent", false) and level("light_step") > 0:
		total += value("light_step") / 100.0
	if ctx.get("quest", false) and level("swift_delivery") > 0:
		total += value("swift_delivery") / 100.0
	if ctx.get("sort_fast", false) and level("sort_master") > 0:
		total += value("sort_master") / 100.0
	return total


## 경쾌한 발걸음 지속 시간 (초): 레벨 표 (2 / 3)
func light_step_seconds() -> float:
	var d: Array = skill("light_step").get("durations", [2.0])
	return float(d[clampi(level("light_step"), 1, d.size()) - 1])


## 정리의 달인: 직접 적재 3개 이상 (최근 5초) 이면 가속 지속 시간 (초)
const SORT_WINDOW := 5.0
const SORT_COUNT := 3


## 줍기 범위 보너스 (비율): 표 값 (20/40/60/80%)
func pickup_bonus() -> float:
	return value("pickup_skill") / 100.0


## 긴급 요청 제한 시간 보너스 (초, 일반 요청): 표 값 (3/6/9초). 누적이 아니다
func quest_time_bonus() -> float:
	return value("time_bonus")


## 보스전 요청 제한 시간 보너스 (초): 표 값 (2 ~ 10초)
func boss_time_bonus() -> float:
	return value("boss_time")


## 판마다 무료 리롤 횟수: 표 값 (1/2/3)
func free_rerolls() -> int:
	return int(value("reroll_free"))


## 쓰러짐 때 바닥에 떨어지는 비율: 기본 50%, 쓰러짐 피해 감소 (표 값 40/30/20%)
func collapse_drop_ratio() -> float:
	# 낙하율은 스킬 결과에서 증강 (collapse_add) 마다 10%p 차감, 0 미만 금지
	var base := value("fail_limit", 50.0) / 100.0
	return maxf(0.0, base - 0.1 * EconomyManager.aug_count("collapse_add"))


## 바닥 한도 보너스 (개수): 게임오버 완화 (표 값 5/10/15)
func floor_limit_bonus() -> int:
	return int(value("floor_skill"))


func dash_cooldown() -> float:
	return value("dash", 5.0)


func has_dash() -> bool:
	return level("dash") >= 1


## 같은 아이템 찾기 쿨타임 (초): 표 값 40 / 30 / 20
func find_same_cooldown() -> float:
	return value("find_same", 40.0)


func has_find_same() -> bool:
	return level("find_same") >= 1


## 자동 줍기 (액티브, 키 2): 배웠는지, 쿨타임 (초), 한 번에 줍는 개수
func has_auto_pick() -> bool:
	return level("auto_pick") >= 1


func auto_pick_cooldown() -> float:
	return value("auto_pick_cd", 30.0)


func auto_pick_count() -> int:
	return int(value("auto_pick_count", 1.0))


## 자동 정리 (액티브, 키 3): 배웠는지, 쿨타임 (초)
func has_auto_sort() -> bool:
	return level("auto_sort") >= 1


## 시간 정지 (액티브, 키 4): 배웠는지
func has_time_stop() -> bool:
	return level("time_stop") >= 1


func auto_sort_cooldown() -> float:
	return value("auto_sort_cd", 40.0)


## 판매 자동화: 마을 방문 때 자동으로 파는 개수 (표 값 2/4/6)
func sell_auto_count() -> int:
	return int(value("sell_auto"))


## 요청 물건 표시: 찍었으면 필요한 바닥 아이템을 노랗게 표시
func quest_mark_on() -> bool:
	return level("quest_mark") >= 1


## 판 포인트 규칙 (data/skills/skills.json point_rules)
func point_rule(name: String) -> int:
	return int(POINT_RULES.get(name, 0))


## 테스트용: 모든 진행을 지운다
func reset_all() -> void:
	points = 0
	levels = {}
	rebirths = 0
	sp_residual = 0
	banked_runs = []
	codex_items = []
	codex_skills = []
	codex_augments = []
	codex_scrolls = []
	codex_endings = []
	ending_fragments = []
	unreadable = false
	if not DebugPlay.active:
		SafeStore.remove(path)
		SafeStore.remove(SafeStore.tmp_of(path))
		for w in SafeStore.scratch_files(path):
			SafeStore.remove(w)
		SafeStore.remove(SafeStore.bak_of(path))


## 메타 파일 형식 검사 (ConfigFile + meta 절)
func _meta_check(p: String) -> int:
	if not SafeStore.exists(p):
		return SafeStore.Status.MISSING
	var f := FileAccess.open(p, FileAccess.READ)
	if f == null:
		return SafeStore.Status.IO_ERROR
	f.close()
	var cfg := ConfigFile.new()
	if cfg.load(p) != OK or not cfg.has_section("meta"):
		return SafeStore.Status.CORRUPT
	return SafeStore.Status.OK


## 영구 데이터 쓰기: 임시본 검증 후 교체 (SafeStore). 실패하면 false 와 save_error
func save_meta() -> bool:
	if DebugPlay.active:
		return true  # 테스트 모드: 영구 데이터 파일을 쓰지 않는다
	if unreadable:
		save_error = true
		return false
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "points", points)
	cfg.set_value("meta", "rebirths", rebirths)
	cfg.set_value("meta", "sp_residual", sp_residual)
	cfg.set_value("meta", "levels", levels)
	cfg.set_value("meta", "banked_runs", banked_runs)
	cfg.set_value("meta", "codex_items", codex_items)
	cfg.set_value("meta", "codex_skills", codex_skills)
	cfg.set_value("meta", "codex_augments", codex_augments)
	cfg.set_value("meta", "codex_scrolls", codex_scrolls)
	cfg.set_value("meta", "codex_endings", codex_endings)
	cfg.set_value("meta", "ending_fragments", ending_fragments)
	cfg.set_value("meta", "epilogue_seen", epilogue_seen)
	var ok := SafeStore.commit(path, func(p: String) -> bool: return cfg.save(p) == OK, func(p: String) -> int: return _meta_check(p))
	save_error = not ok
	return ok


func load_meta() -> void:
	var st := SafeStore.resolve(path, func(p: String) -> int: return _meta_check(p))
	unreadable = st == SafeStore.Status.CORRUPT or st == SafeStore.Status.IO_ERROR
	if st != SafeStore.Status.OK:
		return
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		unreadable = true
		return
	points = int(cfg.get_value("meta", "points", 0))
	rebirths = int(cfg.get_value("meta", "rebirths", 0))
	sp_residual = int(cfg.get_value("meta", "sp_residual", 0))
	levels = cfg.get_value("meta", "levels", {})
	if _migrate_boss_time():
		save_meta()
	banked_runs = cfg.get_value("meta", "banked_runs", [])
	codex_items = cfg.get_value("meta", "codex_items", [])
	codex_skills = cfg.get_value("meta", "codex_skills", [])
	codex_augments = cfg.get_value("meta", "codex_augments", [])
	codex_scrolls = cfg.get_value("meta", "codex_scrolls", [])
	# 멀티 엔딩 (2단계): 옛 메타 파일에는 키가 없다 → 빈 배열
	codex_endings = cfg.get_value("meta", "codex_endings", [])
	ending_fragments = cfg.get_value("meta", "ending_fragments", [])
	# 에필로그 감상 기록: 옛 메타 파일에는 키가 없다 → false (미감상)
	epilogue_seen = bool(cfg.get_value("meta", "epilogue_seen", false))


## 보스 요청 시간 (DOC-05): 최대 레벨 5 → 3. 옛 저장의 Lv.4~5 는 3 으로 낮추고, 그 레벨에 옛 비용으로 낸 SP 를 포인트로 돌려준다.
## 옛 비용 6 · 9 · 12 · 15 · 18. 돌려준 양은 옛 저장의 4~5 레벨 투자분 (15 또는 33). 반환: 바뀌었으면 true
const LEGACY_BOSS_TIME_COSTS := [6, 9, 12, 15, 18]


func _migrate_boss_time() -> bool:
	var lv := int(levels.get("boss_time", 0))
	var max_lv := (skill("boss_time").get("costs", []) as Array).size()
	if lv <= max_lv:
		return false
	var refund := 0
	for i in range(max_lv, mini(lv, LEGACY_BOSS_TIME_COSTS.size())):
		refund += int(LEGACY_BOSS_TIME_COSTS[i])
	levels["boss_time"] = max_lv
	points += refund
	return true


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


## 도감 기록: 저장이 실패하면 방금 적은 항목을 되돌린다 (디스크와 메모리가 어긋나지 않게)
func _record(list: Array, id: String) -> void:
	if id == "" or id in list:
		return
	list.append(id)
	if not save_meta():
		list.erase(id)
