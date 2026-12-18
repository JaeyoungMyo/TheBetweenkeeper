# F1 디버그 메뉴 전역 관리자 (autoload). 개발 빌드에서만 메뉴를 하나 만들고, 모든 장면에서 같은 F1 메뉴를 쓴다.
# 장면이 바뀔 때마다 현재 장면을 메뉴에 알린다 (창고 · 던전이면 기능을 쓰고, 아니면 안내만 한다).
# 출시 빌드에서는 메뉴 · 입력 · 처리 모두 만들지 않는다 (직접 호출도 여기서 막힌다).
extends Node

var menu: DebugMenu
var _scene: Node


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not OS.is_debug_build():
		set_process(false)
		return
	menu = DebugMenu.new()
	menu.name = "DebugMenu"
	add_child(menu)


func _process(_delta: float) -> void:
	var scene := get_tree().current_scene
	if scene != _scene:
		_scene = scene
		if menu != null:
			menu.on_scene_changed(scene)
