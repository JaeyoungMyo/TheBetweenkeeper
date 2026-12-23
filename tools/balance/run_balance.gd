# 밸런스 시뮬레이션 실행기. 사용법은 tools/balance/README.md
#   PERSONA=regular CAMPAIGNS=5 godot --headless --path . -s res://tools/balance/run_balance.gd
# 격리 (BAL-01-02): 시뮬레이션이 쓰는 모든 파일은 user://sim_balance_<태그>_ 접두사를 쓴다 (메타 · 판 저장 · 정산 · 설정).
#   태그는 실행마다 새로 만든다 (PID + 암호 난수). 게임 RNG 와 섞이지 않는다 (Crypto 만 쓴다).
#   정상 종료 때는 자기 태그 파일만 지운다. 시작 때 다른 실행의 파일은 절대 지우지 않는다 (R03).
#   강제 종료 잔여물은 시작 때 목록과 용량만 안내하고 보존한다. 수동 정리는 README 절차 (모든 시뮬레이터 종료 후).
#   실행 전후 사용자 디렉터리 (접두사가 없는 일반 파일 전부) 의 해시를 비교해, 하나라도 바뀌면 실패한다 (exit 3).
#   실제 저장은 읽지도 복구하지도 않는다.
extends SceneTree

const PREFIX := "sim_balance_"
const TAG_TRIES := 10


func _initialize() -> void:
	_run.call_deferred()


func _env(key: String, fallback: String) -> String:
	var v := OS.get_environment(key)
	return v if v != "" else fallback


## 사용자 디렉터리의 일반 파일 (접두사 제외) 의 이름 → 해시. 하위 폴더 (logs 등) 는 엔진이 쓰므로 뺀다
func _snapshot() -> Dictionary:
	var out := {}
	var dir := DirAccess.open("user://")
	if dir == null:
		return out
	dir.list_dir_begin()
	var name := dir.get_next()
	while name != "":
		if not dir.current_is_dir() and not name.begins_with(PREFIX):
			out[name] = FileAccess.get_md5("user://" + name)
		name = dir.get_next()
	dir.list_dir_end()
	return out


## 접두사 파일 이름 목록 (하위 폴더 제외). 정리하지 않는다
func _residue_names() -> Array:
	var out: Array = []
	var dir := DirAccess.open("user://")
	if dir == null:
		return out
	dir.list_dir_begin()
	var name := dir.get_next()
	while name != "":
		if not dir.current_is_dir() and name.begins_with(PREFIX):
			out.append(name)
		name = dir.get_next()
	dir.list_dir_end()
	out.sort()
	return out


## 자기 태그 파일만 지운다 (정상 종료 때만 쓴다)
func _clean_own(tag: String) -> int:
	var dir := DirAccess.open("user://")
	if dir == null:
		return 0
	var n := 0
	for f in _residue_names():
		if f.begins_with(PREFIX + tag + "_") and dir.remove(f) == OK:
			n += 1
	return n


## 실행 태그: PID + 암호 난수 (16바이트). 게임 RNG 를 건드리지 않는다
func _new_tag() -> String:
	return "%d_%s" % [OS.get_process_id(), Crypto.new().generate_random_bytes(16).hex_encode()]


## 같은 태그의 파일이 하나라도 있으면 다른 태그를 만든다 (기존 파일은 덮어쓰지 않는다)
func _claim_tag() -> String:
	var existing := _residue_names()
	for _i in TAG_TRIES:
		var t := _new_tag()
		var taken := false
		for f in existing:
			if f.begins_with(PREFIX + t + "_"):
				taken = true
				break
		if not taken:
			return t
	return ""


