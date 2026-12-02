# 손에 드는 개수 (순수 로직). 기본 2 (2026-12-02 변경, 기존 1), 증강 · 스킬을 합쳐 최대 15
class_name CarryRules
extends RefCounted

const BASE_BAG := 2
const MAX_BAG := 15


static func capacity(bag: int) -> int:
	return clampi(bag, 1, MAX_BAG)
