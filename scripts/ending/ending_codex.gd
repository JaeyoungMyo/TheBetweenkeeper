# 멀티 엔딩: 도감 엔딩 탭 · 기억 조각 표시 데이터 (읽기 전용). 조회만으로 아무것도 지급하지 않는다.
# 문구는 data/endings/texts.json 에서만 읽는다 (UI 스크립트에 중복 하드코딩하지 않는다).
class_name EndingCodex
extends RefCounted

const TEXTS_PATH := "res://data/endings/texts.json"
const LOCKED_TEXT := "아직 열리지 않았어요"
const ENDING_ORDER := ["G00", "N00", "H01", "H02", "H03", "H04", "H05", "T00"]
const FRAGMENT_ORDER := ["F01", "F02", "F03", "F04", "F05"]

static var _texts: Dictionary = {}


static func texts() -> Dictionary:
	if _texts.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(TEXTS_PATH))
		_texts = parsed if parsed is Dictionary else {}
	return _texts


static func ending_name(id: String) -> String:
	return str(texts().get("endings", {}).get(id, {}).get("name", id))


static func fragment_name(id: String) -> String:
	return str(texts().get("fragments", {}).get(id, {}).get("name", id))


static func choice_text(id: String) -> Dictionary:
	return texts().get("choice", {}).get(id, {"title": id, "desc": ""})


## 디버그 임시 해금 (메모리 전용, 재시작 시 초기화). 저장 · 메타 · 판정 · 정산에는 쓰지 않는다. 도감 표시와 다시 보기 권한만 합성한다
static var debug_all_unlocked := false


## 도감 표시 · 다시 보기 권한용 목록. 임시 해금이 켜진 디버그 빌드에서만 8종 전부를 돌려준다. 그 밖에는 실제 보유 목록을 그대로 돌려준다
static func view_owned(owned: Array) -> Array:
	if debug_all_unlocked and OS.is_debug_build():
		return ENDING_ORDER.duplicate()
	return owned


static func clear_debug_unlock() -> void:
	debug_all_unlocked = false


static func ending_total() -> int:
	return ENDING_ORDER.size()


static func fragment_total() -> int:
	return FRAGMENT_ORDER.size()


## 엔딩 8종 + 기억 조각 5종 항목. 조각 이름은 N00 을 가진 뒤 보이고, 그 전에는 잠김 (이름 · 힌트 비공개)
## 미획득 조각: 이름 + 힌트. 획득 조각: 이름 + 독백 (힌트 대신)
static func entries(owned_endings: Array, owned_frags: Array) -> Array:
	var out: Array = []
	var n00 := "N00" in owned_endings
	var hidden_all := true
	for h in ["H01", "H02", "H03", "H04", "H05"]:
		if not (h in owned_endings):
			hidden_all = false
	for id: String in ENDING_ORDER:
		var got := id in owned_endings
		var hint := str(texts()["endings"][id]["hint"])
		if id == "T00" and not hidden_all:
			hint = "???"
		out.append({"kind": "ending", "id": id, "got": got, "name": ending_name(id), "hint": hint,
			"monologue": "", "locked": false})
	for id: String in FRAGMENT_ORDER:
		var f: Dictionary = texts()["fragments"][id]
		var locked := not n00
		var got := (not locked) and id in owned_frags
		var hint := LOCKED_TEXT if locked else str(f["hint"])
		out.append({"kind": "fragment", "id": id, "got": got, "name": "???" if locked else str(f["name"]),
			"hint": hint, "monologue": str(f["monologue"]) if got else "", "locked": locked})
	return out


## 요약 문구: "엔딩 n / 8" 과 (N00 후) "조각 n / 5". 조각은 N00 전에는 잠김 표시 (문구는 texts.json labels)
static func frag_label() -> String:
	return str(texts().get("labels", {}).get("fragment", "조각"))


static func summary(owned_endings: Array, owned_frags: Array) -> String:
	var got := 0
	for id: String in ENDING_ORDER:
		if id in owned_endings:
			got += 1
	var text := "엔딩 %d / %d" % [got, ENDING_ORDER.size()]
	if "N00" in owned_endings:
		var fg := 0
		for id: String in FRAGMENT_ORDER:
			if id in owned_frags:
				fg += 1
		text += "  ·  %s %d / %d" % [frag_label(), fg, FRAGMENT_ORDER.size()]
	else:
		text += "  ·  " + str(texts().get("labels", {}).get("fragment_locked", "조각 잠김"))
	return text


## 선택 화면 후보 순서 (H01~H05 고정, T00 제외)
static func choice_order(ids: Array) -> Array:
	var out: Array = []
	for h in ["H01", "H02", "H03", "H04", "H05"]:
		if h in ids:
			out.append(h)
	return out
