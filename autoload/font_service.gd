# 메이플스토리체 원본 로딩 (FONT-07-04-R01).
# 원본 TTF 두 개와 저작권 고지는 저장소 res://assets/fonts/Maplestory/ 에 바이트 그대로 들어 있다.
# 에디터, tools/run_game, 배포 빌드 모두 res:// 에서 읽는다 (시스템 폰트 설치 불필요).
# 배포 빌드에서는 export 프리셋이 이 폴더를 pck 에 동봉한다. 실행 파일 옆 폴더는 보조 경로로만 본다.
# 원본이 없으면 조용히 넘기지 않고 화면에 안내를 띄운다.
extends Node

const FONT_DIR := "assets/fonts/Maplestory"
const PROJECT_FONT_PATH := "res://assets/fonts/Maplestory"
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


# 원본을 찾는 기본 폴더: 프로젝트 (res://) 안. 에디터·run_game·배포 빌드 모두 같은 경로
static func font_base_dir() -> String:
	return PROJECT_FONT_PATH


# 두 원본을 읽는다. 하나라도 없거나 열 수 없으면 false 를 돌려주고 missing 에 이름을 남긴다.
func load_fonts(dir: String) -> bool:
	missing.clear()
	bold = _load_one(dir.path_join(BOLD_FILE), BOLD_FILE)
	light = _load_one(dir.path_join(LIGHT_FILE), LIGHT_FILE)
	return missing.is_empty()


# 배포 빌드에서는 원본 TTF 가 바이트 그대로 pck 에 들어가지 않는다 (임포트된 .fontdata 로만 남는다).
# 그래서 원본 바이트 읽기가 실패하면 같은 res:// 경로를 임포트 리소스로 한 번 더 읽는다 (FONT-QA-PC03-Q05).
func _load_one(path: String, file_name: String) -> FontFile:
	var bytes := FileAccess.get_file_as_bytes(path)
	if not bytes.is_empty():
		var font := FontFile.new()
		font.data = bytes
		return font
	if ResourceLoader.exists(path):
		var res := ResourceLoader.load(path)
		if res is FontFile:
			return res
	missing.append(file_name)
	return null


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
