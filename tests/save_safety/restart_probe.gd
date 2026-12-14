# 별도 프로세스 재시작 검증용 (QA 전용, 프로덕션 아님). tools/verify_all.sh 가 같은 디렉터리를 두 프로세스가 나눠 쓴다.
# 실행: godot --headless --path . -s res://tests/save_safety/restart_probe.gd -- <mode> <절대 경로 디렉터리>
# mode: tmp_prepare (정상 .tmp 만 남기고 신규 쓰기 실패 후 종료) → tmp_verify (새 프로세스가 복구해서 읽음)
# 클래스 이름 (SafeStore · SaveCodec) 은 컴파일 시점이 아니라 실행 뒤에 load 한다 (자동 로드 전 컴파일 오류 방지).
extends SceneTree


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		print("PROBE_FAIL usage")
		quit(2)
		return
	var dir := args[1].rstrip("/") + "/"
	var save := root.get_node("SaveService")
	save.path = dir + "save.dat"
	save.settle_path = dir + "settlement.cfg"
	var meta := root.get_node("MetaService")
	meta.path = dir + "meta.cfg"
	var code := 2
	match args[0]:
		"tmp_prepare":
			code = _tmp_prepare(save)
		"tmp_verify":
			code = _tmp_verify(save)
		"settle_prepare":
			code = _settle_prepare(save, meta)
		"settle_verify":
			code = _settle_verify(save, meta)
		"post_prepare":
			code = _post_prepare(save, meta)
		"post_verify":
			code = _post_verify(save, meta)
		_:
			print("PROBE_FAIL unknown mode")
	quit(code)


func _run_dict(marker: String) -> Dictionary:
	return {"version": 5, "run_id": int(marker.substr(3)) if marker.begins_with("run") and marker.length() > 3 else 0, "point": "dungeon_clear", "dungeon_no": 1, "failures": 0, "augments": [], "bag_size": 2, "tutorial_done": true, "village_visits": 0, "items": [], "shelves": [], "run_sp": 0, "run_rebirth": 0, "marker": marker}


func _marker(save: Node) -> String:
	var f := FileAccess.open_encrypted_with_pass(save.path, FileAccess.READ, load("res://scripts/save/save_codec.gd").KEY)
	if f == null:
		return "<unreadable>"
	var d: Dictionary = load("res://scripts/save/save_codec.gd").decode(f.get_as_text())
	f.close()
	return str(d.get("marker", "<none>"))


## 정상 구버전 임시본만 남기고, 신규 쓰기는 실패시킨 뒤 종료한다
func _tmp_prepare(save: Node) -> int:
	var ss = load("res://scripts/save/safe_store.gd")
	var codec = load("res://scripts/save/save_codec.gd")
	save._write_text(ss.tmp_of(save.path), codec.encode(_run_dict("only")))
	var ok: bool = ss.commit(save.path, func(q: String) -> bool: return false, func(q: String) -> int: return save._run_check(q))
	if ok or not ss.exists(ss.tmp_of(save.path)):
		print("PROBE_FAIL tmp_prepare: 쓰기 실패인데 임시본을 잃었거나 성공으로 보고함")
		return 3
	print("PROBE_OK tmp_prepare")
	return 0


## 새 프로세스: 단독 임시본을 복구해 읽을 수 있어야 한다
func _tmp_verify(save: Node) -> int:
	var ss = load("res://scripts/save/safe_store.gd")
	var st: int = ss.resolve(save.path, func(q: String) -> int: return save._run_check(q))
	if st != ss.Status.OK or _marker(save) != "only":
		print("PROBE_FAIL tmp_verify status=%d marker=%s" % [st, _marker(save)])
		return 3
	print("PROBE_OK tmp_verify")
	return 0


## 정산 완료 (작업 슬롯 외부 충돌 있음) 후 종료. 이 프로세스가 지급과 정리를 끝낸다
func _settle_prepare(save: Node, meta: Node) -> int:
	meta.points = 100
	meta.rebirths = 0
	meta.save_meta()
	# 앞 단계 (tmp) 가 남긴 판 후보를 치운다: 이 판 (run 9801) 의 정산 시험만 남기도록 fixture 를 정리한다
	var ss0 = load("res://scripts/save/safe_store.gd")
	for stale in [ss0.bak_of(save.path), ss0.old_of(ss0.bak_of(save.path)), ss0.tmp_of(save.path), ss0.old_of(save.path), save.path]:
		if FileAccess.file_exists(stale):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(stale))
	if not _commit_probe_run(save, "run9801"):
		print("PROBE_FAIL settle_prepare: run file")
		return 3
	var slot: String = load("res://scripts/save/safe_store.gd").writing_of(save.path) + ".1"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(slot))
	var f := FileAccess.open(slot + "/keep.txt", FileAccess.WRITE)
	f.store_string("external")
	f.close()
	var done: bool = save.settle_complete(31, 9801, 0, true)
	if not done or meta.points != 131 or meta.rebirths != 1:
		print("PROBE_FAIL settle_prepare complete=%s points=%d rebirths=%d" % [done, meta.points, meta.rebirths])
		return 3
	print("PROBE_OK settle_prepare")
	return 0


