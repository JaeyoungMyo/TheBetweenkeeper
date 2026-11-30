# 손에 드는 개수 (순수 로직). 기본 2, 가방 확장 증강으로 최대 12
class_name CarryRules
extends RefCounted

const MAX_BAG := 12


static func capacity(bag: int) -> int:
	return clampi(bag, 1, MAX_BAG)
