# SaveService (오토로드, U5). 던전 완료 · 상점 완료 시 자동 저장, 이어하기, 정산 (SYS-01)
# v0.19.0 TECH-001: 안전 쓰기 (SafeStore), 손상·미지원 원본 보존, 정산 기록 (중단 복구), 포기는 새 게임 확정에서만
extends Node

const PATH := "user://save.dat"
const SETTLE_PATH := "user://settlement.cfg"
## 테스트에서는 다른 파일을 쓴다
var path := PATH
var settle_path := SETTLE_PATH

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
	var shelves: Array = shelves_provider.call() if shelves_provider.is_valid() else []
	var data := SaveData.capture(shelves, point, tutorial_done, village_visits)
	var ok := _write_run(data)
	if not ok:
		save_failed.emit()
	return ok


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
	var tmp := SafeStore.tmp_of(path)
	return SafeStore.commit(path,
		func(p: String) -> bool: return _write_text(p, text),
		func(p: String) -> int: return _run_check(p, expect if p == tmp else ""))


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


func has_save() -> bool:
	if DebugPlay.active:
		return DebugPlay.save_present
	return SafeStore.exists(path) or SafeStore.exists(SafeStore.tmp_of(path)) or SafeStore.exists(SafeStore.bak_of(path))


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


## 판 저장 파일 (본 · 임시 · 백업) 을 지운다. 새 게임 확정 뒤 · 완전 초기화에서만 부른다. 손상 원본 (.corrupt) 은 남긴다
func abandon_run() -> void:
	if DebugPlay.active:
		DebugPlay.save_text = ""
		DebugPlay.save_present = false
		return
	SafeStore.remove(path)
	SafeStore.remove(SafeStore.tmp_of(path))
	SafeStore.remove(SafeStore.bak_of(path))


func delete_save() -> void:
	abandon_run()


## ── 정산 기록 (v0.19.0 TECH-001). 정산 시작 전에 기록을 먼저 남기고, 메타 저장이 확정된 뒤에만 run 파일을 지운다 ──

func settlement_pending() -> Dictionary:
	if DebugPlay.active:
		return {}
	var cfg := ConfigFile.new()
	if cfg.load(settle_path) != OK or not cfg.has_section_key("settle", "run_id"):
		return {}
	return {
		"run_id": int(cfg.get_value("settle", "run_id")),
		"sp": int(cfg.get_value("settle", "sp", 0)),
		"rebirth": int(cfg.get_value("settle", "rebirth", 0)),
		"rebirth_flag": bool(cfg.get_value("settle", "rebirth_flag", false)),
	}


func _settle_check(p: String) -> int:
	if not SafeStore.exists(p):
		return SafeStore.Status.MISSING
	var cfg := ConfigFile.new()
	if cfg.load(p) != OK or not cfg.has_section_key("settle", "run_id"):
		return SafeStore.Status.CORRUPT
	return SafeStore.Status.OK


## 판 정산. 성공(true)이면 판 파일과 정산 기록이 모두 정리된 상태다. 실패하면 판과 기록을 그대로 둔다
func settle_run(run_sp: int, run_id: int, rebirth_pts: int, rebirth_flag: bool) -> bool:
	if DebugPlay.active:
		MetaService.save_error = false
		MetaService.bank(run_sp, run_id, rebirth_pts, rebirth_flag)
		return not MetaService.save_error
	var cfg := ConfigFile.new()
	cfg.set_value("settle", "run_id", run_id)
	cfg.set_value("settle", "sp", run_sp)
	cfg.set_value("settle", "rebirth", rebirth_pts)
	cfg.set_value("settle", "rebirth_flag", rebirth_flag)
	var recorded := SafeStore.commit(settle_path, func(p: String) -> bool: return cfg.save(p) == OK, func(p: String) -> int: return _settle_check(p))
	if not recorded:
		return false
	MetaService.save_error = false
	MetaService.bank(run_sp, run_id, rebirth_pts, rebirth_flag)
	if MetaService.save_error:
		return false  # 정산 기록은 남긴다: 다음 시작 때 다시 정산한다
	return _finish_settlement()


## 중단된 정산 복구 (메뉴 · 이어하기 · 신규 진입 전에 부른다). 이미 지급된 판은 지급하지 않고 정리만 한다
func recover_settlement() -> bool:
	var rec := settlement_pending()
	if rec.is_empty():
		return true
	if MetaService.banked_runs.has(int(rec["run_id"])):
		return _finish_settlement()
	return settle_run(int(rec["sp"]), int(rec["run_id"]), int(rec["rebirth"]), bool(rec["rebirth_flag"]))


func _finish_settlement() -> bool:
	abandon_run()
	SafeStore.remove(settle_path)
	SafeStore.remove(SafeStore.tmp_of(settle_path))
	SafeStore.remove(SafeStore.bak_of(settle_path))
	return not SafeStore.exists(path) and not SafeStore.exists(settle_path)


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
