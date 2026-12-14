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
