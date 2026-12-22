# 증강 V2.2 효과 처리기 (순수 함수). 보유 ID 와 현재 상태 (ctx)를 받아 보너스 값을 돌려준다.
# 게임 객체를 직접 건드리지 않는다. 이동 · 줍기 계산에서 호출한다.
# 구현 상태: 기동 계열 중 M01 · M03 만 구현. 나머지는 IMPLEMENTED 에 없으므로 효과가 0 이다 (보유해도 무효).
class_name AugmentV22Effects
extends RefCounted

const IMPLEMENTED := ["M01", "M02", "M03", "M05", "C01", "C02", "C03", "C05", "O01", "O02", "O03", "O04", "O05", "R01", "D01", "D03", "D02", "D04", "D05", "D06", "D07", "A01", "A02", "A03", "A04", "A05", "A06", "A07", "C04", "C06", "C07", "O06", "O07", "M04", "M06", "M07", "R02", "R03", "R04", "R05", "R06", "R07"]
## M02 가벼운 발걸음 (+20%, 2초), M05 황금 동선 (+40%, 4초), R01 비상 근무 (+25%, 바닥 한계 70% 이상)
const M02_MOVE_BONUS := 0.2
const M05_MOVE_BONUS := 0.4
const R01_MOVE_BONUS := 0.25
## O03 정리의 리듬 (+25%), D01 긴급 출동 (+35%)
const O03_MOVE_BONUS := 0.25
const D01_MOVE_BONUS := 0.35
const D03_PICK_BONUS := 0.6
const D05_MOVE_BONUS := 0.45
## O02 진열 완료: 추가로 줍는 개수
const O02_EXTRA := 2
const A02_EXTRA := 3
## C05 일괄 하역: 추가로 넣는 최대 개수
const C05_EXTRA := 4
## C02 만차 출발: 보자기 가득 찬 상태에서 +20% (상시, 타이머 없음)
const C02_MOVE_BONUS := 0.2
## 증강 이동 보너스 합 상한 (기획: +60%p)
const MOVE_BONUS_CAP := 0.6
## M03: 이만큼 계속 걸어야 발동
const M03_WALK_SEC := 2.0
const M03_PICK_BONUS := 0.5


## 이동 속도 증강 보너스 (배율에 더할 값, 0.25 = +25%).
## ctx: {carried_count: int} (보유 ID 는 held 로 받는다)
static func move_bonus(held: Array, ctx: Dictionary) -> float:
	var total := 0.0
	# M01 빈손의 자유: 가방 실제 수량 0 인 동안만 +25%
	if held.has("M01") and int(ctx.get("carried_count", 0)) == 0:
		total += 0.25
	# C02 만차 출발: 보자기가 가득 찬 동안 +20% (c02_active 는 EconomyManager 가 가득 찬 상태로 넘긴다)
	if held.has("C02") and bool(ctx.get("c02_active", false)):
		total += C02_MOVE_BONUS
	if held.has("O03") and bool(ctx.get("o03_active", false)):
		total += O03_MOVE_BONUS
	if held.has("D01") and bool(ctx.get("d01_active", false)):
		total += D01_MOVE_BONUS
	if held.has("M02") and bool(ctx.get("m02_active", false)):
		total += M02_MOVE_BONUS
	if held.has("M05") and bool(ctx.get("m05_active", false)):
		total += M05_MOVE_BONUS
	if held.has("R01") and bool(ctx.get("floor_high", false)):
		total += R01_MOVE_BONUS
	# D05 배송 전용 통로: 진행 중 요청 물건을 들고 있는 동안 +45%
	if held.has("D05") and bool(ctx.get("d05_active", false)):
		total += D05_MOVE_BONUS
	return minf(total, MOVE_BONUS_CAP)


## 줍기 범위 증강 보너스 (배율에 더할 값). ctx: {walk_sec: float} (정지 0.25초 뒤 0으로 리셋된 걸음 시간)
static func pickup_bonus(held: Array, ctx: Dictionary) -> float:
	var total := 0.0
	# M03 도움닫기: 2초 이상 계속 걸으면 줍기 범위 +50%
	if held.has("M03") and float(ctx.get("walk_sec", 0.0)) >= M03_WALK_SEC:
		total += M03_PICK_BONUS
	# D03 업무 복귀: 배달 성공 뒤 5초간 줍기 범위 +60%
	if held.has("D03") and bool(ctx.get("d03_active", false)):
		total += D03_PICK_BONUS
	return total


## 적재 거리 배율. C03 마지막 한 짐: 가방에 하나만 남았으면 두 배 거리 (ctx: {carried_count})
static func store_range_mul(held: Array, ctx: Dictionary) -> float:
	if held.has("C03") and int(ctx.get("carried_count", 0)) == 1:
		return 2.0
	return 1.0


## 선반 적재 배율 (O01 · O04). kinds: 선반에 든 품목 ID 목록, kind: 넣을 품목 ID ("" 이면 가능성만 본다)
## 두 카드의 배율은 더하지 않고 큰 값만 쓴다. O01: 같은 품목이 있는 선반 1.5배, O04: 한 품목만 2개 이상 둔 선반 2배
static func store_mul(held: Array, kinds: Array, kind: String) -> float:
	var m := 1.0
	if held.has("O01") and not kinds.is_empty() and (kind == "" or kinds.has(kind)):
		m = maxf(m, 1.5)
	if held.has("O04") and kinds.size() >= 2 and _single_kind(kinds) and (kind == "" or str(kinds[0]) == kind):
		m = maxf(m, 2.0)
	return m


## 선반 꺼내기 배율 (O05): 한 품목만 2개 이상 둔 선반은 두 배 거리
static func take_mul(held: Array, kinds: Array) -> float:
	if held.has("O05") and kinds.size() >= 2 and _single_kind(kinds):
		return 2.0
	return 1.0


static func _single_kind(kinds: Array) -> bool:
	for k in kinds:
		if str(k) != str(kinds[0]):
			return false
	return true


static func is_implemented(id: String) -> bool:
	return IMPLEMENTED.has(id)
