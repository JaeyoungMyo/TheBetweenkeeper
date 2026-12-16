# 메이플스토리체 원본 외부 로딩 (FONT-02-R05, 대표 승인 2026-12-16 "제품 적용").
# 원본 TTF 두 개는 저장소에 없고, 배포 시 실행 파일 옆 fonts/Maplestory/ 에 바이트 그대로 둔다.
# 에디터 실행은 프로젝트 옆 같은 폴더를 본다. 원본이 없으면 조용히 넘기지 않고 화면에 안내를 띄운다.
extends Node

const FONT_DIR := "fonts/Maplestory"
const BOLD_FILE := "Maplestory Bold.ttf"
const LIGHT_FILE := "Maplestory Light.ttf"
const NOTICE_LAYER := 120

var bold: FontFile
var light: FontFile
var missing: Array[String] = []


func _ready() -> void:
	if load_fonts(font_base_dir()):
		ThemeDB.get_default_theme().default_font = bold
	else:
		push_error("메이플스토리 서체 원본 누락: %s" % ", ".join(missing))
		_show_notice()


# 실행 파일 기준 폴더 (에디터에서는 프로젝트 폴더)
static func font_base_dir() -> String:
	if OS.has_feature("editor"):
		return ProjectSettings.globalize_path("res://").path_join(FONT_DIR)
	return OS.get_executable_path().get_base_dir().path_join(FONT_DIR)


# 두 원본을 읽는다. 하나라도 없거나 열 수 없으면 false 를 돌려주고 missing 에 이름을 남긴다.
func load_fonts(dir: String) -> bool:
	missing.clear()
	bold = _load_one(dir.path_join(BOLD_FILE), BOLD_FILE)
	light = _load_one(dir.path_join(LIGHT_FILE), LIGHT_FILE)
	return missing.is_empty()


func _load_one(path: String, file_name: String) -> FontFile:
	if not FileAccess.file_exists(path):
		missing.append(file_name)
		return null
	var font := FontFile.new()
	if font.load_dynamic_font(path) != OK:
		missing.append(file_name)
		return null
	return font


## FONT-07-03: 본문용 Light 를 노드에 건다. Light 원본이 없으면 아무것도 하지 않는다 (Bold 유지).
func use_light(control: Control, override_name := "font") -> void:
	if light != null:
		control.add_theme_font_override(override_name, light)


func _show_notice() -> void:
	var layer := CanvasLayer.new()
	layer.layer = NOTICE_LAYER
	add_child(layer)
	var label := Label.new()
	label.text = "서체 원본 누락 (%s). 기본 글꼴로 표시 중입니다." % ", ".join(missing)
	label.add_theme_color_override("font_color", Color(1, 0.45, 0.4))
	label.add_theme_font_size_override("font_size", 14)
	label.position = Vector2(8, 4)
	layer.add_child(label)
