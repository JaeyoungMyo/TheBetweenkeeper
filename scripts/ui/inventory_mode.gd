# E 창 모드 판정 (순수 로직). INV-11: 전달구역 위면 전달 모드, 선반 바로 앞이면 선반 모드, 아니면 보자기 모드
class_name InventoryMode
extends RefCounted

enum Mode { BAG, SHELF, ZONE }


static func pick(at_shelf: bool, on_zone: bool) -> Mode:
	# 두 판정 범위는 겹치지 않게 잡는다. 혹시 겹치면 서 있는 자리 (전달구역) 를 먼저 본다
	if on_zone:
		return Mode.ZONE
	if at_shelf:
		return Mode.SHELF
	return Mode.BAG


## 이동 잠금 (INV-12, 14): 보자기 모드만 움직일 수 있다
static func locks_player(mode: Mode) -> bool:
	return mode != Mode.BAG
