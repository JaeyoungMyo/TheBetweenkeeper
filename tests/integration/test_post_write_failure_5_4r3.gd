# 멀티 엔딩 5-4-R3 QA-06: 지급 후 POST 쓰기가 실패해도 지급은 한 번만 되고, 재시도 때 POST 가 저장된다.
# 쓰기 실패는 존재하지 않는 폴더를 저장 경로로 둬서 실제 저장 호출이 실패하게 만든다. 격리 경로만 쓴다.
extends TestBase

const DIR := "user://post_write_fail_5_4r3/"


func test_post_write_failure_keeps_one_payment_and_retry_saves_post() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var keep_path := SaveService.path
	var keep_settle := SaveService.settle_path
	var keep_meta := MetaService.path
	var keep_codex: Array = MetaService.codex_endings.duplicate()
	var keep_run := EconomyManager.run_id
	var keep_sp := EconomyManager.run_sp
	var keep_phase := EconomyManager.true_phase
	var keep_plan: Dictionary = EconomyManager.true_plan.duplicate(true)
	SaveService.path = DIR + "save.dat"
	SaveService.settle_path = DIR + "settlement.cfg"
	MetaService.path = DIR + "meta.cfg"
	for f in ["save.dat", "settlement.cfg", "meta.cfg"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + f))
	MetaService.points = 100
	MetaService.rebirths = 0
	MetaService.banked_runs = []
	MetaService.save_error = false
	MetaService.codex_endings = ["N00", "H01", "H02", "H03", "H04", "H05"]
	EconomyManager.run_id = 456
	EconomyManager.run_sp = 31
	EconomyManager.true_plan = TrueEnding.build_plan(456, 31, 0, [])
	EconomyManager.true_phase = TrueEnding.CONFIRMED
	expect(SaveService.save_point(TrueEnding.POINT_CONFIRMED), "CONFIRMED saved before settlement")
	expect(TrueEnding.settle_confirmed(), "settlement pays once")
	expect(MetaService.points == 131, "paid 131 (got %d)" % MetaService.points)

	var good := SaveService.path
	SaveService.path = DIR + "missing_dir/save.dat"  # POST 쓰기 실패 주입
	expect(not TrueEnding.begin_post_save(), "POST write failure is reported")
	expect(EconomyManager.true_phase == TrueEnding.CONFIRMED, "phase stays CONFIRMED after POST failure")
	expect(MetaService.points == 131 and MetaService.banked_runs.size() == 1, "failure does not pay again")

	SaveService.path = good
	expect(TrueEnding.settle_confirmed(), "retry of settlement reports done without paying")
	expect(MetaService.points == 131, "retry never pays again (got %d)" % MetaService.points)
	expect(TrueEnding.begin_post_save(), "retry saves POST")
	expect(SaveService.peek_point() == TrueEnding.POINT_POST, "POST persisted")

	SaveService.path = keep_path
	SaveService.settle_path = keep_settle
	MetaService.path = keep_meta
	MetaService.codex_endings = keep_codex
	EconomyManager.run_id = keep_run
	EconomyManager.run_sp = keep_sp
	EconomyManager.true_phase = keep_phase
	EconomyManager.true_plan = keep_plan
