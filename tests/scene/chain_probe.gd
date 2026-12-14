# 5-4-R1b 실제 scene 전환 체인 probe 실행기 (END-TEST-70). 본문은 autoload 를 쓰므로 런타임에 적재한다.
# 실행: godot --headless --path . -s res://tests/scene/chain_probe.gd
extends SceneTree


# 본문 객체를 멤버로 잡아 둔다 (지역 변수면 _initialize 가 끝날 때 코루틴이 사라진다)
var _body


func _initialize() -> void:
	_body = load("res://tests/scene/chain_probe_body.gd").new()
	_body.run(self)
