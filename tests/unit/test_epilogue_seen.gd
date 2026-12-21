# EPILOGUE-01-P03-R01: 에필로그 감상 기록 (meta.cfg epilogue_seen) · 최초 자동 재생 판정 · 저장 실패 (임시 폴더만 사용)
extends TestBase

var _dir := ""


func _setup_meta(tag: String) -> void:
	_dir = "user://epilogue_seen_%s_%d/" % [tag, randi()]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_dir))
	MetaService.path = _dir + "meta.cfg"
	MetaService.unreadable = false
	MetaService.save_error = false
	MetaService.codex_endings = []


func test_autoplay_only_when_t00_owned_and_unseen() -> void:
	# R01/R05: 최초 T00 종료 (미감상) 만 자동 재생. 감상했거나 T00 이 없으면 재생하지 않는다
	expect(EndingPlayback.epilogue_autoplay(["T00"], false), "T00 owned and unseen autoplays")
	expect(not EndingPlayback.epilogue_autoplay(["T00"], true), "seen: no autoplay on re-clear")
	expect(not EndingPlayback.epilogue_autoplay(["N00", "H01"], false), "no T00: no autoplay")
	expect(not EndingPlayback.epilogue_autoplay([], false), "empty codex: no autoplay")


func test_seen_flag_round_trips_through_meta_save() -> void:
	# R01/R06: 감상 완료 저장 후 재로드하면 유지된다
	_setup_meta("rt")
	MetaService.codex_endings = ["T00"]
	MetaService.epilogue_seen = true
	expect(MetaService.save_meta(), "meta saved")
	MetaService.epilogue_seen = false
	MetaService.codex_endings = []
	MetaService.load_meta()
	expect(MetaService.epilogue_seen, "seen flag survives reload")
	expect("T00" in MetaService.codex_endings, "T00 unlock survives reload")


func test_old_meta_without_key_defaults_to_unseen_and_keeps_unlock() -> void:
	# R06: 옛 메타 파일 (epilogue_seen 키 없음) → 미감상 false, T00 해금은 그대로
	_setup_meta("old")
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "points", 5)
	cfg.set_value("meta", "codex_endings", ["T00", "N00"])
	expect(cfg.save(MetaService.path) == OK, "old-style meta written")
	MetaService.epilogue_seen = true
	MetaService.load_meta()
	expect(not MetaService.epilogue_seen, "missing key defaults to unseen")
	expect("T00" in MetaService.codex_endings, "existing T00 unlock preserved")
	expect(EndingPlayback.epilogue_autoplay(MetaService.codex_endings, MetaService.epilogue_seen), "old T00 save autoplays once")


func test_failed_meta_save_is_not_reported_as_success() -> void:
	# R04: 저장 실패는 성공으로 보지 않는다 (재시도 가능한 상태로 남는다)
	_setup_meta("fail")
	MetaService.unreadable = true
	MetaService.epilogue_seen = true
	expect(not MetaService.save_meta(), "failed save returns false")
	expect(MetaService.save_error, "save_error set so the caller can retry")
