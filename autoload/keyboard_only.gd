# 오토로드: 입력 액션 등록만 한다. 마우스 입력은 막지 않는다 (게임 중에도 마우스로 메뉴 · 버튼을 누를 수 있다).
# 캐릭터 이동은 키보드 (WASD) 로만 움직이므로 마우스 클릭은 캐릭터를 움직이지 않는다.
extends Node


func _ready() -> void:
	# 입력 액션 (pause 등) 은 게임 씬에서만 등록되므로 오토로드에서 미리 등록한다
	PlayerController._ensure_actions()
