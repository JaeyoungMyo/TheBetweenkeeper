# 멀티 엔딩 5단계: 진엔딩 T00 자격 · 상태 · 지급 게이트 (정적, 순수 계산).
# 실제 게임 안 진입: D10 클리어 → 진엔딩 자격 시 INTRO. ENTRY_ENABLED 는 5-3d 에서 true.
class_name TrueEnding
extends RefCounted

const NONE := "NONE"
const INTRO := "TRUE_ENDING_INTRO"
const REQUEST := "TRUE_ENDING_REQUEST"
const CONFIRMED := "TRUE_ENDING_CONFIRMED"
const PHASES := [INTRO, REQUEST, CONFIRMED]
## END-QA-06: 정산은 끝났고 후반부 (part b) 를 아직 다 보지 않은 상태. 재개하면 후반부부터 이어 보며 정산은 다시 하지 않는다
const POST := "TRUE_ENDING_POST"
const POINT_POST := "true_post"
const TARGET := "T00"
## 실제 게임 안 진입 스위치. 마지막 요청 플레이와 배달구 연결 전까지 false
## 진엔딩 진입 스위치 (5-3d 에서 true). 실제 D10 클리어 → INTRO → REQUEST → 배달구 → 정산 → 후반부 흐름이 자동 통합 테스트로 검증됨
static var ENTRY_ENABLED := true


## 자격: 정상 D10 클리어, 판 시작 시 N00 과 H01~H05 전부 보유, T00 미보유, 디버그 아님.
## owned 는 정산 전 영구 기록 (판 시작 시점과 같다). G00 은 조건이 아니다.
static func eligible(owned: Array, outcome: String, debug: bool) -> bool:
	if debug or outcome != "clear":
		return false
	if TARGET in owned or not ("N00" in owned):
		return false
	for h in ["H01", "H02", "H03", "H04", "H05"]:
		if not (h in owned):
			return false
	return true


## 지급 계획: 확정 (CONFIRMED) 상태의 정산에서만 T00 을 넣는다. 이미 보유면 넣지 않는다 (중복 금지)
static func grant_for(phase: String, owned: Array, debug: bool) -> Array:
	# 확정 단계라도 자격 (N00 + H01~H05 보유, T00 미보유, 디버그 아님) 이 없으면 지급하지 않는다
	if debug or phase != CONFIRMED:
		return []
	if TARGET in owned or not ("N00" in owned):
		return []
	for h in ["H01", "H02", "H03", "H04", "H05"]:
		if not (h in owned):
			return []
	return [TARGET]


static func is_pending(phase: String) -> bool:
	return phase in PHASES or phase == POST


## 일반 정산 · 환생 · 새 게임을 막는 단계 (정산 전 진엔딩 절차). 후반부 대기 (POST) 는 정산이 끝났으므로 막지 않는다
static func blocks_general(phase: String) -> bool:
	return phase in PHASES


## 5-4-R5 QA-02: 일반 정산 · 새 게임 · 환생 · 바닥 초과 정산 차단 범위 (INTRO~CONFIRMED 와 POST). 후반부 대기 중 일반 흐름을 열지 않는다
static func blocks_settlement(phase: String) -> bool:
	return phase in PHASES or phase == POST


## 5-3a: 실제 연결 저장 지점 이름 (save point). 판 저장의 point 로 쓰고, 이어하기가 이 값으로 복구 경로를 고른다
const POINT_INTRO := "true_intro"
const POINT_REQUEST := "true_request"


## D10 클리어 분기: 진엔딩 자격이 있으면 "INTRO" (일반 선택 · 정산 · 지연 전환을 하지 않는다), 아니면 "NORMAL".
## entry_on 은 ENTRY_ENABLED. owned 는 판 시작 시점의 보유 목록 (정산 전 메타)이므로 이번 판의 마지막 H 는 포함되지 않는다.
static func route_clear(owned: Array, outcome: String, debug: bool, entry_on: bool) -> String:
	if not entry_on:
		return "NORMAL"
	return "INTRO" if eligible(owned, outcome, debug) else "NORMAL"


