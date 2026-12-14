# 5-4-R1b 실제 scene 전환 체인 probe 실행기 (END-TEST-70). 본문은 autoload 를 쓰므로 런타임에 적재한다.
# 실행: godot --headless --path . -s res://tests/scene/chain_probe.gd
extends SceneTree


func _initialize() -> void:
	var body = load("res://tests/scene/chain_probe_body.gd").new()
	body.run(self)
