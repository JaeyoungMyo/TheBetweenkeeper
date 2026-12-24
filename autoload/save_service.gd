# SaveService (오토로드, U5). 던전 완료 · 상점 완료 시 자동 저장, 이어하기, 정산 (SYS-01)
# v0.19.0 TECH-001: 안전 쓰기 (SafeStore), 손상·미지원 원본 보존, 정산 기록 (중단 복구), 포기는 새 게임 확정에서만
extends Node

const PATH := "user://save.dat"
const SETTLE_PATH := "user://settlement.cfg"
## 테스트에서는 다른 파일을 쓴다
var path := PATH
var settle_path := SETTLE_PATH

## 정산 저널 형식 버전 (2: 엔딩 · 조각 지급 목록 포함). 버전 키가 없는 저널은 1 (지급 목록 없음). 더 큰 버전은 미지원으로 보존한다
const JOURNAL_VERSION := 2

var tutorial_done := false
var village_visits := 0
## 저장을 쓰지 못했을 때
signal save_failed
## 선반 배치를 돌려주는 콜백 (StorageRoom 이 등록). 반환: [{facility_id, position, slot_count, slot_items}]
var shelves_provider: Callable
## 마지막 이어하기 판정 (SafeStore.Status). 메인 메뉴 · 게임 씬이 안내를 고른다
var last_status: int = SafeStore.Status.MISSING
## 다음 메인 메뉴 진입 때 한 번 보여 줄 안내 (이어하기 실패 등)
var notice := ""


## point: "dungeon_clear" 또는 "village_clear". 실패하면 false 와 save_failed (호출자에게 전달)
func save_point(point: String) -> bool:
	var data := SaveData.capture(_current_shelves(), point, tutorial_done, village_visits)
	var ok := _write_run(data)
	if not ok:
		save_failed.emit()
	return ok


## 선반 배치: 살아 있는 선반 화면이 있고 비어 있지 않으면 그것을 쓴다. 없으면 (REQUEST 등 보관실을 벗어난 저장) 기존 판 저장의 배치를 그대로 둔다 (END-QA-01: 빈 배치로 덮어쓰지 않는다)
func _current_shelves() -> Array:
	# 살아 있는 제공자의 결과 (빈 배열 포함) 는 그대로 기록한다 (R3 QA-01: 유효한 빈 배치 보존)
	if shelves_provider.is_valid():
		var live: Variant = shelves_provider.call()
		if live is Array:
			return live
	# 제공자가 무효 (보관실 해제 뒤): 같은 판의 기존 저장 배치만 재사용한다. 다른 판의 배치는 가져오지 않는다
	var prev := _peek_dict()
	if prev.is_empty() or int(prev.get("run_id", -1)) != EconomyManager.run_id:
		return []
	var old: Variant = prev.get("shelves", [])
	return old if old is Array else []


## 수면에서 정상적으로 나갈 때만 남은 시간을 체크포인트에 갱신한다.
func save_v22_sleep() -> void:
	if EconomyManager.v22_mode and DungeonManager.flow.state == DungeonFlow.State.SLEEP:
		save_point("dungeon_clear")


func _write_run(data: Dictionary) -> bool:
	var text := SaveCodec.encode(data)
	if DebugPlay.active:
		DebugPlay.save_text = text  # 테스트 모드: 파일 대신 메모리
		DebugPlay.save_present = true
		return true
	var expect := JSON.stringify(data)
	return SafeStore.commit(path,
		func(p: String) -> bool: return _write_text(p, text),
		func(p: String) -> int: return _run_check(p, expect if SafeStore.is_work_slot(p, SafeStore.writing_of(path)) else ""))


func _write_text(p: String, text: String) -> bool:
	var f := FileAccess.open_encrypted_with_pass(p, FileAccess.WRITE, SaveCodec.KEY)
	if f == null:
		return false
	f.store_string(text)
	var ok := f.get_error() == OK
	f.close()
	return ok