## END-QA-07: 런 시작 때 고정한 자격 (EconomyManager.true_eligible) 으로 판정한다. 중간에 도감이나 H 가 바뀌어도 바뀌지 않는다.
## 고정 자격이 없으면 (구버전 저장 포함) 진엔딩에 들어가지 않는다. 이미 T00 을 가졌으면 다시 들어가지 않는다
static func route_pinned(pinned: bool, owned: Array, outcome: String, debug: bool, entry_on: bool) -> String:
	if not entry_on or not pinned or debug or outcome != "clear" or TARGET in owned:
		return "NORMAL"
	return "INTRO"


## END-QA-07: 런 시작 시 자격을 고정한다 (디버그 · 이미 T00 보유 · 조건 미달은 false)
static func pin_at_run_start(owned: Array, debug: bool) -> bool:
	return eligible(owned, "clear", debug)


## INTRO 저장: 확정 기록 (phase) 을 판 저장에 함께 쓴다. 실패하면 phase 를 NONE 으로 되돌리고 false.
static func begin_intro_save() -> bool:
	var before := EconomyManager.true_phase
	EconomyManager.true_phase = INTRO
	if SaveService.save_point(POINT_INTRO):
		return true
	EconomyManager.true_phase = before
	return false


## 전반부 종료 뒤: REQUEST 저장. 실패하면 phase 를 INTRO 로 되돌려 다시 시도할 수 있게 한다.
static func advance_to_request_save() -> bool:
	var before := EconomyManager.true_phase
	EconomyManager.true_phase = REQUEST
	if SaveService.save_point(POINT_REQUEST):
		return true
	EconomyManager.true_phase = before
	return false


## 이어하기 복구 경로: "intro" = 전반부 CUT01~04 부터, "request" = 마지막 요청 상태로 직접, "" = 진엔딩과 무관
static func resume_kind(point: String) -> String:
	if point == POINT_INTRO:
		return "intro"
	if point == POINT_REQUEST:
		return "request"
	if point == POINT_CONFIRMED:
		return "confirmed"
	if point == POINT_DONE:
		return "done"
	if point == POINT_POST:
		return "post"
	return ""


## 5-3b: 고정 정산 계획 (INTRO 에서 만든다). 지급 대상은 T00 하나다 (N00 · 다른 H 는 진엔딩 판에서 추가 지급하지 않는다)
const POINT_CONFIRMED := "true_confirmed"
const POINT_DONE := "true_done"


static func build_plan(run_id: int, sp: int, rebirth: int, fragments: Array) -> Dictionary:
	return {"run_id": run_id, "sp": sp, "rebirth": rebirth, "endings": [TARGET], "fragments": fragments.duplicate(), "candidates": []}


## 저장에서 읽은 계획의 형식 검사. 맞지 않으면 빈 계획 (없음으로 취급)
static func sanitize_plan(v: Variant) -> Dictionary:
	if not (v is Dictionary):
		return {}
	var d: Dictionary = v
	for k in ["run_id", "sp", "rebirth"]:
		if not (d.get(k) is int or d.get(k) is float) or not integral(d.get(k)):
			return {}
	for k in ["endings", "fragments", "candidates"]:
		if not (d.get(k) is Array):
			return {}
	return {"run_id": int(d["run_id"]), "sp": int(d["sp"]), "rebirth": int(d["rebirth"]),
		"endings": Array(d["endings"]).duplicate(), "fragments": Array(d["fragments"]).duplicate(), "candidates": Array(d["candidates"]).duplicate()}


## 지급 전 검증: 계획이 있고, 같은 판 (run_id · SP 일치), T00 이 아직 없고, 지급 대상이 T00 뿐이다
## R3 QA-03: 정수 값인지 (JSON 왕복의 정수값은 허용, 소수부 · 문자 · 불리언 · 무한대는 거부)
static func integral(v: Variant) -> bool:
	if v is int:
		return true
	return v is float and is_finite(v) and v == floor(v)


