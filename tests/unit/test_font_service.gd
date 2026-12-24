# 메이플스토리 서체 원본 로딩 (FONT-02-R05): 원본이 없으면 누락으로 기록하고 기본 글꼴을 바꾸지 않는다
extends TestBase

const SCRIPT := "res://autoload/font_service.gd"


func _service():
	return load(SCRIPT).new()


func test_missing_directory_reports_both_originals() -> void:
	var s = _service()
	var ok: bool = s.load_fonts("res://assets/fonts/__no_such_dir__")
	expect(not ok, "missing originals must fail the load")
	expect(s.missing.size() == 2, "both originals reported missing")
	expect(s.missing.has("Maplestory Bold.ttf") and s.missing.has("Maplestory Light.ttf"), "missing names are the original file names")
	expect(s.bold == null and s.light == null, "no font object is kept when missing")
	s.free()


func test_font_directory_path_is_under_fonts_folder() -> void:
	var s = _service()
	expect(s.FONT_DIR == "assets/fonts/Maplestory", "font folder is assets/fonts/Maplestory")
	expect(s.font_base_dir().ends_with("assets/fonts/Maplestory"), "base dir ends with the font folder")
	s.free()


func test_bundled_originals_load_from_project() -> void:
	var s = _service()
	var ok: bool = s.load_fonts("res://assets/fonts/Maplestory")
	expect(ok, "bundled originals load from res://assets/fonts/Maplestory")
	expect(s.bold != null and s.light != null, "both bundled fonts are available")
	expect(s.missing.is_empty(), "no missing originals when bundled")
	s.free()