## 읽기 · 검증 (SafeStore.Status). expect_payload 가 있으면 본문이 그것과 같아야 한다
func _run_check(p: String, expect_payload := "") -> int:
	if not SafeStore.exists(p):
		return SafeStore.Status.MISSING
	var f := FileAccess.open_encrypted_with_pass(p, FileAccess.READ, SaveCodec.KEY)
	if f == null:
		# 형식이 깨진 파일 (암호 봉투를 못 풂) 은 손상, 권한 · 입출력 오류는 일시 오류로 구분한다
		var err := FileAccess.get_open_error()
		if err == ERR_FILE_CORRUPT or err == ERR_FILE_UNRECOGNIZED or err == ERR_INVALID_DATA or err == ERR_PARSE_ERROR:
			return SafeStore.Status.CORRUPT
		return SafeStore.Status.IO_ERROR
	var text := f.get_as_text()
	f.close()
	var env = JSON.parse_string(text)
	if not (env is Dictionary) or not env.has("payload") or not env.has("sig"):
		return SafeStore.Status.CORRUPT
	var payload: String = env["payload"]
	if SaveCodec._mac(payload) != env["sig"]:
		return SafeStore.Status.CORRUPT
	if expect_payload != "" and payload != expect_payload:
		return SafeStore.Status.CORRUPT
	var d = JSON.parse_string(payload)
	if not (d is Dictionary):
		return SafeStore.Status.CORRUPT
	var ver := int(d.get("version", -1))
	if ver != 1 and ver != SaveData.VERSION:
		return SafeStore.Status.UNSUPPORTED  # 2~4 및 미래 버전은 임의 변환하지 않고 보존한다
	return SafeStore.Status.OK if SaveData.is_valid(SaveData.migrate(d)) else SafeStore.Status.CORRUPT


## 이어할 판이 있는지. 복구 판정 (SafeStore.resolve) 과 같은 후보 목록을 쓴다 (본 파일이 없어도 .bak.old 등이 있으면 있다)
func has_save() -> bool:
	if DebugPlay.active:
		return DebugPlay.save_present
	for p in [path] + SafeStore.candidates(path):
		if SafeStore.exists(p):
			return true
	return false


## 판 파일이 있으나 읽을 수 없다 (권한 · 입출력 오류). 이때 새 게임 · 판 삭제를 막는다 (원본 보호, P1-01)
func main_blocked() -> bool:
	if DebugPlay.active or not SafeStore.exists(path):
		return false
	return _run_check(path) == SafeStore.Status.IO_ERROR


## 이어하기. 성공하면 저장된 데이터를 돌려주고, 실패하면 빈 딕셔너리 (파일은 지우지 않는다: last_status 로 안내)
func load_save() -> Dictionary:
	last_status = SafeStore.Status.MISSING
	if DebugPlay.active:
		var text := _read_memory()
		if text == "":
			return {}
		var dd := SaveData.migrate(SaveCodec.decode(text))
		if dd.is_empty() or not SaveData.is_valid(dd):
			last_status = SafeStore.Status.CORRUPT
			return {}
		last_status = SafeStore.Status.OK
		return _restore(dd)
	last_status = SafeStore.resolve(path, func(p: String) -> int: return _run_check(p))
	if last_status != SafeStore.Status.OK:
		# DEC-01 (2026-12-24): 손상이 확정된 본 파일은 삭제한다. 보존 사본은 만들지 않는다. 권한 · 입출력 오류 (IO_ERROR) 는 건드리지 않는다
		if last_status == SafeStore.Status.CORRUPT and _run_check(path) == SafeStore.Status.CORRUPT:
			SafeStore.remove(path)
		return {}
	var f := FileAccess.open_encrypted_with_pass(path, FileAccess.READ, SaveCodec.KEY)
	if f == null:
		last_status = SafeStore.Status.IO_ERROR
		return {}
	var d := SaveData.migrate(SaveCodec.decode(f.get_as_text()))
	f.close()
	if d.is_empty() or not SaveData.is_valid(d):
		last_status = SafeStore.Status.CORRUPT
		return {}
	return _restore(d)