static func plan_valid(plan: Dictionary, run_id: int, sp: int, owned: Array) -> bool:
	if plan.is_empty() or TARGET in owned or run_id <= 0 or sp < 0:
		return false
	if not integral(plan.get("run_id")) or not integral(plan.get("sp")) or not integral(plan.get("rebirth")):
		return false
	if int(plan.get("run_id", -1)) != run_id or int(plan.get("sp", -1)) != sp:
		return false
	if int(plan.get("rebirth", -1)) != 0:
		return false  # END-QA-03: 진엔딩 계획에는 환생 포인트가 없다
	if (plan.get("endings", []) as Array) != [TARGET]:
		return false
	var seen := {}
	for f in plan.get("fragments", []):
		if not (f is String) or not (f in EndingRules.FRAGMENT_IDS) or seen.has(f):
			return false  # 알 수 없는 조각 · 중복 조각은 거부
		seen[f] = true
	return true


static func begin_confirm_save() -> bool:
	var before := EconomyManager.true_phase
	EconomyManager.true_phase = CONFIRMED
	if SaveService.save_point(POINT_CONFIRMED):
		return true
	EconomyManager.true_phase = before
	return false


## END-QA-06: 정산 성공 직후 후반부 대기 저장 (phase POST). 정산 계획은 비운다
static func begin_post_save() -> bool:
	var before := EconomyManager.true_phase
	EconomyManager.true_phase = POST
	EconomyManager.true_plan = {}
	if SaveService.save_point(POINT_POST):
		return true
	EconomyManager.true_phase = before
	return false


## 영구 정산 (CONFIRMED 저장 뒤에만 호출). 이미 T00 이 있으면 지급하지 않고 성공으로 본다 (재접속 중복 방지).
## 저널은 SaveService.settle_complete 가 기존 계획을 재사용한다.
static func settle_confirmed() -> bool:
	# END-QA-04: 성공 여부는 이 판의 지급 기록 (banked_runs) 으로만 판정한다. 도감의 T00 소유만으로는 성공이 아니다
	if EconomyManager.run_id != 0 and MetaService.banked_runs.has(EconomyManager.run_id):
		return TARGET in MetaService.codex_endings
	# R5 QA-03: 같은 판의 대기 저널이 있으면 그 값을 우선한다. 저널 값이 이 판 (SP · 환생 · 지급 대상) 과 어긋나면 지급 · 덮어쓰기 없이 보존한다
	var pend := SaveService.settlement_pending()
	if not pend.is_empty() and int(pend.get("run_id", -1)) == EconomyManager.run_id:
		var pg: Dictionary = pend.get("grants", {})
		if int(pend.get("sp", -1)) != EconomyManager.run_sp or int(pend.get("rebirth", -1)) != 0 or (pg.get("endings", []) as Array) != [TARGET]:
			return false
		return SaveService.settle_complete(int(pend["sp"]), int(pend["run_id"]), int(pend["rebirth"]), false, pg)
	var p: Dictionary = EconomyManager.true_plan
	if not plan_valid(p, EconomyManager.run_id, EconomyManager.run_sp, MetaService.codex_endings):
		return false
	var payload := {"endings": p["endings"], "fragments": p["fragments"], "candidates": p["candidates"]}
	return SaveService.settle_complete(int(p["sp"]), int(p["run_id"]), int(p["rebirth"]), false, payload)


## 정산 끝: 단계 · 계획을 없앤 판 저장 (done). 실패해도 정산은 끝났으므로 T00 은 다시 지급되지 않는다 (위 가드)
## R3 QA-06: 저장 실패 시 단계를 POST 로 되돌려 메모리와 저장이 어긋나지 않게 한다 (재시도 가능)
static func finish_done_save() -> bool:
	var before := EconomyManager.true_phase
	var before_plan: Dictionary = EconomyManager.true_plan.duplicate(true)
	EconomyManager.true_phase = NONE
	EconomyManager.true_plan = {}
	if SaveService.save_point(POINT_DONE):
		return true
	EconomyManager.true_phase = before
	EconomyManager.true_plan = before_plan
	return false
