# 키보드 전용 입력 (오토로드). 게임 중에는 마우스 · 터치 입력을 모두 막는다.
# 메인 메뉴 · 일시정지 메뉴 (allow_mouse) 와 E 창 (inventory_open) 이 열려 있을 때만 마우스를 허용한다
extends Node

## 메인 메뉴 · 일시정지 메뉴가 켜고 끈다
var allow_mouse := false
## E 창 (보자기 창) 이 열려 있는 동안 켠다 (INV-16). 메뉴의 allow_mouse 와 따로 둔다
var inventory_open := false


func _ready() -> void:
	# 입력 액션 (pause 등) 은 게임 씬에서만 등록되므로 오토로드에서 미리 등록한다
	PlayerController._ensure_actions()


func _input(event: InputEvent) -> void:
	if allow_mouse or inventory_open:
		return
	if event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag:
		get_viewport().set_input_as_handled()
