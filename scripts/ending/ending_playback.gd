# 멀티 엔딩 4단계: 엔딩 재생 데이터 · 재생 요청 (정적). 재생은 판정 · 지급을 다시 하지 않는다.
# 컷 설정은 data/endings/playback.json. 이미지가 없으면 이름 카드로 대체하고, 파일을 미리 읽지 않는다 (누락 리소스로 실행이 실패하지 않게).
class_name EndingPlayback
extends RefCounted

const PLAYBACK_PATH := "res://data/endings/playback.json"
const CUT_HOLD_SEC := 2.8
const CUT_FADE_SEC := 0.5
## 에필로그 도감 항목 ID (엔딩 ID 아님: 재생 목록 · 다시 보기 권한 대상이 아니다)
const EPILOGUE_ID := "EPI"

static var _data: Dictionary = {}
## 다음 엔딩 씬이 한 번 읽고 비우는 재생 요청 {id, source, special, full}. source: "clear" · "gameover" · "replay"
static var request: Dictionary = {}
## 다시 보기에서 나온 뒤 메인 메뉴가 도감 엔딩 탭을 여는 위치 {tab, sel}
static var return_to: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PLAYBACK_PATH))
		_data = parsed if parsed is Dictionary else {}
	return _data


## 재생 가능 여부 (T00 은 도감 다시 보기만 가능: 보유 조건은 can_view 가 본다)
static func playable(id: String) -> bool:
	var e: Variant = data().get(id)
	if not (e is Dictionary):
		return false
	return bool(e.get("playable", true)) and not (e.get("cuts", []) as Array).is_empty()


## 다시 보기 허용 여부. 보유한 엔딩만, N00 특별판은 T00 보유 후에만
static func can_view(id: String, owned_endings: Array, special: bool) -> bool:
	if not playable(id) or not (id in owned_endings):
		return false
	if id == "T00":
		return not special
	if special:
		return id == "N00" and "T00" in owned_endings
	return true


## 컷 목록. full=false 는 반복 게임오버 (G00 은 마지막 1컷만). 이미지 파일이 없으면 img 는 "" (이름 카드)
## part: T00 의 "a" (전반부 CUT01~04) · "b" (후반부 CUT05~10) · "" (전체). 다시 보기 전체 재생은 전반부 뒤에 감상 전용 카드를 넣는다
static func cuts_for(id: String, special := false, full := true, part := "") -> Array:
	if not playable(id):
		return []
	var e: Dictionary = data()[id]
	var src: Array = e.get("cuts", [])
	if special and e.get("special") is Dictionary:
		src = (e["special"] as Dictionary).get("cuts", [])
	var out: Array = []
	for c: Dictionary in src:
		if part != "" and str(c.get("part", "")) != part:
			continue
		var img := str(c.get("img", ""))
		if img != "" and not ResourceLoader.exists(img):
			img = ""
		out.append({"img": img, "hold": float(c.get("hold", CUT_HOLD_SEC)), "fade": float(c.get("fade", CUT_FADE_SEC)),
			"name": EndingCodex.ending_name(id), "title": bool(c.get("title", true)), "text": "", "part": str(c.get("part", ""))})
	if id == "T00" and part == "" and full:
		out = _insert_replay_card(out)
	if not full and id == "G00" and not out.is_empty():
		return [out[out.size() - 1]]
	return out


## 에필로그 1컷 설정 {img}. 파일이 없거나 설정이 없으면 빈 Dictionary (표시 안 함). 표시 시간은 없다 (새 입력으로만 종료)
static func epilogue() -> Dictionary:
	var e: Variant = data().get("_epilogue")
	if not (e is Dictionary):
		return {}
	var img := str(e.get("img", ""))
	if img == "" or not ResourceLoader.exists(img):
		return {}
	return {"img": img}


## 최초 자동 재생 판정 (EPILOGUE-01-P03-R01): T00 을 가졌고 아직 감상하지 않았을 때만. 상태로 판정하므로 이어하기 · 정산 재시도에서도 누락되지 않는다
static func epilogue_autoplay(owned: Array, seen: bool) -> bool:
	return "T00" in owned and not seen


## 도감 이야기 탭의 에필로그 다시 보기 (해금 후에만 연다). 끝나면 메인 메뉴가 도감 이야기 탭의 같은 칸을 연다
static func request_epilogue_replay(sel: int) -> void:
	request = {"id": EPILOGUE_ID, "source": "epilogue", "special": false, "full": true}
	return_to = {"tab": 4, "sel": sel}


static func request_replay(id: String, special: bool, sel: int) -> void:
	request = {"id": id, "source": "replay", "special": special, "full": true}
	return_to = {"tab": 4, "sel": sel}


static func take_request() -> Dictionary:
	var r := request
	request = {}
	return r


## T00 다시 보기: 전반부와 후반부 사이에 감상 전용 카드 (실제 플레이 문구 아님, 도감에서만 쓴다)
static func _insert_replay_card(cuts: Array) -> Array:
	var last_a := -1
	for i in cuts.size():
		if str(cuts[i]["part"]) == "a":
			last_a = i
	if last_a < 0:
		return cuts
	var card := {"img": "", "hold": CUT_HOLD_SEC, "fade": CUT_FADE_SEC, "name": "", "title": false,
		"text": str(EndingCodex.texts()["true_ending"]["card"]), "part": ""}
	cuts.insert(last_a + 1, card)
	return cuts
