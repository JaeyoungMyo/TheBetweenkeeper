# 멀티 엔딩 3단계: 도감 엔딩 탭 · 기억 조각 표시 데이터 (읽기 전용). 조회만으로 아무것도 지급하지 않는다
class_name EndingCodex
extends RefCounted

## 도감에 나열하는 엔딩 8종 (G00 · N00 · H01~H05 · T00). 실제 이름은 보유 시에만 보인다
const ENDINGS := [
	{"id": "G00", "name": "살려줘냥!", "hint": "창고에도 한계는 있다."},
	{"id": "N00", "name": "퇴사합니다!", "hint": "용사의 마지막 모험을 지켜보자."},
	{"id": "H01", "name": "아공간 상회", "hint": "물건의 진정한 가치는 어디에 있을까?"},
	{"id": "H02", "name": "최고의 파트너", "hint": "위기의 순간마다 용사의 곁을 지켜주자."},
	{"id": "H03", "name": "완벽한 관리인", "hint": "정리는 하루가 끝나기 전에."},
	{"id": "H04", "name": "이제 저 필요 없죠?", "hint": "손 하나 까딱하지 않아도 된다면?"},
	{"id": "H05", "name": "아공간의 비밀", "hint": "흩어진 다섯 기억을 찾아서."},
	{"id": "T00", "name": "우리들의 다음 모험", "hint": "모든 이야기의 끝에서 새로운 모험이 시작된다."},
]

## 기억 조각 5종. 이름 자리에 쓰는 문구는 기획 문구 그대로다 (수치는 비노출)
const FRAGMENTS := [
	{"id": "F01", "name": "두 번째 밤, 흐트러진 것을 남기지 말자.", "hint": "두 번째 밤, 흐트러진 것을 남기지 말자."},
	{"id": "F02", "name": "네 번째 여정까지, 용사의 위기에 응답하자.", "hint": "네 번째 여정까지, 용사의 위기에 응답하자."},
	{"id": "F03", "name": "여섯 번째 여정까지, 주문서의 힘을 빌려보자.", "hint": "여섯 번째 여정까지, 주문서의 힘을 빌려보자."},
	{"id": "F04", "name": "여덟 번째 선택까지, 다양한 힘을 받아들이자.", "hint": "여덟 번째 선택까지, 다양한 힘을 받아들이자."},
	{"id": "F05", "name": "마지막 여정에서, 새로운 짐이 도착하기 전에 창고를 가볍게 하자.", "hint": "마지막 여정에서, 새로운 짐이 도착하기 전에 창고를 가볍게 하자."},
]

## 히든 선택 화면의 문구 (확정 전까지 실제 엔딩명 · 해금 수치는 보이지 않는다)
const CHOICE_TEXT := {
	"H01": {"title": "내 가게를 차려볼까?", "desc": "지금까지 쌓아온 장사 실력을 활용한다."},
	"H02": {"title": "용사에게 인사를 하러 가자.", "desc": "그동안 함께한 동료와 마지막 인사를 나눈다."},
	"H03": {"title": "마지막으로 창고를 점검하자.", "desc": "정리할 것이 남아 있는지 확인한다."},
	"H04": {"title": "이제 좀 쉬어도 되겠지?", "desc": "완벽하게 자동화된 창고를 돌아본다."},
	"H05": {"title": "그동안 모은 조각들을 맞춰보자.", "desc": "잊고 있던 기억을 되짚어 본다."},
}

const LOCKED_TEXT := "아직 열리지 않았어요"


static func ending_total() -> int:
	return ENDINGS.size()


static func fragment_total() -> int:
	return FRAGMENTS.size()


## 엔딩 · 조각 목록 (보유 여부 · 표시 문구 포함). 조각은 N00 을 가진 뒤에만 열린다 (그 전에는 이름 · 조건 비공개)
static func entries(owned_endings: Array, owned_frags: Array) -> Array:
	var out: Array = []
	var n00 := "N00" in owned_endings
	var hidden_all := true
	for h in ["H01", "H02", "H03", "H04", "H05"]:
		if not (h in owned_endings):
			hidden_all = false
	for e: Dictionary in ENDINGS:
		var id := str(e["id"])
		var got := id in owned_endings
		var hint := str(e["hint"])
		if id == "T00" and not hidden_all:
			hint = "???"
		out.append({"kind": "ending", "id": id, "got": got, "name": str(e["name"]), "hint": hint, "locked": false})
	for f: Dictionary in FRAGMENTS:
		var fid := str(f["id"])
		var locked := not n00
		var fgot := (not locked) and fid in owned_frags
		out.append({"kind": "fragment", "id": fid, "got": fgot, "name": str(f["name"]) if fgot else "???",
			"hint": LOCKED_TEXT if locked else str(f["hint"]), "locked": locked})
	return out


## 요약 문구: "엔딩 n / 8" 과 (N00 후) "기억 n / 5". 기억은 N00 전에는 잠김 표시
static func summary(owned_endings: Array, owned_frags: Array) -> String:
	var got := 0
	for e: Dictionary in ENDINGS:
		if str(e["id"]) in owned_endings:
			got += 1
	var text := "엔딩 %d / %d" % [got, ENDINGS.size()]
	if "N00" in owned_endings:
		var fg := 0
		for f: Dictionary in FRAGMENTS:
			if str(f["id"]) in owned_frags:
				fg += 1
		text += "  ·  기억 %d / %d" % [fg, FRAGMENTS.size()]
	else:
		text += "  ·  기억 잠김"
	return text


## 선택 화면 후보 문구 (H01~H05 순서 고정)
static func choice_order(ids: Array) -> Array:
	var out: Array = []
	for h in ["H01", "H02", "H03", "H04", "H05"]:
		if h in ids:
			out.append(h)
	return out
