# 새 게임 진입 판정과 경로 (P-04, TUT-PLAY-01-02-R02 T09). 판정은 새 게임 초기화 전에 한다.
# 기존 진행 · 도감 · 포인트 흔적이 하나라도 있으면 기존 사용자: 프롤로그 · 튜토리얼 자동 진입을 모두 생략한다.
# 튜토리얼 완료 기록 · 프롤로그 시청 기록은 서로 독립이다 (확정 정책 표):
#   시청 없음 · 튜토리얼 없음 → 프롤로그 → 튜토리얼 → 던전 1
#   시청 없음 · 튜토리얼 있음 → 프롤로그 → 던전 1
#   시청 있음 · 튜토리얼 없음 → 튜토리얼 → 던전 1
#   시청 있음 · 튜토리얼 있음 → 던전 1 직행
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


## 순수 판정. first: 기존 진행 흔적이 없는 새 게임.
## prologue: 프롤로그를 아직 본 적이 없음 (튜토리얼 완료와 무관)
## tutorial: 튜토리얼 완료 기록이 없어 튜토리얼 자동 진입 대상
static func judge(trace: Dictionary) -> Dictionary:
	for key in ["save", "settlement", "meta"]:
		if bool(trace.get(key, false)):
			return {"first": false, "prologue": false, "tutorial": false, "reason": key}
	var seen := bool(trace.get("seen", false))
	var tutorial_done := bool(trace.get("tutorial", false))
	return {"first": true, "prologue": not seen, "tutorial": not tutorial_done, "reason": "new"}


## 프롤로그 종료 (완료 · 스킵) 뒤 다음 씬. 튜토리얼 완료 기록이 있으면 던전 1 (새 게임 경로) 로 바로 간다
static func after_prologue_scene() -> String:
	return GAME_SCENE if SaveService.tutorial_done_saved() else TUTORIAL_SCENE
