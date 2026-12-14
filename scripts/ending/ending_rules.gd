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
			var total := int(tail.get("floor", 0)) + int(tail.get("bag", 0)) + int(tail.get("temp", 0)) + int(tail.get("portal", 0))
			return total <= int(t["F05"]["tail_max"])
	return false


## 판정 진입점.
## input: outcome ("clear" | "gameover" | "abandon"), debug (bool), run_stats (Dictionary),
##        ending (EndingStats.to_dict()), owned (영구 보유 엔딩 ID 배열), fragments (영구 보유 조각 ID 배열)
## 반환: auto_grant (자동 획득: G00 또는 최초 N00), candidates (선택 후보, 우선순위 순, 자동 지급하지 않음),
##        primary (화면에 먼저 보일 결말), fragments_new (이번 판에 새로 얻은 조각), reason (지급 없음 사유)
static func evaluate(input: Dictionary) -> Dictionary:
	var out := {"auto_grant": [], "candidates": [], "primary": "", "fragments_new": [], "reason": "", "t00_branch": false}
	var outcome := String(input.get("outcome", ""))
	if bool(input.get("debug", false)):
		out["reason"] = "debug"
		return out
	if outcome == "abandon":
		out["reason"] = "abandon"
		return out
	if outcome != "clear" and outcome != "gameover":
		out["reason"] = "unknown_outcome"
		return out
	var owned: Array = input.get("owned", [])
	var owned_frags: Array = input.get("fragments", [])
	var run_stats: Dictionary = input.get("run_stats", {})
	var ending: Dictionary = input.get("ending", {})
	var incomplete := bool(ending.get("incomplete", false))

	# 조각: N00 을 가진 상태에서 시작한 판만 수집한다 (게임오버 · 클리어 공통, 적격 조각은 유지)
	var frags_new: Array = []
	if "N00" in owned:
		for f in FRAGMENT_IDS:
			if f in owned_frags:
				continue
			if fragment_met(f, run_stats, ending, incomplete):
				frags_new.append(f)
	out["fragments_new"] = frags_new

	if outcome == "gameover":
		out["auto_grant"] = ["G00"]
		out["primary"] = "G00"
		return out

	# 1) 최초 정상 클리어: N00 자동 획득. 이 판에는 히든 후보를 만들지 않는다 (N00 과 히든 동시 지급 금지, 미선택 이월 없음)
	var auto: Array = []
	if not ("N00" in owned):
		auto.append("N00")
	out["auto_grant"] = auto
	out["primary"] = "N00"

	# T00 분기점: N00 + H01~H05 를 시작 시점에 모두 가진 판. 이번 단계는 지급 · 진입하지 않고 표시만 남긴다
	var all_hidden := "N00" in owned
	for h in HIDDEN_IDS:
		if not (h in owned):
			all_hidden = false
	out["t00_branch"] = all_hidden and not ("T00" in owned)
	if not auto.is_empty():
		out["candidates"] = []
		return out

	# 2) 히든 후보 H01~H05 (아직 없는 것만, 시작 시점 보유 기준)
	var cands: Array = []
	# H05: 영구 조각 + 이번 판 조각 합산 (N00 보유 상태에서 시작한 판)
	var all_frags: Array = owned_frags.duplicate()
	for f in frags_new:
		all_frags.append(f)
	var frag_count := 0
	for f in FRAGMENT_IDS:
		if f in all_frags:
			frag_count += 1
	if "N00" in owned and not ("H05" in owned) and frag_count >= int(thresholds()["H05"]["fragment_count"]):
		cands.append("H05")
	var met := {
		"H01": h01_met(run_stats),
		"H02": h02_met(run_stats),
		"H03": h03_met(ending, incomplete),
		"H04": h04_met(run_stats, ending, incomplete),
	}
	for h in ["H01", "H02", "H03", "H04"]:
		if not (h in owned) and bool(met[h]):
			cands.append(h)
	var ordered: Array = []
	for h in HIDDEN_IDS:
		if h in cands:
			ordered.append(h)
	out["candidates"] = ordered
	if not ordered.is_empty():
		out["primary"] = ordered[0]
	return out


## 정산 지급 계획. 자동 지급 (auto_grant) + 플레이어가 고른 후보 1개 (selected, "" 이면 없음) + 새 조각만 지급한다.
## 후보에 없는 ID 는 거절한다 (ok=false). 후보 전체는 candidates 로 돌려주되 지급하지 않는다 (선택 UI 가 생기기 전까지).
static func plan(ev: Dictionary, selected: String, owned: Array, owned_frags: Array) -> Dictionary:
	var out := {"endings": [], "fragments": [], "candidates": [], "ok": true, "reason": ""}
	var cands: Array = ev.get("candidates", [])
	out["candidates"] = cands.duplicate()
	for e in ev.get("auto_grant", []):
		if not (e in owned) and not (e in out["endings"]):
			out["endings"].append(e)
	if selected != "":
		if not (selected in cands):
			out["ok"] = false
			out["reason"] = "not_eligible:%s" % selected
		elif not (selected in owned) and not (selected in out["endings"]):
			out["endings"].append(selected)
	for f in ev.get("fragments_new", []):
		if not (f in owned_frags) and not (f in out["fragments"]):
			out["fragments"].append(f)
	return out


## 정산 페이로드 (SaveService 저널에 그대로 남는다). 디버그 · 직접 포기 · 환생은 빈 지급.
static func settle_payload(outcome: String, debug: bool, run_stats: Dictionary, ending: Dictionary, owned: Array, owned_frags: Array, selected := "") -> Dictionary:
	if debug or (outcome != "clear" and outcome != "gameover"):
		return {"endings": [], "fragments": [], "candidates": [], "ok": true, "reason": ""}
	var ev := evaluate({"outcome": outcome, "debug": false, "run_stats": run_stats, "ending": ending, "owned": owned, "fragments": owned_frags})
	return plan(ev, selected if selected != "" else auto_pick(ev), owned, owned_frags)


## 후보가 정확히 1개면 플레이어 선택 없이 그 엔딩으로 확정한다. 0개 · 2개 이상이면 "" (2개 이상은 선택 화면이 필요하다)
static func auto_pick(ev: Dictionary) -> String:
	var cands: Array = ev.get("candidates", [])
	return str(cands[0]) if cands.size() == 1 else ""


## 후보가 2개 이상이면 정산 전에 선택 화면을 연다
static func needs_choice(ev: Dictionary) -> bool:
	return (ev.get("candidates", []) as Array).size() >= 2


## 엔딩 진입에 넘기는 최종 엔딩 ID: 자동 지급 (게임오버 G00 · 최초 N00) > 선택 확정 · 1개 자동 확정 > 기본 N00
static func final_id(ev: Dictionary, selected: String) -> String:
	if selected != "":
		return selected
	var auto: Array = ev.get("auto_grant", [])
	if not auto.is_empty():
		return str(auto[0])
	return str(ev.get("primary", "N00"))
