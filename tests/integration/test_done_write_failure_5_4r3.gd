# 멀티 엔딩 5-4-R3 QA-06: 후반부 완료 저장 (true_done) 이 실패하면 POST 를 유지하고 재시도한다. 격리 경로만 쓴다.
extends TestBase

const DIR := "user://done_write_fail_5_4r3/"


func test_done_save_failure_keeps_post_and_retry_completes() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var keep_path := SaveService.path
	var keep_phase := EconomyManager.true_phase
	var keep_plan: Dictionary = EconomyManager.true_plan.duplicate(true)
	SaveService.path = DIR + "save.dat"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + "save.dat"))
	EconomyManager.true_phase = TrueEnding.POST
	EconomyManager.true_plan = {}
	var good := SaveService.path
	SaveService.path = DIR + "missing_dir/save.dat"  # 완료 저장 실패 주입
	expect(not TrueEnding.finish_done_save(), "done save failure is reported")
	expect(EconomyManager.true_phase == TrueEnding.POST, "phase returns to POST after failure")
	SaveService.path = good
	expect(TrueEnding.finish_done_save(), "retry of done save succeeds")
	expect(EconomyManager.true_phase == TrueEnding.NONE, "phase NONE after done save")
	expect(SaveService.peek_point() == TrueEnding.POINT_DONE, "done point persisted (main menu hides continue)")
	SaveService.path = keep_path
	EconomyManager.true_phase = keep_phase
	EconomyManager.true_plan = keep_plan