func _run() -> void:
	var persona_id := _env("PERSONA", "regular")
	var campaigns := int(_env("CAMPAIGNS", "5"))
	var seed_base := int(_env("SEED", "20261600"))
	var out_path := _env("OUT", "")
	var personas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/balance/personas.json"))
	if not personas.has(persona_id):
		printerr("PERSONA 는 beginner · regular · master 중 하나")
		quit(1)
		return
	var before := _snapshot()
	# 잔여물 안내 (삭제하지 않는다)
	var stale := _residue_names()
	if not stale.is_empty():
		var total := 0
		for f in stale:
			total += FileAccess.get_file_as_bytes("user://" + f).size()
		print("잔여 시뮬레이션 파일 %d개, 합계 %d 바이트 (보존, 삭제하지 않음): %s" % [stale.size(), total, ", ".join(PackedStringArray(stale))])
	var tag := _claim_tag()
	if tag == "":
		printerr("태그 충돌: 새 태그를 만들지 못했다 (기존 파일은 건드리지 않음)")
		quit(5)
		return
	var meta_path := "user://%s%s_meta_%s.cfg" % [PREFIX, tag, persona_id]
	var save_path := "user://%s%s_save.dat" % [PREFIX, tag]
	var settle_path := "user://%s%s_settlement.cfg" % [PREFIX, tag]
	var settings_path := "user://%s%s_settings.cfg" % [PREFIX, tag]
	root.get_node("MetaService").path = meta_path
	root.get_node("SaveService").path = save_path
	root.get_node("SaveService").settle_path = settle_path
	root.get_node("SaveService").settings_path = settings_path
	root.get_node("SettingsService").path = settings_path
	# 리디렉션 확인: 하나라도 접두사를 벗어나면 실행하지 않는다
	var targets := [root.get_node("MetaService").path, root.get_node("SaveService").path, root.get_node("SaveService").settle_path, root.get_node("SaveService").settings_path, root.get_node("SettingsService").path]
	for t in targets:
		if not String(t).begins_with("user://%s%s_" % [PREFIX, tag]):
			printerr("격리 실패: 저장 경로가 이 실행 전용이 아니다: %s" % t)
			quit(4)
			return
	var sim: Node = load("res://tools/balance/balance_sim.gd").new()
	sim.setup(personas[persona_id])
	# AUGMENTS: 비우면 게임 회차대로 얻는다. none = 고르지 않음, ID 목록 (M02,C05) = 판 시작 때 강제 부여 (검증용, 플레이 예측 아님)
	var augments := _env("AUGMENTS", "")
	if augments != "":
		sim.aug_mode = "none" if augments == "none" else "forced"
		sim.forced = [] if augments == "none" else Array(augments.split(","))
	var results: Array = []
	for c in range(1, campaigns + 1):
		sim.mode = _env("MODE", "first")
		var r: Dictionary = sim.run_campaign(seed_base + c)
		results.append(r)
		print("캠페인 %d: %s, 판 %d, 환생 %d, %.2f h" % [c, "클리어" if r["cleared"] else "실패", r["runs"], r["rebirths"], r["hours"]])
	var text: String = sim.report(results, seed_base)
	print(text)
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		f.store_string(text + "\n")
		f.close()
	# TRACE: 판별 기록 (도달 던전 · 시간 · 적립 SP · 스킬 레벨) 을 JSON 으로 남긴다. 결과에는 영향 없음
	var trace_path := _env("TRACE", "")
	if trace_path != "":
		var tf := FileAccess.open(trace_path, FileAccess.WRITE)
		tf.store_string(JSON.stringify({"persona": persona_id, "seed": seed_base, "campaigns": results}))
		tf.close()
	var removed := _clean_own(tag)
	sim.free()
	# 실제 사용자 파일이 하나라도 바뀌었으면 실패 (격리 위반)
	var after := _snapshot()
	var changed := []
	for k in before.keys():
		if not after.has(k) or after[k] != before[k]:
			changed.append(k)
	for k in after.keys():
		if not before.has(k):
			changed.append(k)
	if not changed.is_empty():
		printerr("격리 위반: 실제 사용자 파일 변화 %s" % str(changed))
		quit(3)
		return
	print("격리 확인: 실제 사용자 파일 %d개 변화 없음, 자기 태그 %s 파일 %d개 정리, 다른 실행 파일 보존" % [before.size(), tag, removed])
	quit(0)
