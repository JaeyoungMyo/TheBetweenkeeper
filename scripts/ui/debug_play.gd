# 디버그 플레이 격리 (디버그 빌드 전용). 켜지면 세이브 · 메타 파일 쓰기를 메모리로 돌리고,
# 영구 데이터 (스킬 포인트 · 환생 · 도감 · 정산 기록) 는 진입 시점 복사본을 떠 두었다가 종료 때 되돌린다.
class_name DebugPlay
extends RefCounted

static var active := false
static var save_text := ""
static var save_present := false
static var _meta_snapshot := {}

const META_VARS := ["points", "levels", "rebirths", "sp_residual", "banked_runs", "codex_items", "codex_skills", "codex_augments", "codex_scrolls", "codex_endings", "ending_fragments"]


static func can_use() -> bool:
	return OS.is_debug_build()


static func _meta() -> Node:
	return Engine.get_main_loop().root.get_node("MetaService")


## 테스트 모드로 들어간다 (이미 들어가 있으면 아무것도 하지 않는다). 최초 변경 전에 불러 둔다
static func enter() -> void:
	if active or not can_use():
		return
	var meta := _meta()
	_meta_snapshot = {}
	for v in META_VARS:
		_meta_snapshot[v] = _copy(meta.get(v))
	save_text = ""
	save_present = false
	active = true


## 테스트 모드를 끝낸다: 메모리 저장 폐기, 영구 데이터 복사본으로 되돌린다 (파일은 원래 건드리지 않았다)
static func end() -> void:
	if not active:
		return
	var meta := _meta()
	for v in META_VARS:
		meta.set(v, _meta_snapshot.get(v, meta.get(v)))
	DebugClock.exit()  # 디버그 시간 제어 (정지 · 자동 이벤트) 도 일반 값으로 되돌린다
	_meta_snapshot = {}
	save_text = ""
	save_present = false
	active = false


static func _copy(v: Variant) -> Variant:
	if v is Array or v is Dictionary:
		return v.duplicate(true)
	return v