## 판 저장을 읽기만 한다 (복구 · 상태 변경 없음). 없거나, 읽지 못하거나, 올바르지 않으면 {}
func _peek_dict() -> Dictionary:
	var d := {}
	if DebugPlay.active:
		var text := _read_memory()
		if text != "":
			d = SaveData.migrate(SaveCodec.decode(text))
	elif FileAccess.file_exists(path):
		var f := FileAccess.open_encrypted_with_pass(path, FileAccess.READ, SaveCodec.KEY)
		if f != null:
			d = SaveData.migrate(SaveCodec.decode(f.get_as_text()))
			f.close()
	if d.is_empty() or not SaveData.is_valid(d):
		return {}
	return d


## 판 저장의 지점 이름 (읽기 전용). 없거나 읽지 못하면 ""
func peek_point() -> String:
	return str(_peek_dict().get("point", ""))


## 선택 대기 저장이 정상적으로 복구 가능한지 (읽기 전용). 손상 · 미지원 · 읽기 실패는 false 라서 기존 정책을 탄다
## 진엔딩 미완료 저장이 정상 복구 가능한지 (읽기 전용). 정산 저널이 남아 있으면 기존 정산 복구가 먼저다
func peek_true_pending() -> bool:
	var d := _peek_dict()
	return TrueEnding.is_pending(str(d.get("true_ending", "NONE")))


func peek_choice_ready() -> bool:
	var d := _peek_dict()
	if str(d.get("point", "")) != "ending_choice":
		return false
	var c: Variant = d.get("ending_choice")
	if not (c is Dictionary):
		return false
	var ev: Variant = (c as Dictionary).get("ev")
	return ev is Dictionary and ((ev as Dictionary).get("candidates", []) as Array).size() >= 1


func _restore(d: Dictionary) -> Dictionary:
	SaveData.restore(d)
	tutorial_done = bool(d["tutorial_done"])
	village_visits = int(d["village_visits"])
	return d


func _read_memory() -> String:
	return DebugPlay.save_text if DebugPlay.save_present else ""


const SETTINGS_PATH := "user://settings.cfg"
## 튜토리얼 완료 표시를 쓰는 파일. 테스트는 다른 경로로 바꿔 실제 사용자 설정을 건드리지 않는다 (QA S-4)
var settings_path := SETTINGS_PATH


## 튜토리얼 완료 표시 (저장 파일과 별도, 게임 진행 저장을 지워도 남는다)
func tutorial_done_saved() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(settings_path) != OK:
		return false
	return bool(cfg.get_value("progress", "tutorial_done", false))


## 디버그 완전 초기화용: 튜토리얼 완료 표시를 지운다
func clear_tutorial_done() -> void:
	if DebugPlay.active:
		return
	var cfg := ConfigFile.new()
	cfg.load(settings_path)
	cfg.set_value("progress", "tutorial_done", false)
	cfg.save(settings_path)


func mark_tutorial_done() -> void:
	if DebugPlay.active:
		return
	var cfg := ConfigFile.new()
	cfg.load(settings_path)
	cfg.set_value("progress", "tutorial_done", true)
	cfg.save(settings_path)


## 프롤로그 최초 진입 표시 (반복 방지 전용, settings.cfg [progress]). 튜토리얼 완료 표시와 독립이다
func prologue_seen_saved() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(settings_path) != OK:
		return false
	return bool(cfg.get_value("progress", "prologue_seen", false))


## 디버그 완전 초기화용: 프롤로그 시청 기록을 지운다 (다음 새 게임에서 프롤로그가 다시 나온다)
func clear_prologue_seen() -> void:
	if DebugPlay.active:
		return
	var cfg := ConfigFile.new()
	cfg.load(settings_path)
	cfg.set_value("progress", "prologue_seen", false)
	cfg.save(settings_path)


