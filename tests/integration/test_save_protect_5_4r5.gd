# 멀티 엔딩 5-4-R5 QA-05: 정리 대상은 정상 구조이고 ID 가 정확히 일치할 때만 지운다. 손상 · 미지원 · ID 모호 후보는 보존.
# 격리 경로만 쓴다. 실사용 저장 · 메타는 건드리지 않는다.
extends TestBase

var _dir := ""


func _setup(tag: String) -> void:
	_dir = "user://save_protect_5_4r5_%s_%d/" % [tag, randi()]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_dir))
	SaveService.path = _dir + "save.dat"
	SaveService.settle_path = _dir + "settlement.cfg"
	MetaService.path = _dir + "meta.cfg"
	MetaService.points = 100
	MetaService.banked_runs = []
	MetaService.save_error = false
	MetaService.unreadable = false


func _good(run_id: int) -> Dictionary:
	var d := SaveData.capture([], "dungeon_clear", true, 0)
	d["run_id"] = run_id
	return d


## 손상 · 미지원 fixture 는 검증 없이 그대로 쓴다 (저장 경로의 검사는 거절하므로)
func _put(p: String, data: Dictionary) -> void:
	SaveService._write_text(p, SaveCodec.encode(data))


func _exists(p: String) -> bool:
	return SafeStore.exists(p)


func test_structurally_broken_candidate_with_matching_id_is_kept() -> void:
	# 본 파일: run 731 이지만 items 누락 (구조 손상). 정리 대상이 아니다
	_setup("broken")
	var broken := _good(731)
	broken.erase("items")
	_put(SaveService.path, broken)
	expect(SaveService._finish_settlement(731), "cleanup step itself completes")
	expect(_exists(SaveService.path), "structurally broken run 731 file kept")


func test_unsupported_version_candidate_with_matching_id_is_kept() -> void:
	# 본 파일: run 731 이지만 미지원 버전 6
	_setup("unsupported")
	var future := _good(731)
	future["version"] = 6
	_put(SaveService.path, future)
	expect(SaveService._finish_settlement(731), "cleanup step completes")
	expect(_exists(SaveService.path), "unsupported-version run 731 file kept")


func test_healthy_matching_candidate_is_removed() -> void:
	# 정상 구조 + 정확히 같은 ID 는 정리한다 (기존 동작 유지)
	_setup("healthy")
	_put(SaveService.path, _good(731))
	expect(SaveService._finish_settlement(731), "cleanup completes")
	expect(not _exists(SaveService.path), "healthy run 731 file removed")


func test_broken_backup_is_kept_while_healthy_main_is_removed() -> void:
	# 본 파일은 정상 731, 백업은 구조 손상 731: 본 파일만 정리하고 백업은 보존
	_setup("mixed")
	_put(SaveService.path, _good(731))
	var broken := _good(731)
	broken.erase("shelves")
	_put(SafeStore.bak_of(SaveService.path), broken)
	expect(SaveService._finish_settlement(731), "cleanup completes")
	expect(not _exists(SaveService.path), "healthy main removed")
	expect(_exists(SafeStore.bak_of(SaveService.path)), "broken backup kept")
