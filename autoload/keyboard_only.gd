# 키보드 전용 입력 (오토로드). 게임 중에는 마우스 · 터치 입력을 모두 막는다.
# 메인 메뉴와 일시정지 메뉴가 열려 있을 때만 마우스 클릭을 허용한다 (allow_mouse)
extends Node

## 메인 메뉴 · 일시정지 메뉴가 켜고 끈다
var allow_mouse := false


func _ready() -> void:
	# 입력 액션 (skill_reset 등) 은 게임 씬에서만 등록되므로 오토로드에서 미리 등록한다
	PlayerController._ensure_actions()


func _input(event: InputEvent) -> void:
	if allow_mouse:
		return
	if event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag:
		get_viewport().set_input_as_handled()
