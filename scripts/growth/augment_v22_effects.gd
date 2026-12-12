# 증강 V2.2 효과 처리기 (순수 함수). 보유 ID 와 현재 상태 (ctx)를 받아 보너스 값을 돌려준다.
# 게임 객체를 직접 건드리지 않는다. 이동 · 줍기 계산에서 호출한다.
# 구현 상태: 기동 계열 중 M01 · M03 만 구현. 나머지는 IMPLEMENTED 에 없으므로 효과가 0 이다 (보유해도 무효).
class_name AugmentV22Effects
extends RefCounted

const IMPLEMENTED := ["M01", "M03", "C02", "C03", "C05", "O02", "O03", "D01"]
## O03 정리의 리듬 (+25%), D01 긴급 출동 (+35%)
const O03_MOVE_BONUS := 0.25
const D01_MOVE_BONUS := 0.35
## O02 진열 완료: 추가로 줍는 개수
const O02_EXTRA := 2
## C05 일괄 하역: 추가로 넣는 최대 개수
const C05_EXTRA := 4
## C02 만차 출발: 가방을 채우면 5초간 +30%
const C02_MOVE_BONUS := 0.3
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
	# C02 만차 출발: 가방을 채운 뒤 5초 동안 +30% (타이머는 EconomyManager 가 관리)
	if held.has("C02") and bool(ctx.get("c02_active", false)):
		total += C02_MOVE_BONUS
	if held.has("O03") and bool(ctx.get("o03_active", false)):
		total += O03_MOVE_BONUS
	if held.has("D01") and bool(ctx.get("d01_active", false)):
		total += D01_MOVE_BONUS
	return minf(total, MOVE_BONUS_CAP)


## 줍기 범위 증강 보너스 (배율에 더할 값). ctx: {walk_sec: float} (정지 0.25초 뒤 0으로 리셋된 걸음 시간)
static func pickup_bonus(held: Array, ctx: Dictionary) -> float:
	var total := 0.0
	# M03 도움닫기: 2초 이상 계속 걸으면 줍기 범위 +50%
	if held.has("M03") and float(ctx.get("walk_sec", 0.0)) >= M03_WALK_SEC:
		total += M03_PICK_BONUS
	return total


## 적재 거리 배율. C03 마지막 한 짐: 가방에 하나만 남았으면 두 배 거리 (ctx: {carried_count})
static func store_range_mul(held: Array, ctx: Dictionary) -> float:
	if held.has("C03") and int(ctx.get("carried_count", 0)) == 1:
		return 2.0
	return 1.0


static func is_implemented(id: String) -> bool:
	return IMPLEMENTED.has(id)