## 프롤로그 시청 완료 (completed · skipped) 때만 호출. 쓰기 성공 여부를 돌려준다
func mark_prologue_seen() -> bool:
	if DebugPlay.active:
		return true
	var cfg := ConfigFile.new()
	cfg.load(settings_path)
	cfg.set_value("progress", "prologue_seen", true)
	return cfg.save(settings_path) == OK


## 판 저장 파일을 지운다 (새 게임 확정 · 완전 초기화). 백업 계열을 먼저 지우고 본 파일을 마지막에 지운다.
## 도중 실패하면 본 파일이 남아 있으므로 이전 판이 되살아나지 않고, false 를 호출자에게 돌려준다.
## 본 파일이 손상되어 있으면 보존 사본 없이 지운다 (DEC-01, 2026-12-24). 미지원 원본은 .unsupported 로 보존 후 지운다.
func abandon_run() -> bool:
	if DebugPlay.active:
		DebugPlay.save_text = ""
		DebugPlay.save_present = false
		return true
	# 판 파일 슬롯 (본 파일 · 백업 · .old · 구버전 임시본). 읽을 수 없는 원본은 어떤 슬롯도 지우지 않는다
	# 작업 슬롯 (.writing · .copying 과 번호 슬롯) 은 복구 후보가 아니므로 여기서 읽지도 지우지도 않는다 (SAVE-R05-A)
	var slots := [path, SafeStore.bak_of(path), SafeStore.old_of(SafeStore.bak_of(path)), SafeStore.old_of(path), SafeStore.tmp_of(path)]
	var check := func(q: String) -> int: return _run_check(q)
	for p in slots:
		if SafeStore.exists(p) and _run_check(p) == SafeStore.Status.IO_ERROR:
			return false
	# 손상 확정 파일은 보존 사본 없이 지운다 (DEC-01). 미지원은 보존에 성공한 뒤에만 지운다 (.unsupported). 정상 찌꺼기는 그대로 지운다
	for p in slots:
		if not SafeStore.exists(p):
			continue
		if _run_check(p) == SafeStore.Status.CORRUPT:
			if not SafeStore.remove(p):
				return false
		elif not SafeStore.retire(p, check):
			return false
	# 지우기: 백업 계열 · 찌꺼기 → 본 파일 마지막 (중간 실패 시 본 파일이 남아 이전 판이 되살아나지 않게)
	for p in [SafeStore.bak_of(path), SafeStore.old_of(SafeStore.bak_of(path)), SafeStore.tmp_of(path), SafeStore.old_of(path), path]:
		if not SafeStore.remove(p):
			return false
	return true


func delete_save() -> void:
	abandon_run()


## ── 정산 기록 (v0.19.0 TECH-001). 정산 시작 전에 기록을 먼저 남기고, 메타 저장이 확정된 뒤에만 판 파일을 지운다 ──

## 정산 기록 상태: "none" (기록 없음) · "pending" (정산 대기, rec 포함) · "broken" (있으나 읽을 수 없음 또는 값이 틀림: 진입 차단)
func settlement_state() -> Dictionary:
	if DebugPlay.active:
		return {"state": "none"}
	var st := SafeStore.resolve(settle_path, func(p: String) -> int: return _settle_check(p))
	if st == SafeStore.Status.MISSING:
		return {"state": "none"}
	if st != SafeStore.Status.OK:
		return {"state": "broken"}
	if _settle_check(settle_path) != SafeStore.Status.OK:  # 복구 뒤 재읽기 검증: 실제 사용할 값이 정상이어야 한다
		return {"state": "broken"}
	var cfg := ConfigFile.new()
	if cfg.load(settle_path) != OK:
		return {"state": "broken"}
	return {"state": "pending", "rec": {
		"run_id": int(cfg.get_value("settle", "run_id")),
		"sp": int(cfg.get_value("settle", "sp")),
		"rebirth": int(cfg.get_value("settle", "rebirth")),
		"rebirth_flag": bool(cfg.get_value("settle", "rebirth_flag")),
		"grants": _journal_grants(cfg),
	}}


