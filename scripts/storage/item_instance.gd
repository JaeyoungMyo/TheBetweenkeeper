# 아이템 개체 상태 (ItemInstance). FR-09 상태 (U1 범위: incoming, carried, stored)
class_name ItemInstance
extends RefCounted

enum State { INCOMING, CARRIED, STORED, SOLD, DELIVERED, TEMP }  # DELIVERED: U3 전달 공간 (판매 불가). TEMP: 임시 보관함 (바닥 수에서 뺀다)

var instance_id: int
var data: ItemData
var stage_id: int
var state: State = State.INCOMING
var world_position: Vector2 = Vector2.ZERO
var facility_id: String = ""
var slot_index: int = -1
## V2.2 낙하 사고 (쓰러짐) 태그: 0 = 없음. 사고 번호, 원래 선반 (ID), 원래 칸. 원래 선반 · 칸은 기록 · 저장만 하고 자동 복귀에는 쓰지 않는다
var incident_id := 0
var origin_facility := ""
var origin_slot := -1


func _init(id: int, item_data: ItemData, stage: int) -> void:
	instance_id = id
	data = item_data
	stage_id = stage

