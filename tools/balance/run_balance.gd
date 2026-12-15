# 밸런스 시뮬레이션 실행기. 사용법은 tools/balance/README.md
#   PERSONA=regular CAMPAIGNS=5 godot --headless --path . -s res://tools/balance/run_balance.gd
# 격리 (BAL-01-02): 시뮬레이션이 쓰는 모든 파일은 user://sim_balance_ 접두사를 쓴다 (메타 · 판 저장 · 정산 · 설정).
#   판 저장 (본 파일 · .bak · .tmp · .old · .corrupt · .unsupported · 작업 슬롯) 과 정산 저널도 전부 이 접두사로 옮긴다.
#   실행 전후 사용자 디렉터리 (접두사가 없는 파일 전부) 의 해시를 비교해, 하나라도 바뀌면 실패한다 (exit 3).
#   시작과 끝에 접두사 파일을 모두 지운다. 실제 저장은 읽지도 복구하지도 않는다.
extends SceneTree

const PREFIX := "sim_balance_"
## 시작 때 정리하는 잔여물의 최소 나이 (초). 이보다 새 파일은 다른 실행일 수 있어 건드리지 않는다
const STALE_SEC := 3600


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


## 접두사 파일을 지운다. only_tag 가 있으면 그 태그 파일만, 없으면 수정 시각이 STALE_SEC 보다 오래된 것만 지운다
## (다른 실행이 지금 쓰고 있는 파일은 건드리지 않는다: R-2)
func _clean_sim_files(only_tag := "") -> int:
	var dir := DirAccess.open("user://")
	if dir == null:
		return 0
	var n := 0
	dir.list_dir_begin()
	var name := dir.get_next()
	var names: Array = []
	var now := int(Time.get_unix_time_from_system())
	while name != "":
		if not dir.current_is_dir() and name.begins_with(PREFIX):
			if only_tag != "":
				if name.begins_with(PREFIX + only_tag + "_"):
					names.append(name)
			elif now - FileAccess.get_modified_time("user://" + name) > STALE_SEC:
				names.append(name)
		name = dir.get_next()
	dir.list_dir_end()
	for f in names:
		if dir.remove(f) == OK:
			n += 1
	return n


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
	_clean_sim_files()
	# 실행마다 고유 태그: 동시에 돌아도 파일이 섞이지 않는다 (sim_balance_<태그>_<이름>)
	randomize()
	var tag := "%d%05d" % [int(Time.get_unix_time_from_system()), randi() % 100000]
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
		if not String(t).begins_with("user://" + PREFIX):
			printerr("격리 실패: 저장 경로가 시뮬레이션 전용이 아니다: %s" % t)
			quit(4)
			return
	var sim: Node = load("res://tools/balance/balance_sim.gd").new()
	sim.setup(personas[persona_id])
	var results: Array = []
	for c in range(1, campaigns + 1):
		var r: Dictionary = sim.run_campaign(seed_base + c)
		results.append(r)
		print("캠페인 %d: %s, 판 %d, 환생 %d, %.2f h" % [c, "클리어" if r["cleared"] else "실패", r["runs"], r["rebirths"], r["hours"]])
	var text: String = sim.report(results, seed_base)
	print(text)
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		f.store_string(text + "\n")
		f.close()
	var removed := _clean_sim_files(tag)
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
	print("격리 확인: 실제 사용자 파일 %d개 변화 없음, 시뮬레이션 전용 파일 %d개 정리" % [before.size(), removed])
	quit(0)