## 저널의 엔딩 · 조각 지급 목록. 키가 없으면 (v1) 빈 목록
static func _journal_grants(cfg: ConfigFile) -> Dictionary:
	return {
		"endings": _ids_of(str(cfg.get_value("settle", "endings", ""))),
		"fragments": _ids_of(str(cfg.get_value("settle", "fragments", ""))),
		"candidates": _ids_of(str(cfg.get_value("settle", "cands", ""))),
	}


static func _ids_of(text: String) -> Array:
	var out: Array = []
	for part in text.split(",", false):
		out.append(part)
	return out


func settlement_pending() -> Dictionary:
	var s := settlement_state()
	return s["rec"] if s["state"] == "pending" else {}


## 정산 기록 검사. 필드 누락 · 자료형 오류 · 음수 SP · 0 런 번호는 손상. expect 가 있으면 값까지 대조한다 (임시본 검증)
func _settle_check(p: String, expect := {}) -> int:
	if not SafeStore.exists(p):
		return SafeStore.Status.MISSING
	var cfg := ConfigFile.new()
	if cfg.load(p) != OK:
		return SafeStore.Status.CORRUPT
	var types := {"run_id": TYPE_INT, "sp": TYPE_INT, "rebirth": TYPE_INT, "rebirth_flag": TYPE_BOOL}
	for key in types:
		if not cfg.has_section_key("settle", key) or typeof(cfg.get_value("settle", key)) != types[key]:
			return SafeStore.Status.CORRUPT
	# 버전 (옛 저널은 키가 없다 = 1). 더 새 버전은 해석하지 않고 미지원으로 보존한다
	if cfg.has_section_key("settle", "jv"):
		if typeof(cfg.get_value("settle", "jv")) != TYPE_INT or int(cfg.get_value("settle", "jv")) < 1:
			return SafeStore.Status.CORRUPT
		if int(cfg.get_value("settle", "jv")) > JOURNAL_VERSION:
			return SafeStore.Status.UNSUPPORTED
	for key in ["endings", "fragments", "cands"]:
		if cfg.has_section_key("settle", key):
			if typeof(cfg.get_value("settle", key)) != TYPE_STRING:
				return SafeStore.Status.CORRUPT
			for id in _ids_of(str(cfg.get_value("settle", key))):
				if not (str(id).length() == 3 and str(id)[0] in ["G", "N", "H", "T", "F"]):
					return SafeStore.Status.CORRUPT
	if int(cfg.get_value("settle", "run_id")) == 0 or int(cfg.get_value("settle", "sp")) < 0 or int(cfg.get_value("settle", "rebirth")) < 0:
		return SafeStore.Status.CORRUPT
	for key in expect:
		if cfg.get_value("settle", key) != expect[key]:
			return SafeStore.Status.CORRUPT
	return SafeStore.Status.OK


## 판 정산. 메타 저장이 확정되면 true (지급 완료). 이후 파일 정리가 실패해도 지급은 되돌리지 않는다 (정산 기록이 남아 다음 복구에서 정리만 한다)
## 정산이 끝까지 끝났는지 (지급 + 판 파일 · 정산 기록 정리). 화면은 이 값이 참일 때만 다음 판으로 넘어간다.
## 거짓이면 판과 정산 기록은 그대로 두고, 다시 부르면 지급 없이 정리만 이어서 한다 (P0-02)
## payload: {"endings": [...], "fragments": [...], "candidates": [...]} 엔딩 · 조각 지급 계획 (EndingRules.plan 결과). 없으면 SP 만 정산
func settle_complete(run_sp: int, run_id: int, rebirth_pts: int, rebirth_flag: bool, payload: Dictionary = {}) -> bool:
	return settle_run(run_sp, run_id, rebirth_pts, rebirth_flag, payload) and settlement_state()["state"] == "none"


