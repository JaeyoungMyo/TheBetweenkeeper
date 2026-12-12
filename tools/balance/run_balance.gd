# 밸런스 시뮬레이션 실행기. 사용법은 tools/balance/README.md
#   PERSONA=regular CAMPAIGNS=5 godot --headless --path . -s res://tools/balance/run_balance.gd
# 실제 저장 (user://save.dat · meta.cfg · settings.cfg) 은 건드리지 않는다: 메타는 시뮬레이션 전용 파일을 쓰고,
# 던전 완료 때 쓰이는 save.dat 은 실행 전 내용으로 되돌린다
extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _env(key: String, fallback: String) -> String:
	var v := OS.get_environment(key)
	return v if v != "" else fallback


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
	var save_path := ProjectSettings.globalize_path("user://save.dat")
	var save_backup: PackedByteArray = FileAccess.get_file_as_bytes(save_path) if FileAccess.file_exists(save_path) else PackedByteArray()
	var had_save := FileAccess.file_exists(save_path)
	root.get_node("MetaService").path = "user://sim_balance_meta_%s.cfg" % persona_id
	root.get_node("SaveService").settings_path = "user://sim_balance_settings.cfg"
	root.get_node("SettingsService").path = "user://sim_balance_settings.cfg"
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
	# 정리: 시뮬레이션 전용 파일을 지우고 save.dat 을 되돌린다
	for p in ["user://sim_balance_meta_%s.cfg" % persona_id, "user://sim_balance_settings.cfg"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	if had_save:
		var f2 := FileAccess.open(save_path, FileAccess.WRITE)
		f2.store_buffer(save_backup)
		f2.close()
	elif FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	sim.free()
	quit(0)