## 새 프로세스: 지급은 한 번만 반영돼 있고, 정산 기록은 없고, 판은 되살아나지 않아야 한다
func _settle_verify(save: Node, meta: Node) -> int:
	meta.load_meta()
	var st: String = save.settlement_state()["state"]
	var restored: bool = save.has_save()
	var again: bool = save.recover_settlement()
	meta.load_meta()
	if meta.points != 131 or meta.rebirths != 1 or st != "none" or restored or not again:
		print("PROBE_FAIL settle_verify points=%d rebirths=%d state=%s restored=%s" % [meta.points, meta.rebirths, st, restored])
		return 3
	print("PROBE_OK settle_verify")
	return 0


func _commit_probe_run(save: Node, marker: String) -> bool:
	var ss = load("res://scripts/save/safe_store.gd")
	var codec = load("res://scripts/save/save_codec.gd")
	var data := {"version": 5, "run_id": int(marker.substr(3)) if marker.begins_with("run") and marker.length() > 3 else 0, "point": "dungeon_clear", "dungeon_no": 1, "failures": 0, "augments": [], "bag_size": 2, "tutorial_done": true, "village_visits": 0, "items": [], "shelves": [], "run_sp": 0, "run_rebirth": 0, "marker": marker}
	return ss.commit(save.path, func(q: String) -> bool: return save._write_text(q, codec.encode(data)), func(q: String) -> int: return save._run_check(q))


## R3 QA-06: 지급 후 POST 저장 전에 프로세스가 끝난 상황 (CONFIRMED 저장 · 기록 · 지급 1회)
func _post_prepare(save: Node, meta: Node) -> int:
	var tr = load("res://scripts/ending/true_ending.gd")
	var econ := root.get_node("EconomyManager")
	meta.points = 100
	meta.rebirths = 0
	meta.codex_endings = ["N00", "H01", "H02", "H03", "H04", "H05"]
	meta.banked_runs = []
	meta.save_meta()
	econ.run_id = 456
	econ.run_sp = 31
	econ.true_plan = tr.build_plan(456, 31, 0, [])
	econ.true_phase = tr.CONFIRMED
	if not save.save_point(tr.POINT_CONFIRMED):
		print("PROBE_FAIL post_prepare: confirmed save")
		return 3
	if not tr.settle_confirmed():
		print("PROBE_FAIL post_prepare: settlement")
		return 3
	# POST 저장 전에 종료 (지급은 끝났고 CONFIRMED 저장만 남은 상태)
	if meta.points != 131 or meta.banked_runs.size() != 1:
		print("PROBE_FAIL post_prepare points=%d banked=%d" % [meta.points, meta.banked_runs.size()])
		return 3
	print("PROBE_OK post_prepare")
	return 0


## 새 프로세스: 메인 메뉴 복구 뒤에도 CONFIRMED 가 남아 있고, 다시 지급하지 않고 POST 로 넘어가야 한다
func _post_verify(save: Node, meta: Node) -> int:
	var tr = load("res://scripts/ending/true_ending.gd")
	var econ := root.get_node("EconomyManager")
	meta.load_meta()
	if not save.recover_settlement():
		print("PROBE_FAIL post_verify recovery")
		return 3
	var d: Dictionary = save._peek_dict()
	if str(d.get("true_ending", "")) != tr.CONFIRMED:
		print("PROBE_FAIL post_verify CONFIRMED lost")
		return 3
	var sd = load("res://scripts/save/save_data.gd")
	sd.restore(d)
	if not tr.settle_confirmed():
		print("PROBE_FAIL post_verify settle_confirmed")
		return 3
	if meta.points != 131 or meta.banked_runs.size() != 1:
		print("PROBE_FAIL post_verify paid again points=%d banked=%d" % [meta.points, meta.banked_runs.size()])
		return 3
	if not tr.begin_post_save():
		print("PROBE_FAIL post_verify POST save")
		return 3
	if save.peek_point() != tr.POINT_POST or econ.true_phase != tr.POST:
		print("PROBE_FAIL post_verify point=%s" % save.peek_point())
		return 3
	print("PROBE_OK post_verify")
	return 0
