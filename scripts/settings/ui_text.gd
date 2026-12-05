# 영어 번역 (LNG-02 범위: 메인 메뉴 · 메뉴 · 설정창 · 조작 안내). 키는 한국어 원문이다.
# Button · Label 은 자동 번역되므로 한국어 문구를 그대로 두면 언어가 en 일 때 영어로 보인다.
# 나머지 화면 (HUD · 튜토리얼 · 아이템 · 엔딩) 은 아직 한국어로 남는다 (단계적으로 옮김)
class_name UiText
extends RefCounted

const EN := {
	# 메인 메뉴
	"새 게임": "New Game",
	"이어하기": "Continue",
	"스킬 (포인트 %d)": "Skills (%d points)",
	"튜토리얼": "Tutorial",
	"  ✔ 완료": "  ✔ Done",
	"설정": "Settings",
	"게임 종료": "Quit",
	# 메뉴 (P · ESC)
	"메뉴": "Menu",
	"메뉴 (P · ESC)": "Menu (P · ESC)",
	"계속하기 (P)": "Resume (P)",
	"전체 화면 전환": "Toggle Fullscreen",
	"조작 안내": "Controls",
	"메인 메뉴로": "Main Menu",
	"환생 (포인트 받기)": "Rebirth (get points)",
	"환생 (던전 2 도달 후)": "Rebirth (after dungeon 2)",
	"정말 환생? 이번 판과 저장이 지워짐 · 한 번 더": "Really rebirth? This run and save are erased · press again",
	"뒤로": "Back",
	"(마지막 자동 저장 이후 진행은 저장되지 않습니다)": "(Progress after the last auto-save is not saved)",
	# 조작 안내
	"이동": "Move",
	"방향키": "Arrow keys",
	"선반 고르기": "Choose on shelf",
	"칸": "slot",
	"아이템": "item",
	"칸에 넣기 (들고 있을 때)": "Put in slot (while carrying)",
	"숫자 키 (보이는 칸 번호)": "Number keys (shown slot number)",
	"던전 끝 증강 제안 (자동)": "Dungeon-end augment offer (auto)",
	"←→ 고르기 · Enter 구매 · R 리롤 · Esc 넘기기": "←→ choose · Enter buy · R reroll · Esc skip",
	"스킬 초기화 (스킬 화면)": "Reset skills (skill screen)",
	"초기화 버튼 두 번 (단축키 없음)": "Reset button twice (no shortcut)",
	"P 또는 ESC": "P or ESC",
	"표시한 것은 한꺼번에": "marked items all at once",
	# 설정창
	"그래픽": "Graphics",
	"사운드": "Sound",
	"키보드": "Keyboard",
	"언어": "Language",
	"전체 화면": "Fullscreen",
	"창 크기": "Window size",
	"수직 동기화 (VSync)": "VSync",
	"최대 FPS": "Max FPS",
	"전체 음량": "Master volume",
	"배경음 음량": "Music volume",
	"효과음 음량": "Effects volume",
	"효과음: 긴급 요청 사이렌 · 실패 (아이템 쏟아짐) 소리": "Effects: emergency siren and failure (item spill) sound",
	"바꿀 동작을 고르고 새 키를 누른다. 다른 동작이 쓰던 키면 서로 바뀐다.": "Pick an action and press a new key. If another action uses it, the keys are swapped.",
	"바꿀 수 없는 키": "Fixed keys",
	"키를 누르세요 (ESC 취소)": "Press a key (ESC cancels)",
	"표시 언어": "Display language",
	"메뉴 · 설정 · 조작 안내만 번역됨. 나머지는 한국어로 표시": "Only menus, settings and controls are translated. The rest stays in Korean.",
	"기본값으로": "Defaults",
	"취소 (ESC)": "Cancel (ESC)",
	"적용": "Apply",
	"적용함": "Applied",
	"Ctrl+Tab: 다음 탭 · Tab: 다음 항목 · ESC: 닫기": "Ctrl+Tab: next tab · Tab: next item · ESC: close",
	"적용 후 닫기": "Apply and close",
	"버리고 닫기": "Discard and close",
	"돌아가기": "Go back",
	"적용하지 않은 변경이 있어요. 어떻게 할까요?": "You have unapplied changes. What do you want to do?",
	"● 적용하지 않은 변경 있음": "● Unapplied changes",
	"%s: %s 키로 정했다": "%s: set to %s",
	"%s 키는 %s 가 쓰던 키라 서로 바꿨다": "%s was used by %s, so the keys were swapped",
	"%s 키는 고정 키라 쓸 수 없다": "%s is reserved and cannot be used",
	"전체 화면에서는 창 크기를 쓰지 않는다": "Window size is not used in fullscreen",
	# 키 이름 (KeyBindings.LABELS, FIXED_ROWS)
	"위로 이동": "Move up",
	"아래로 이동": "Move down",
	"왼쪽으로 이동": "Move left",
	"오른쪽으로 이동": "Move right",
	"줍기 · 선반에서 꺼내기": "Pick up · take from shelf",
	"선반 열기 · 닫기": "Open · close shelf",
	"전달 선반에 넣기": "Put on delivery shelf",
	"대시 (스킬)": "Dash (skill)",
	"같은 아이템 찾기 (스킬)": "Find same item (skill)",
	"선반에서 표시": "Mark on shelf",
	"칸에 넣기": "Put in slot",
	"리롤": "Reroll",
	"넘기기 · 구매": "Skip · buy",
	"개발용 메뉴": "Debug menu",
}

## 언어 선택지 표시 이름 (번역하지 않는다)
const LANGUAGE_NAMES := {"ko": "한국어", "en": "English"}


static func register() -> void:
	var t := Translation.new()
	t.locale = "en"
	for k in EN:
		t.add_message(k, EN[k])
	TranslationServer.add_translation(t)
