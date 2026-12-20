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
		"meta": meta_is_progress(int(meta.points), int(meta.rebirths), meta.codex_items,
			meta.codex_skills, meta.codex_augments, meta.codex_scrolls),
		"seen": SaveService.prologue_seen_saved(),
	}


## 도감 · 포인트 기록이 실제 플레이 이력인지 본다 (TUT-PLAY-01-02-R03).
## 튜토리얼은 실습 중 주운 물건을 도감(codex_items)에 적는다. 그 기록만 있는 경우 (포인트 0, 환생 0,
## 도감 항목이 전부 튜토리얼 실습 물건) 는 기존 사용자가 아니라 튜토리얼만 끝낸 신규 사용자다.
static func meta_is_progress(points: int, rebirths: int, codex_items: Array, codex_skills: Array, codex_augments: Array, codex_scrolls: Array) -> bool:
	if points > 0 or rebirths > 0:
		return true
	if not codex_skills.is_empty() or not codex_augments.is_empty() or not codex_scrolls.is_empty():
		return true
	var tut_script = load("res://scripts/storage/tutorial_storage.gd")
	var tutorial_ids: Array = tut_script.TUTORIAL_IDS + tut_script.TUTORIAL_LEGACY_IDS  # 저장 호환: 빵 제거 전 기록도 튜토리얼 기록으로 본다
	for id in codex_items:
		if not (str(id) in tutorial_ids):
			return true
	return false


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
