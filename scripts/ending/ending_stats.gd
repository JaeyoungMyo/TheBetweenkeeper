# 멀티 엔딩 v0.20.0 (1단계) 판 안 통계. 기존 run_stats 와 따로 두고 판에서만 쓴다.
# 순수 데이터 + 집계 규칙만 가진다 (화면 · 영구 저장 없음). 판정은 EndingRules 가 한다.
class_name EndingStats
extends RefCounted

## 아이템 인스턴스 ID -> 이번 판에서 처음 적재된 출처 ("manual" | "auto"). 같은 개별 아이템은 최초 1회만 센다
var first_store: Dictionary = {}
var auto_first := 0
var manual_first := 0
## 완벽 정리를 달성한 던전 번호 (던전당 최대 1회)
var perfect_dungeons: Array = []
## 체크포인트 (던전 번호 문자열 -> {"ok", "ng", "scroll", "families"}). 수면 종료 시점에 기록
var checkpoints: Dictionary = {}
## 이번 판에 고른 증강 계열 (중복 없음)
var families: Array = []
## D10 최종 입고 직전 상태 {"floor", "bag", "temp"}. 비어 있으면 아직 없음
var final_tail: Dictionary = {}
## 옛 저장에서 복원되어 이 판의 통계가 완전하지 않다. 조각 · 히든 판정을 하지 않는다
var incomplete := false


## 완벽 정리 판정: 바닥 · 가방 · 임시 보관에 아이템이 하나도 없을 때만 참
static func is_perfect(floor_count: int, bag_count: int, temp_count: int, portal_count: int = 0) -> bool:
	return floor_count <= 0 and bag_count <= 0 and temp_count <= 0 and portal_count <= 0


## 아이템 한 개의 최초 적재를 기록한다. source: "manual" (직접) 또는 "auto" (자동 정리 · 자동 적재 · 주문서 정리)
func record_store(instance_id: int, source: String) -> bool:
	var key := str(instance_id)
	if first_store.has(key):
		return false
	var kind := "auto" if source == "auto" else "manual"
	first_store[key] = kind
	if kind == "auto":
		auto_first += 1
	else:
		manual_first += 1
	return true


## 던전 정비(수면 종료) 시점의 완벽 정리를 기록한다. 던전당 1회
func record_perfect(dungeon_no: int, floor_count: int, bag_count: int, temp_count: int, portal_count: int = 0) -> bool:
	if dungeon_no in perfect_dungeons:
		return false
	if not is_perfect(floor_count, bag_count, temp_count, portal_count):
		return false
	perfect_dungeons.append(dungeon_no)
	return true


## 수면 종료 체크포인트: 그 시점까지의 긴급 요청 · 주문서 · 증강 계열을 남긴다
func checkpoint(dungeon_no: int, quest_ok: int, quest_ng: int, scroll: int) -> void:
	checkpoints[str(dungeon_no)] = {"ok": quest_ok, "ng": quest_ng, "scroll": scroll, "families": families.size()}


## 증강 계열 기록 (빈 문자열 · 이미 있는 계열은 무시)
func record_family(family: String) -> void:
	if family == "" or family in families:
		return
	families.append(family)


## D10 최종 입고 직전 상태를 덮어쓴다 (마지막 전투의 입고 직전 값이 남는다)
func record_final_tail(floor_count: int, bag_count: int, temp_count: int, portal_count: int = 0) -> void:
	final_tail = {"floor": floor_count, "bag": bag_count, "temp": temp_count, "portal": portal_count}


func mark_incomplete() -> void:
	incomplete = true


func perfect_count() -> int:
	return perfect_dungeons.size()


func to_dict() -> Dictionary:
	return {
		"first_store": first_store.duplicate(),
		"auto_first": auto_first,
		"manual_first": manual_first,
		"perfect_dungeons": perfect_dungeons.duplicate(),
		"checkpoints": checkpoints.duplicate(true),
		"families": families.duplicate(),
		"final_tail": final_tail.duplicate(),
		"incomplete": incomplete,
	}


## 저장 값이 비었거나 깨졌으면 빈 통계를 돌려준다 (허위 달성을 막으려고 incomplete 는 호출하는 쪽이 정한다)
static func from_dict(d: Variant) -> EndingStats:
	var s := EndingStats.new()
	if not (d is Dictionary):
		return s
	var src: Dictionary = d
	s.first_store = (src.get("first_store", {}) as Dictionary).duplicate() if src.get("first_store", {}) is Dictionary else {}
	s.auto_first = int(src.get("auto_first", 0))
	s.manual_first = int(src.get("manual_first", 0))
	s.perfect_dungeons = (src.get("perfect_dungeons", []) as Array).duplicate() if src.get("perfect_dungeons", []) is Array else []
	s.checkpoints = (src.get("checkpoints", {}) as Dictionary).duplicate(true) if src.get("checkpoints", {}) is Dictionary else {}
	s.families = (src.get("families", []) as Array).duplicate() if src.get("families", []) is Array else []
	s.final_tail = (src.get("final_tail", {}) as Dictionary).duplicate() if src.get("final_tail", {}) is Dictionary else {}
	s.incomplete = bool(src.get("incomplete", false))
	return s