## 마지막 정산에서 실제로 새로 지급된 조각 ID (저장 성공 · 신규 지급 확정 후에만 채운다). 표시 전용
var last_granted_fragments: Array = []


func settle_run(run_sp: int, run_id: int, rebirth_pts: int, rebirth_flag: bool, payload: Dictionary = {}) -> bool:
	last_granted_fragments = []
	if DebugPlay.active:
		MetaService.save_error = false
		MetaService.bank(run_sp, run_id, rebirth_pts, rebirth_flag)  # 디버그: 엔딩 · 조각 지급 없음
		return not MetaService.save_error
	if settlement_state()["state"] == "broken":
		return false  # 깨진 정산 기록이 있으면 새 정산을 시작하지 않는다 (기록은 그대로 둔다)
	# 같은 판의 정산 기록이 이미 있으면 처음 확정한 지급 목록을 그대로 쓴다 (재시도 때 목록이 바뀌지 않게)
	var pend := settlement_pending()
	if not pend.is_empty() and int(pend["run_id"]) != run_id:
		return false  # R3 QA-05: 다른 판의 대기 저널은 새 지급 전에 차단하고 보존한다
	if not pend.is_empty() and int(pend["run_id"]) == run_id:
		payload = {"endings": pend["grants"]["endings"], "fragments": pend["grants"]["fragments"], "candidates": pend["grants"]["candidates"]}
	var endings: Array = payload.get("endings", [])
	var fragments: Array = payload.get("fragments", [])
	var cands: Array = payload.get("candidates", [])
	var expect := {"run_id": run_id, "sp": run_sp, "rebirth": rebirth_pts, "rebirth_flag": rebirth_flag,
		"jv": JOURNAL_VERSION, "endings": ",".join(endings), "fragments": ",".join(fragments), "cands": ",".join(cands)}
	var cfg := ConfigFile.new()
	for key in expect:
		cfg.set_value("settle", key, expect[key])
	var recorded := SafeStore.commit(settle_path,
		func(q: String) -> bool: return cfg.save(q) == OK,
		func(q: String) -> int: return _settle_check(q, expect if SafeStore.is_work_slot(q, SafeStore.writing_of(settle_path)) else {}))
	if not recorded:
		return false
	MetaService.save_error = false
	var frags_before: Array = MetaService.ending_fragments.duplicate()
	MetaService.bank(run_sp, run_id, rebirth_pts, rebirth_flag, {"endings": endings, "fragments": fragments})
	if MetaService.save_error:
		return false  # 지급되지 않았다: 정산 기록과 판을 그대로 둔다
	# 실제 신규 지급 = 지급 전에 없던 조각 중 지금 보유가 된 것 (이미 지급된 판의 재호출은 빈 목록)
	for f in fragments:
		if not (f in frags_before) and (f in MetaService.ending_fragments):
			last_granted_fragments.append(f)
	_finish_settlement(run_id)
	return true


## 중단된 정산 복구 (메뉴 · 이어하기 · 신규 진입 전에 부른다). 기록이 깨졌거나 정리가 끝나지 않으면 false (진입 차단)
func recover_settlement() -> bool:
	last_granted_fragments = []  # 앱 재시작 후 복구는 획득 연출을 생략한다 (정산 화면을 거치지 않음)
	var s := settlement_state()
	if s["state"] == "none":
		return true
	if s["state"] == "broken":
		return false
	var rec: Dictionary = s["rec"]
	if MetaService.banked_runs.has(rec["run_id"]):
		_finish_settlement(int(rec["run_id"]))
	else:
		if not settle_run(rec["sp"], rec["run_id"], rec["rebirth"], rec["rebirth_flag"], rec["grants"]):
			return false
	return settlement_state()["state"] == "none"


