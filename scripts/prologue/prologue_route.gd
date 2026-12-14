# 최초 새 게임 판정과 경로 (P-04). 판정은 새 게임 초기화 전에 한다.
# 기존 진행 · 튜토리얼 완료 · 도감 · 포인트 흔적이 하나라도 있으면 기존 사용자: 프롤로그 · 튜토리얼 자동 진입을 모두 생략한다.
# 키가 없다는 사실만으로는 신규로 보지 않는다 (흔적은 기존 저장 신호를 그대로 쓴다).
extends RefCounted

const HOST_SCENE := "res://scenes/prologue/prologue_host.tscn"
const TUTORIAL_SCENE := "res://scenes/storage/tutorial_storage.tscn"
const GAME_SCENE := "res://scenes/game/game.tscn"


## 기존 이용 흔적을 읽는다 (새 게임 초기화 전에 호출해야 한다: 초기화 뒤에는 판 저장 흔적이 사라진다)
static func read_trace() -> Dictionary:
	var meta = Engine.get_main_loop().root.get_node("MetaService")
	var settle: String = str(SaveService.settlement_state().get("state", "none"))
	return {
		"save": SaveService.has_save(),
		"settlement": settle != "none",
		"tutorial": SaveService.tutorial_done_saved(),
		"meta": int(meta.points) > 0 or int(meta.rebirths) > 0 \
			or not meta.codex_items.is_empty() or not meta.codex_skills.is_empty() \
			or not meta.codex_augments.is_empty() or not meta.codex_scrolls.is_empty(),
		"seen": SaveService.prologue_seen_saved(),
	}


## 순수 판정. first: 기존 흔적이 없는 최초 새 게임 (튜토리얼 자동 진입 대상).
## prologue: first 이면서 프롤로그를 아직 본 적이 없음
static func judge(trace: Dictionary) -> Dictionary:
	for key in ["save", "settlement", "tutorial", "meta"]:
		if bool(trace.get(key, false)):
			return {"first": false, "prologue": false, "reason": key}
	var seen := bool(trace.get("seen", false))
	return {"first": true, "prologue": not seen, "reason": "seen" if seen else "none"}
