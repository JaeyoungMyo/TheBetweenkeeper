# 멀티 엔딩 v0.20.0 (1단계) 엔딩 판정. 순수 규칙이다: 화면 · 저장 · 전역 상태를 건드리지 않는다.
# 입력은 판 통계 (run_stats), 판 안 통계 (EndingStats.to_dict), 영구 보유 목록이다. 수치는 data/endings/endings.json.
class_name EndingRules
extends RefCounted

const DATA_PATH := "res://data/endings/endings.json"
const HIDDEN_IDS := ["H01", "H02", "H03", "H04", "H05"]
const FRAGMENT_IDS := ["F01", "F02", "F03", "F04", "F05"]

static var _cfg: Dictionary = {}


## 수치 설정 (endings.json 의 thresholds). 한 번만 읽는다
static func thresholds() -> Dictionary:
	if _cfg.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
		_cfg = parsed.get("thresholds", {}) if parsed is Dictionary else {}
	return _cfg


## H01: 판매 / 입고 >= pct%. 입고가 0이면 판정하지 않는다 (분모 0)
static func h01_met(run_stats: Dictionary) -> bool:
	var intake := int(run_stats.get("intake", 0))
	if intake <= 0:
		return false
	var pct := int(thresholds()["H01"]["sold_pct"])
	return int(run_stats.get("sold", 0)) * 100 >= pct * intake


## H02: 성공 + 실패 >= min_total 이고 성공률 >= success_pct%. 실제 정수 비교 (반올림 표시값을 쓰지 않는다)
static func h02_met(run_stats: Dictionary) -> bool:
	var cfg: Dictionary = thresholds()["H02"]
	var ok := int(run_stats.get("quest_success", 0))
	var ng := int(run_stats.get("quest_failed", 0))
	var total := ok + ng
	if total <= 0 or total < int(cfg["min_total"]):
		return false
	return ok * 100 >= int(cfg["success_pct"]) * total


## H03: 완벽 정리 누적 >= perfect_min (던전당 최대 1회는 EndingStats 가 보장)
static func h03_met(ending: Dictionary, incomplete: bool) -> bool:
	if incomplete:
		return false
	return (ending.get("perfect_dungeons", []) as Array).size() >= int(thresholds()["H03"]["perfect_min"])


## H04: 최초 자동 적재 / 입고 >= auto_pct%. 입고가 0이면 판정하지 않는다
static func h04_met(run_stats: Dictionary, ending: Dictionary, incomplete: bool) -> bool:
	if incomplete:
		return false
	var intake := int(run_stats.get("intake", 0))
	if intake <= 0:
		return false
	var pct := int(thresholds()["H04"]["auto_pct"])
	return int(ending.get("auto_first", 0)) * 100 >= pct * intake


## 조각 판정: 이 판에서 그 조각을 얻었는지 (정보가 불완전하면 항상 거짓)
static func fragment_met(id: String, run_stats: Dictionary, ending: Dictionary, incomplete: bool) -> bool:
	if incomplete:
		return false
	var t: Dictionary = thresholds()
	var cps: Dictionary = ending.get("checkpoints", {})
	match id:
		"F01":
			var c2 := int(t["F01"]["checkpoint"])
			return c2 in (ending.get("perfect_dungeons", []) as Array)
		"F02":
			var cp4: Dictionary = cps.get(str(int(t["F02"]["checkpoint"])), {})
			if cp4.is_empty():
				return false
			return int(cp4.get("ok", 0)) >= int(t["F02"]["success_min"]) and int(cp4.get("ng", 0)) <= int(t["F02"]["fail_max"])
		"F03":
			var cp6: Dictionary = cps.get(str(int(t["F03"]["checkpoint"])), {})
			return not cp6.is_empty() and int(cp6.get("scroll", 0)) >= int(t["F03"]["scroll_min"])
		"F04":
			var cp8: Dictionary = cps.get(str(int(t["F04"]["checkpoint"])), {})
			return not cp8.is_empty() and int(cp8.get("families", 0)) >= int(t["F04"]["family_min"])
		"F05":
			var tail: Dictionary = ending.get("final_tail", {})
			if tail.is_empty():
				return false
			var total := int(tail.get("floor", 0)) + int(tail.get("bag", 0)) + int(tail.get("temp", 0))
			return total <= int(t["F05"]["tail_max"])
	return false