## 지급 확정 후 정리: 판 파일을 먼저 지우고 (abandon 순서), 마지막에 정산 기록을 지운다
## run_id 가 판 파일의 run_id 와 같을 때만 판 파일을 지운다 (END-QA-05). 다른 판이거나 정체를 알 수 없으면 판 파일은 그대로 둔다
func _finish_settlement(run_id: int) -> bool:
	if not DebugPlay.active:
		# 판독 I/O 오류가 있는 후보가 있으면 정리를 끝낼 수 없으므로 실패로 둔다 (기존 원본 보호)
		for p in [path, SafeStore.bak_of(path), SafeStore.old_of(SafeStore.bak_of(path)), SafeStore.old_of(path), SafeStore.tmp_of(path)]:
			if SafeStore.exists(p) and _run_check(p) == SafeStore.Status.IO_ERROR:
				return false
		# R3 QA-05: 복구 후보를 개별 판별한다. 같은 판이 확인된 것만 지우고, 혼재 · 판독 불가 · ID 부재는 보존한다.
		# CONFIRMED 저장은 후반부 재개 근거이므로 POST 가 영속화될 때까지 지우지 않는다 (R3 QA-06)
		for p in [path, SafeStore.bak_of(path), SafeStore.old_of(SafeStore.bak_of(path)), SafeStore.old_of(path), SafeStore.tmp_of(path)]:
			if not SafeStore.exists(p):
				continue
			# R5 QA-05: 정상 구조 (서명 · 버전 · 필수 항목) 인 후보만 정리 대상이다. 손상 · 미지원은 보존한다
			if _run_check(p) != SafeStore.Status.OK:
				continue
			var d := _peek_path(p)
			if d.is_empty() or not d.has("run_id") or not TrueEnding.integral(d["run_id"]) or int(d["run_id"]) != run_id or run_id <= 0:
				continue
			if str(d.get("true_ending", "NONE")) in TrueEnding.PHASES:
				continue
			if not SafeStore.remove(p):
				return false
	for p in [SafeStore.bak_of(settle_path), SafeStore.old_of(SafeStore.bak_of(settle_path)), SafeStore.tmp_of(settle_path), SafeStore.old_of(settle_path)]:
		if not SafeStore.remove(p):
			return false
	return SafeStore.remove(settle_path)


func _run_file_matches(run_id: int) -> bool:
	if not DebugPlay.active and not FileAccess.file_exists(path):
		return true  # 지울 판 파일이 없다
	var d := _peek_dict()
	if d.is_empty():
		return false  # 읽을 수 없는 판 파일은 정체를 알 수 없으므로 지우지 않는다
	if not d.has("run_id"):
		return false  # 동일 런을 확인할 수 없는 구형 판 파일은 지우지 않는다 (원본 보호 우선)
	return int(d["run_id"]) == run_id


## 지정한 한 파일만 읽기 (읽기 전용). 읽을 수 없으면 빈 딕셔너리
func _peek_path(p: String) -> Dictionary:
	if not FileAccess.file_exists(p):
		return {}
	var f := FileAccess.open_encrypted_with_pass(p, FileAccess.READ, SaveCodec.KEY)
	if f == null:
		return {}
	var d := SaveData.migrate(SaveCodec.decode(f.get_as_text()))
	f.close()
	return d


## 테스트용 직접 읽기 · 쓰기 (기존 테스트 호환). 테스트 모드에서는 메모리
func _write(text: String) -> bool:
	if DebugPlay.active:
		DebugPlay.save_text = text
		DebugPlay.save_present = true
		return true
	return _write_text(path, text)


func _read() -> String:
	if DebugPlay.active:
		return _read_memory()
	var f := FileAccess.open_encrypted_with_pass(path, FileAccess.READ, SaveCodec.KEY)
	if f == null:
		return ""
	var text := f.get_as_text()
	f.close()
	return text
