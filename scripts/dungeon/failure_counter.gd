# 쓰러짐 횟수 (U3 BR-U3-16, 17). 게임오버와 무관하다 (게임오버는 바닥 아이템 기준만, 기획서 8.4)
class_name FailureCounter
extends RefCounted

var count := 0


## 쓰러짐 1회 추가
func add_failure() -> void:
	count += 1


func reset() -> void:
	count = 0
