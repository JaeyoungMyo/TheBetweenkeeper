# 멀티 엔딩 5단계: 진엔딩 T00 자격 · 상태 · 지급 게이트 (정적, 순수 계산).
# 실제 게임 안 진입 (마지막 요청 전용 플레이, 배달구) 은 아직 연결하지 않았다. ENTRY_ENABLED 가 true 가 되기 전에는 D10 클리어가 기존 경로를 그대로 탄다.
class_name TrueEnding
extends RefCounted

const NONE := "NONE"
const INTRO := "TRUE_ENDING_INTRO"
const REQUEST := "TRUE_ENDING_REQUEST"
const CONFIRMED := "TRUE_ENDING_CONFIRMED"
const PHASES := [INTRO, REQUEST, CONFIRMED]
const TARGET := "T00"
## 실제 게임 안 진입 스위치. 마지막 요청 플레이와 배달구 연결 전까지 false
const ENTRY_ENABLED := false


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
	return phase in PHASES


## 5-3a: 실제 연결 저장 지점 이름 (save point). 판 저장의 point 로 쓰고, 이어하기가 이 값으로 복구 경로를 고른다
const POINT_INTRO := "true_intro"
const POINT_REQUEST := "true_request"


## D10 클리어 분기: 진엔딩 자격이 있으면 "INTRO" (일반 선택 · 정산 · 지연 전환을 하지 않는다), 아니면 "NORMAL".
## entry_on 은 ENTRY_ENABLED. owned 는 판 시작 시점의 보유 목록 (정산 전 메타)이므로 이번 판의 마지막 H 는 포함되지 않는다.
static func route_clear(owned: Array, outcome: String, debug: bool, entry_on: bool) -> String:
	if not entry_on:
		return "NORMAL"
	return "INTRO" if eligible(owned, outcome, debug) else "NORMAL"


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
	return ""
