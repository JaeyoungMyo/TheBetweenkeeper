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
	var code := 2
	match args[0]:
		"tmp_prepare":
			code = _tmp_prepare(save)
		"tmp_verify":
			code = _tmp_verify(save)
		_:
			print("PROBE_FAIL unknown mode")
	quit(code)


func _run_dict(marker: String) -> Dictionary:
	return {"version": 5, "point": "dungeon_clear", "dungeon_no": 1, "failures": 0, "augments": [], "bag_size": 2, "tutorial_done": true, "village_visits": 0, "items": [], "shelves": [], "run_sp": 0, "run_rebirth": 0, "marker": marker}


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