## 판정 진입점.
## input: outcome ("clear" | "gameover" | "abandon"), debug (bool), run_stats (Dictionary),
##        ending (EndingStats.to_dict()), owned (영구 보유 엔딩 ID 배열), fragments (영구 보유 조각 ID 배열)
## 반환: auto_grant (자동 획득, 보통 G00 또는 최초 N00), candidates (선택 UI 후보, 우선순위 순),
##        primary (화면에 먼저 보일 결말), fragments_new (이번 판에 새로 얻은 조각), reason (지급 없음 사유)
static func evaluate(input: Dictionary) -> Dictionary:
	var out := {"auto_grant": [], "candidates": [], "primary": "", "fragments_new": [], "reason": ""}
	var outcome := String(input.get("outcome", ""))
	if bool(input.get("debug", false)):
		out["reason"] = "debug"
		return out
	if outcome == "abandon":
		out["reason"] = "abandon"
		return out
	var owned: Array = input.get("owned", [])
	var owned_frags: Array = input.get("fragments", [])
	var run_stats: Dictionary = input.get("run_stats", {})
	var ending: Dictionary = input.get("ending", {})
	var incomplete := bool(ending.get("incomplete", false))
	if outcome == "gameover":
		out["auto_grant"] = ["G00"]
		out["primary"] = "G00"
		return out
	if outcome != "clear":
		out["reason"] = "unknown_outcome"
		return out

	# 1) 최초 정상 클리어: N00 자동 획득
	var auto: Array = []
	if not ("N00" in owned):
		auto.append("N00")
	out["auto_grant"] = auto

	# 2) 히든 후보 (아직 없는 것만)
	var cands: Array = []
	# T00: H01~H05 전부 영구 보유 상태에서 시작한 판만 자격 (같은 판의 마지막 히든 획득은 반영하지 않는다)
	var all_hidden := true
	for h in HIDDEN_IDS:
		if not (h in owned):
			all_hidden = false
	if all_hidden and not ("T00" in owned):
		cands.append("T00")

	# 3) 조각: N00 을 가진 상태에서 시작한 판만 수집한다
	var frags_new: Array = []
	if "N00" in owned:
		for f in FRAGMENT_IDS:
			if f in owned_frags:
				continue
			if fragment_met(f, run_stats, ending, incomplete):
				frags_new.append(f)
	out["fragments_new"] = frags_new
	var all_frags: Array = owned_frags.duplicate()
	for f in frags_new:
		all_frags.append(f)
	var frag_count := 0
	for f in FRAGMENT_IDS:
		if f in all_frags:
			frag_count += 1
	if "N00" in owned and not ("H05" in owned) and frag_count >= int(thresholds()["H05"]["fragment_count"]):
		cands.append("H05")

	# 4) 나머지 히든 (H01~H04)
	var met := {
		"H01": h01_met(run_stats),
		"H02": h02_met(run_stats),
		"H03": h03_met(ending, incomplete),
		"H04": h04_met(run_stats, ending, incomplete),
	}
	for h in ["H01", "H02", "H03", "H04"]:
		if not (h in owned) and bool(met[h]):
			cands.append(h)
	# 우선순위: 히든 H01~H04 를 앞에, H05 · T00 을 뒤에 둔다 (T00 은 가장 위)
	var ordered: Array = []
	if "T00" in cands:
		ordered.append("T00")
	for h in ["H01", "H02", "H03", "H04", "H05"]:
		if h in cands:
			ordered.append(h)
	out["candidates"] = ordered

	# 5) 기본 결말: 자동 획득이 있으면 그것, 없으면 후보 1순위, 없으면 N00
	if not auto.is_empty():
		out["primary"] = auto[0]
	elif not ordered.is_empty():
		out["primary"] = ordered[0]
	else:
		out["primary"] = "N00"
	return out
