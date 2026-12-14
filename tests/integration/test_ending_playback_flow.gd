# 멀티 엔딩 4단계: 재생 · 새 게임 보호 · 저장 읽기 전용 확인 (END-TEST-32~36). 저장 파일은 임시 경로로 격리하고 테스트 뒤 되돌린다
extends TestBase

const DIR := "user://ending_playback_test/"
var _saved := {}


func _snap() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	_saved = {"save": SaveService.path, "choice": EconomyManager.ending_choice.duplicate(true), "final": EconomyManager.final_ending,
		"endings": MetaService.codex_endings.duplicate(), "frags": MetaService.ending_fragments.duplicate(), "path": MetaService.path}
	SaveService.path = DIR + "save.dat"
	MetaService.path = DIR + "meta.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + "save.dat"))


func _restore() -> void:
	SaveService.path = _saved["save"]
	MetaService.path = _saved["path"]
	EconomyManager.ending_choice = _saved["choice"]
	EconomyManager.final_ending = _saved["final"]
	MetaService.codex_endings = _saved["endings"]
	MetaService.ending_fragments = _saved["frags"]


func _write_raw(text: String) -> void:
	var f := FileAccess.open_encrypted_with_pass(SaveService.path, FileAccess.WRITE, SaveCodec.KEY)
	f.store_string(text)
	f.close()


func _bytes() -> PackedByteArray:
	return FileAccess.get_file_as_bytes(SaveService.path) if FileAccess.file_exists(SaveService.path) else PackedByteArray()


func test_pending_choice_is_recoverable_and_protected() -> void:
	# END-TEST-32: 정상 선택 대기 저장은 "결말 선택하기" 대상 (새 게임 보호)
	_snap()
	EconomyManager.ending_choice = {"ev": {"candidates": ["H01", "H02"], "auto_grant": [], "fragments_new": []}, "sel": ""}
	_write_raw(SaveCodec.encode(SaveData.capture([], "ending_choice", true, 0)))
	expect(SaveService.peek_choice_ready(), "valid pending choice protected")
	expect(SaveService.peek_point() == "ending_choice", "point read without restoring")
	_restore()


func test_damaged_or_unsupported_save_is_not_protected() -> void:
	# END-TEST-33: 손상 · 미지원 · 읽기 실패 저장은 보호 대상이 아니다 (기존 정책 유지) 그리고 파일을 건드리지 않는다
	_snap()
	_write_raw("this is not a save")
	var before := _bytes()
	expect(not SaveService.peek_choice_ready(), "garbage save not protected")
	expect(_bytes() == before, "garbage file left byte-identical")
	var d := SaveData.capture([], "ending_choice", true, 0)
	d["version"] = SaveData.VERSION + 99
	_write_raw(SaveCodec.encode(d))
	expect(not SaveService.peek_choice_ready(), "future-version save not protected")
	_restore()


func test_peek_does_not_overwrite_runtime_state() -> void:
	# END-TEST-34: 메뉴 판정 (peek) 은 런타임 상태를 바꾸지 않는다 (load_save 로 덮어쓰지 않는다)
	_snap()
	EconomyManager.ending_choice = {"ev": {"candidates": ["H01", "H02"], "auto_grant": [], "fragments_new": []}, "sel": ""}
	_write_raw(SaveCodec.encode(SaveData.capture([], "ending_choice", true, 0)))
	EconomyManager.ending_choice = {"ev": {"candidates": ["H03", "H04"]}, "sel": "H03"}
	SaveService.peek_choice_ready()
	SaveService.peek_point()
	expect(EconomyManager.ending_choice["sel"] == "H03", "runtime choice untouched by peek")
	_restore()


func test_replay_changes_no_meta_or_save() -> void:
	# END-TEST-35: 다시 보기 요청과 조회는 영구 기록 · 판 저장을 바꾸지 않는다
	_snap()
	MetaService.codex_endings = ["G00", "N00", "H01", "T00"]
	MetaService.ending_fragments = ["F01"]
	_write_raw(SaveCodec.encode(SaveData.capture([], "ending_choice", true, 0)))
	var before_bytes := _bytes()
	var before_summary := EndingCodex.summary(MetaService.codex_endings, MetaService.ending_fragments)
	var before_endings := MetaService.codex_endings.duplicate()
	EndingPlayback.request_replay("H01", false, 2)
	EndingPlayback.take_request()
	EndingPlayback.return_to = {}
	expect(_bytes() == before_bytes, "save file unchanged by replay")
	expect(MetaService.codex_endings == before_endings, "codex unchanged by replay")
	expect(EndingCodex.summary(MetaService.codex_endings, MetaService.ending_fragments) == before_summary, "summary unchanged (no extra count for special)")
	_restore()


func test_replay_refused_for_unowned_and_t00() -> void:
	# END-TEST-36: 미보유 · T00 은 재생 요청이 되지 않는다 (버튼이 있어도 조건 불충족이면 거절)
	expect(not EndingPlayback.can_view("G00", [], false), "unowned G00 refused")
	expect(not EndingPlayback.can_view("T00", ["T00"], false), "T00 refused even if owned")
	expect(not EndingPlayback.can_view("N00", ["N00"], true), "N00 special refused without T00")
