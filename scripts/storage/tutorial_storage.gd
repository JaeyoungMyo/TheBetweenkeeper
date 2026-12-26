# 튜토리얼 (13단계: 적재 · 여러 개 꺼내기 · 긴급 퀘스트 · 수면 · 마을 판매. 쓰러짐 · 증강 · 메뉴 등은 모험하면서 알아간다): 메인 메뉴의 "튜토리얼" 에서만 실행. 끝나면 완료 표시 후 메인 메뉴로 돌아간다
extends StorageRoom

const TUTORIAL_IDS := ["potion_hp", "traveler_bread", "wooden_sword", "iron_sword", "iron_helmet"]
const TUTORIAL_BAG := 10
const MENU_SCENE := "res://scenes/main_menu.tscn"
const GAME_SCENE := "res://scenes/game/game.tscn"
## 튜토리얼의 긴급 요청 · 마을 판매 시간: 99초에 고정 (줄어들지 않아 시간 초과 이벤트가 없다)
const TUTORIAL_TIME := 99.0
## 실습 긴급 요청 제한 시간 (V2): 첫 · 두 번째 20초, 세 번째 이후 30초. 정식 타이머는 건드리지 않는다
const PRACTICE_TIME_FIRST := 20.0
const PRACTICE_TIME_LATER := 30.0

## 실행 중에는 true. 테스트에서는 false 로 두어 씬 전환을 막는다
var auto_return := true
## 끝난 뒤 갈 씬 (최초 새 게임 자동 진입이면 던전 1, 수동 메뉴 튜토리얼이면 메인 메뉴)
var next_scene := MENU_SCENE
var tutorial_items: Array[ItemInstance] = []
var completed := false
var take_out_count := 0
## TUT-V3-01-P05-R01 디자인 샘플: true 면 하단 통합 대화창 배치 (캐릭터 24,572 · 대화창 176,572 1080×136). 기본 false = 기존 좌측 말풍선
var bottom_guide := true

var _ui: DungeonUi
var _guide: CanvasLayer
var _guide_label: RichTextLabel
var _guide_button: Button
var _skip_button: Button  # 최초 새 게임 자동 튜토리얼 전용: 건너뛰기 (마우스 · 키보드, 기본 포커스 없음)
var _guide_panel: PanelContainer
var _guide_tails: Array = []
var _guide_centered := false  # 마지막 완료 페이지: 말풍선을 화면 가운데에 둔다
var _steps: Array = []
var _step := 0
## 디버그 로그: 콘솔과 user://tutorial_log.txt 에 남긴다 (단계 진행 원인 확인용)
const LOG_PATH := "user://tutorial_log.txt"
var _wait_frames := 0
var _guide_running := false
var _quest_kind := ""
var _attempt := 0  # 긴급 요청 도전 횟수 (실습 제한 시간 · 힌트 단계 계산용)
var _sell_ok := false
var _guide_img: TextureRect  # 안내 캐릭터 (표정 교체 · 연출 대상)
var _guide_keys: TutorialKeycaps  # 하단 배치 전용: 조작 안내 키캡 줄 (조작 없는 대사에서는 숨긴다)
const BOTTOM_GUIDE_POS := Vector2(16, 508)  # 하단 배치: 가이드 캐릭터 200×200 (바닥 밑선 708 에 맞춤, 대화창 위로 올라옴)
const BOTTOM_GUIDE_SIZE := Vector2(200, 200)
const BOTTOM_DIALOGUE_POS := Vector2(232, 560)  # 하단 배치: 통합 대화창 1024×136 (교육 영역 536~720 안에서 세로 가운데)
const BOTTOM_DIALOGUE_SIZE := Vector2(1024, 136)
const BOTTOM_BAR_RECT := Rect2(0, 536, 1280, 184)  # 하단 교육 영역 = 용사 영역 (536~720, 184px). 창고 바닥 하단 536 과 맞닿음
var _guide_base := Vector2(40, 282)  # 안내 캐릭터 기준 위치 (TUT-UI-03 원복)  # 안내 캐릭터 기준 위치 (FLOOR-WALL-01 B06: 창고 영역 y 560 안으로 20px 올림. 이전 y282)
var _pose := ""  # 지금 표정 (G01~G08)
var _pose_tween: Tween
var _react_label: Label  # 감정 대사 줄 (행동 안내 말풍선과 분리: 서로 덮어쓰지 않는다)
var _react_queue: Array = []  # 대기 중인 감정 대사 (한 줄씩 차례로 보인다)
var _react_showing := false
var _react_left := 0.0
var _first_store_done := false  # 첫 선반 적재 성공 (1회)
var _guide_gone := false  # 종료 후 가이드 퇴장 (지연 콜백 · 중복 표시 차단)
const REACT_HOLD_SEC := 2.4
var _fail_lines := false  # 긴급 실패의 울음 → 격려 대사가 하단 대화창을 쓰는 동안 단계 안내가 덮지 않는다
const TUT_REST_SEC := 30.0  # 튜토리얼 용사 휴식 시간 (FIX-02 P03, 대표 확정): 정리 여부와 상관없이 30초 고정. 본편 던전 휴식은 건드리지 않는다
const IDLE_KEY_SEC := 3.0  # 3초 조작법 (하단 대화창 문구 · 키캡)
const IDLE_PULSE_SEC := 6.0  # 6초 대상 강조 (노란 링)
const IDLE_HINT_SEC := 9.0  # 9초 구체적 해결 (화살표)
var _goal_layer: CanvasLayer
var _goal_label: Label
var _idle_sig := ""
var _idle := 0.0
var _idle_pulsed := false
var _hint_shown := false
var _target_ring: Panel
var _target_arrow: Label
var _target_kind := ""  # 현재 단계가 필요로 하는 물품 종류 (단계의 "target" 값)
var _rest_from := 0  # FIX-02-R01 P01: 나머지 단계에서 새로 입고한 물품의 시작 인덱스
var _multi_moves := 0  # FIX-02 P02: 현재 단계에서 2개 이상을 한 번에 옮긴 횟수 (단계 진입 때 0으로 되돌린다)


## FIX-02 P02: 고른 아이템 2개 이상을 한 번에 옮기면 다중 이동 교육을 수행한 것으로 센다. 옮긴 내용은 기존 규칙 그대로
func _inventory_drop(target: String, data: Dictionary) -> Dictionary:
	var r := super(target, data)
	if (data["ids"] as Array).size() >= 2 and int(r.get("moved", 0)) >= 2:
		_multi_moves += 1
	return r


func _initial_shelf_count() -> int:
	return 1


## 튜토리얼은 스킬 보너스를 쓰지 않는다 (처음 배우는 판과 같은 조건)
func skill_shelves() -> int:
	return 0


func skill_slots() -> int:
	return 0


func _ready() -> void:
	super()
	if GameSession.after_tutorial_scene != "":
		next_scene = GameSession.after_tutorial_scene
		GameSession.after_tutorial_scene = ""
	EconomyManager.reset_run()
	ItemManager.reset_run()
	ItemManager.bag_size = TUTORIAL_BAG  # 튜토리얼은 아이템 목록을 10개까지 들 수 있게 (정식 기본은 1)
	refresh()  # super()._ready 때 그린 목록 (용량 1) 을 다시 그린다
	DungeonManager.reset_run()
	DungeonManager.start_dungeon(1)
	_ui = find_child("DungeonUi", true, false) as DungeonUi
	_ui.tutorial_mode = true
	_ui.tutorial_village_done.connect(_on_tutorial_village_done)
	_ui.tutorial_sell_result.connect(_on_tutorial_sell)
	DungeonManager.quest_result.connect(_on_quest_result)
	DungeonManager.no_failures = true
	_build_guide()
	_build_goal_banner()
	_create_tutorial_items()
	_start_guide()


## 처음에는 아이템 1개만 떨어진다. 나머지는 첫 번째를 선반에 넣고 나서 떨어진다 (_spawn_rest_items)
## CH00 (V2): 첫 출근 대사가 뜨자마자 조작을 허용하고, 약 0.8초 뒤 첫 회복약이 입고된다 (대사 종료를 기다리지 않는다)
const FIRST_INTAKE_SEC := 0.8
const TUT_SP_POS := Vector2(24, 24)  # R01: 튜토리얼 SP 표시 위치 (좌측 상단 안쪽)
const HUD_ORDER := ["bag", "shelf", "request", "urgent", "sell"]
## TUT-UI-03 (1280×720 기준): 대화창 위치 · 폭 (승인 R02 좌측 가이드 배치)
const TUT_GOAL_TEXTS := [
	"아이템 가까이 이동하기",
	"아이템 줍기",
	"선반 앞으로 이동하기",
	"선반 열기",
	"아이템을 선반에 정리하기",
	"선반 닫기",
	"남은 아이템 모두 보자기에 넣기",
	"선반에서 아이템 꺼내기",
	"긴급 요청 물품 꺼내기",
	"회복약 전달하기",
	"용사의 수면 시간",
	"아이템 판매하기",
	"정식 관리인 임명",
	"가이드와 작별 인사",
	"첫 출근 준비 완료",
]  # TUT-GOAL-BANNER 확정 문구 (일반 빵 요청 · 추가 물품 정리 제거 후 15단계)
const TUT_DIALOGUE_X := 28.0
const TUT_DIALOGUE_Y := 86.0
const TUT_DIALOGUE_BOTTOM := 340.0  # 말풍선 하단 (캐릭터 머리 위, 1280 기준) (원복)  # 말풍선 하단 (캐릭터 머리 위, 1280 기준). 글이 길어지면 위로 자란다
const TUT_DIALOGUE_W := 318.0
var _hud_level := 0
var _text_allowed := false  # 하단 배치: 감정 문구 허용 여부 (정보 구간 · 실패 연출)
var _shown_guide := ""  # 하단 대화창에 지금 나가는 문구 · 키캡 (중복 갱신 방지)


func _create_tutorial_items() -> void:
	tutorial_items.clear()
	get_tree().create_timer(FIRST_INTAKE_SEC).timeout.connect(_intake_first_item)


func _intake_first_item() -> void:
	if tutorial_items.is_empty() and is_inside_tree():
		_spawn_tutorial_item(0)


func _spawn_tutorial_item(i: int) -> void:
	var pos := Vector2(480 + (i % 2) * 40, 200 + (i / 2) * 40 - WorldView.D_SHELF_UP) * WorldView.k()  # MAP-LAYOUT-02: 선반 상향만큼 같이 올림  # FLOOR-WALL-01 B06: 안내 캐릭터 (말풍선 아래) 가 가리지 않도록 캐릭터 오른쪽으로 이동
	if i == 0:
		_say("앗! 벌써 왔다냥?!", "G03")  # 첫 입고: 짧은 움찔과 대사를 한 단위로
		BgmService.play_sfx("arrival")
	tutorial_items.append(add_item(load("res://data/items/%s.tres" % TUTORIAL_IDS[i]), pos))


## 나머지 4개 아이템을 떨어뜨린다 ("나머지도 같은 방법으로" 단계에서 호출)
func _spawn_rest_items() -> void:
	if tutorial_items.size() < TUTORIAL_IDS.size():
		BgmService.play_sfx("arrival")  # 나머지 입고는 한 묶음
	for i in range(tutorial_items.size(), TUTORIAL_IDS.size()):
		_spawn_tutorial_item(i)


## 마을 판매 목표 재고 (V2 P4, 배송 소비분 제외, 판매 직전 기준). 보관 최소치 (1던전: 물약 2 · 무기 1 · 방어구 1) 를 넘는 만큼 팔 수 있다
const SALE_STOCK := {"물약": 3, "무기": 2, "방어구": 2}
const SALE_KIND := {"물약": "potion_hp", "무기": "wooden_sword", "방어구": "iron_helmet"}


## 마을 판매가 열리기 직전 (DungeonUi 가 부른다): 기존 물품은 지우지 않고, 분류별 목표 재고에 부족한 만큼만 추가한다
func prepare_village() -> void:
	var counts := {}
	for id in ItemManager.items:
		var item: ItemInstance = ItemManager.items[id]
		if item.state == ItemInstance.State.SOLD:
			continue  # PLAY-FIX-15 P01: 이미 전달 · 판매된 물품은 재고가 아니다 (판매 목록 계산과 같은 기준)
		counts[item.data.category] = counts.get(item.data.category, 0) + 1
	for cat in SALE_STOCK:
		for i in range(int(SALE_STOCK[cat]) - int(counts.get(cat, 0))):
			_store_new(SALE_KIND[cat])
	_refresh()


## 튜토리얼 마을 판매 시간 (DungeonUi 가 마을 방문을 시작할 때 사용)
func sell_override() -> Dictionary:
	return {}  # V2 P3: 정식 판매 시간 계산식 사용 (시간 초과로 교육을 완료하지 않는다)


func on_take_out_done() -> void:
	take_out_count += 1


# ---------- 단계 ----------

func _build_guide() -> void:
	_guide = CanvasLayer.new()
	_guide.layer = 6
	add_child(_guide)
	var panel := PanelContainer.new()
	if bottom_guide:
		_build_bottom_backdrop()
	# TUT-UI-03: 승인 R02 좌측 가이드 배치. 대화창 x28 y86, 318 폭 (1280×720 기준)
	panel.position = Vector2(TUT_DIALOGUE_X, TUT_DIALOGUE_BOTTOM - 100.0)
	panel.custom_minimum_size = Vector2(TUT_DIALOGUE_W, 0)
	if bottom_guide:
		panel.position = BOTTOM_DIALOGUE_POS
		panel.custom_minimum_size = BOTTOM_DIALOGUE_SIZE
	# 대화창: 승인 원화 9-slice (16px 여백). 좌우 내용 여백 18px
	var bubble := StyleBoxTexture.new()
	bubble.texture = load("res://assets/art/ui/tutorial/dialogue_panel.png")
	bubble.texture_margin_left = 16
	bubble.texture_margin_right = 16
	bubble.texture_margin_top = 16
	bubble.texture_margin_bottom = 16
	bubble.content_margin_left = 18
	bubble.content_margin_right = 18
	bubble.content_margin_top = 12
	bubble.content_margin_bottom = 12
	if bottom_guide:
		bubble.content_margin_top = 26  # 하단 배치: 본문 · 키캡 줄을 대화창 가운데에 맞춘다
		bubble.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", bubble)
	# 꼬리: 승인 원화 일반 텍스처 50×22, 대화창 아래쪽 (3px 겹침) 에서 캐릭터 쪽 (왼쪽 아래) 을 가리킨다
	var tail := TextureRect.new()
	tail.name = "guide-bubble-tail"
	tail.texture = load("res://assets/art/ui/tutorial/dialogue_tail.png")
	tail.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tail.stretch_mode = TextureRect.STRETCH_SCALE
	tail.size = Vector2(50, 22)
	tail.position = Vector2(132, TUT_DIALOGUE_Y + 165)  # 초기값, 실제 위치는 _place_tail() 이 패널 하단에 맞춘다
	tail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_guide_panel = panel
	_guide_tails = [tail]
	_guide.add_child(panel)
	_guide.add_child(tail)
	if bottom_guide:
		tail.visible = false
	else:
		panel.resized.connect(_place_panel)  # 말풍선은 캐릭터 위쪽에 고정된 하단에서 위로 자란다 (꼬리가 하단에 3px 겹침)
	# 안내 캐릭터: 대화창 왼쪽에서 설명해 주는 느낌 (화면 밖으로 나가지 않도록 아래쪽에 맞춘다)
	var guide_img := TextureRect.new()
	guide_img.name = "guide-character"
	guide_img.texture = TutorialGuidePose.texture_for("G01")
	guide_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	guide_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	guide_img.position = _guide_base
	guide_img.flip_h = true  # 오른쪽 (말풍선) 을 본다
	guide_img.size = Vector2(250, 339)
	if bottom_guide:
		_guide_base = BOTTOM_GUIDE_POS  # 표정 연출이 돌아갈 기준 위치도 하단으로
		guide_img.position = BOTTOM_GUIDE_POS
		guide_img.size = BOTTOM_GUIDE_SIZE  # TUT-UI-03: 가이드 영역 250×339 (원복)  # TUT-UI-03: 가이드 영역 250×339 (승인 원화 비율은 KEEP_ASPECT 로 유지)
	guide_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_guide.add_child(guide_img)
	_guide_img = guide_img
	_pose = "G01"
	_react_label = Label.new()
	_react_label.name = "guide-reaction"
	# R03: 상황 대사는 가이드 캐릭터 아래 중앙 (x 40~290, 캐릭터 바닥 아래 y 590). 캐릭터와 겹치지 않는다
	_react_label.position = Vector2(40, 590)
	_react_label.size = Vector2(250, 30)
	_react_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_react_label.add_theme_font_size_override("font_size", 22)
	_react_label.add_theme_color_override("font_color", Color(1, 0.95, 0.6))
	_react_label.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.15))
	_react_label.add_theme_constant_override("outline_size", 6)
	_react_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_react_label.visible = false
	_guide.add_child(_react_label)
	if bottom_guide:
		_react_label.visible = false  # 하단 배치: 감정 반응은 통합 대화창에 표시한다
	var box := VBoxContainer.new()
	panel.add_child(box)
	_guide_label = RichTextLabel.new()
	_guide_label.bbcode_enabled = true
	_guide_label.fit_content = true
	_guide_label.autowrap_mode = TextServer.AUTOWRAP_WORD  # R03: 공백 기준 줄바꿈 (어절 중간 끊김 방지). 폭보다 긴 단일 어절만 예외
	_guide_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT  # R02: 좌측 정렬, 단어 단위 줄바꿈
	_guide_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_guide_label.custom_minimum_size = Vector2(TUT_DIALOGUE_W - 36, 0)  # TUT-UI-03: 대화창 318 - 좌우 여백 36 = 282
	var body_size := 25 if bottom_guide else 19  # 본문 19px (하단 통합 배치: 25px)
	_guide_label.add_theme_font_size_override("normal_font_size", body_size)
	_guide_label.add_theme_font_size_override("bold_font_size", body_size)
	if FontService.bold != null:  # TUT-PLAY-01-02 T02: 강조 [b] 가 테마 기본 bold_font (Open Sans SemiBold) 로 나가지 않게 메이플 Bold 명시
		_guide_label.add_theme_font_override("bold_font", FontService.bold)
	_guide_label.add_theme_constant_override("line_separation", 7)  # R02: 줄 간격 7px (6~8px 권장)
	_guide_label.add_theme_color_override("default_color", Color(0.98, 0.93, 0.80))  # 어두운 대화창 배경 위 밝은 글자
	box.add_child(_guide_label)
	if bottom_guide:
		_guide_keys = TutorialKeycaps.new()
		_guide_keys.visible = false
		box.add_child(_guide_keys)
	_guide_button = UiStyle.menu_button(Button.new())  # R01: 메인 메뉴와 같은 승인 버튼 그림 (활성 상태가 분명하게)
	_guide_button.text = "다음"
	_guide_button.visible = false
	_guide_button.pressed.connect(_on_guide_next)
	box.add_child(_guide_button)
	_skip_button = Button.new()
	_skip_button.name = "skip-tutorial"
	_skip_button.text = "튜토리얼 건너뛰기"
	_skip_button.visible = false
	_skip_button.pressed.connect(_on_skip_pressed)
	# 포커스 표시: 말풍선 테두리와 같은 색의 굵은 테두리 (기본 테마에서는 거의 보이지 않는다)
	var focus_box := StyleBoxFlat.new()
	focus_box.draw_center = false
	focus_box.set_border_width_all(4)
	focus_box.border_color = Color(0.45, 0.32, 0.55)
	focus_box.set_corner_radius_all(6)
	_skip_button.add_theme_stylebox_override("focus", focus_box)
	box.add_child(_skip_button)
	_guide.visible = false


## 하단 배치 전용 배경: 하단 교육 영역 (0,560 1280×160) 을 어둡게 깐다. 가이드 · 대화창보다 먼저 그려 뒤에 놓는다
func _build_bottom_backdrop() -> void:
	var bar := Panel.new()
	bar.name = "guide-bottom-bar"
	bar.position = BOTTOM_BAR_RECT.position
	bar.size = BOTTOM_BAR_RECT.size
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.07, 0.05, 0.12, 0.94)
	box.border_color = Color(0.30, 0.25, 0.42)
	box.set_border_width_all(0)
	box.border_width_top = 2
	bar.add_theme_stylebox_override("panel", box)
	_guide.add_child(bar)


func _start_guide() -> void:
	_steps = _build_steps()
	_step = 0
	_guide_running = true
	_guide.visible = true
	_skip_button.visible = next_scene == GAME_SCENE  # 최초 새 게임의 자동 튜토리얼에만 건너뛰기를 보인다
	_tlog("START steps=%d" % _steps.size())
	_show_step()


func _build_steps() -> Array:
	var s := []
	# 안내 문구는 말풍선 2~3줄 안에 들어가게 짧게 쓴다. 모험하면서 알 수 있는 내용은 넣지 않는다
	# 1. 아이템 적재
	s.append({"text_bottom": "아이템 쪽으로 이동해 보자냥!", "keys": "move", "hud": "bag", "pose": "G02", "text": "아이템 쪽으로 [b]WASD[/b] 로 걸어가 볼까냥? (튜토리얼에서는 임시로 10개까지 들 수 있다냥)", "check": func() -> bool: return _near_any_item()})
	s.append({"text_bottom": "아이템 앞에서 [b]Space[/b] 로 주워 보자냥!", "keys": "space", "text": "아이템 앞에서 [b]Space[/b] 를 누르면 주워서 보자기에 들어간다냥!", "check": func() -> bool: return not ItemManager.carried_ids.is_empty()})
	s.append({"text_bottom": "선반 앞으로 이동해 보자냥!", "keys": "move", "text": "잘했다냥! 이제 선반 [b]앞[/b] 으로 가 보자옹.", "check": func() -> bool: return _near_shelf0()})
	s.append({"text_bottom": "선반 앞에서 [b]E[/b] 로 선반을 열어 보자냥!", "keys": "e", "hud": "shelf", "text": "선반 바로 앞에 서서 [b]E[/b] 를 누르면 선반 창이 열린다옹! (왼쪽 위는 보자기, 오른쪽은 선반)", "check": func() -> bool: return _ui != null and room_panel_visible()})
	# 1-b. 선반 창에서 보자기 아이템을 마우스로 끌어 선반 칸에 넣기
	s.append({"text_bottom": "보자기 물건을 [b]클릭해 끌어[/b] 선반 칸에 놓아 보자냥!", "keys": "", "text": "보자기의 아이템을 [b]마우스로 끌어[/b] 선반의 빈 칸 (단) 에 놓으면 들어간다냥!", "check": func() -> bool: return _stored_count() >= 1})
	# 1-c. 창은 E 로 닫는다. 선반 창이 열린 동안엔 움직일 수 없다
	s.append({"text_bottom": "[b]E[/b] 를 눌러 선반 창을 닫아 보자냥!", "keys": "e", "text": "잘 넣었다냥! 선반 창이 열려 있는 동안엔 움직일 수 없다옹. [b]E[/b] 를 눌러 창을 닫아 보자냥.", "check": func() -> bool: return _stored_count() >= 1 and not room_panel_visible()})
	# FIX-02-R01 P01: 남은 대상 4개를 모두 보자기에 넣어야 완료 (선반 적재 · 바닥 방치는 불가). 이미 보자기에 있는 것은 한 번만 센다
	s.append({"text_bottom": "남은 아이템을 모두 보자기에 넣어 보자냥!", "keys": "space", "text": "나머지 아이템도 [b]Space[/b] 로 주워 보자옹. 줍는 대로 보자기에 들어간다냥. 남은 것을 [b]모두[/b] 보자기에 넣어야 다음으로 간다옹!", "enter": func() -> void: _enter_rest(), "check": func() -> bool: return _rest_all_carried()})
	# 1-d. 여러 개 한 번에 꺼내기: 클릭으로 고르고 보자기로 끈다
	# FIX-02 P02: 다중 선택 묶음 이동은 필수 교육 (이전 TUT-V3-01-P05-R03 D2 선택 사항 처리를 대표 지시로 번복). 2개 이상을 한 번에 옮겨야 다음 단계
	s.append({"text": "여러 아이템을 골라 한 번에 옮겨 보자냥! 선반 앞에서 [b]E[/b] 로 선반을 열고, 보자기의 물건을 클릭해 여러 개 고른 뒤 선반 칸에 한꺼번에 끌어 놓으면 된다냥.", "enter": func() -> void: _multi_moves = 0, "check": func() -> bool: return _multi_moves > 0})
	# 2. 긴급 퀘스트 (아이템 꺼내서 전달)
	s.append({"text_bottom": "긴급 요청 회복약을 보자기로 꺼내 보자냥!", "keys": "", "hud": "request", "pose": "G05", "react": "비상이다냥! 용사님이 위험하다냥!", "text": "오른쪽 위에 [b]긴급 요청[/b] 이 떴다냥!\n선반 앞에서 [b]E[/b] 로 선반 창을 열고 [b]회복약[/b] 을 [b]보자기로 끌어[/b] 꺼내 보자옹.", "enter": func() -> void: _ensure_on_shelf("potion_hp"); _spawn_potion_quest(), "check": func() -> bool: return _carrying("potion_hp"), "target": "potion_hp"})
	s.append({"text_bottom": "포탈 앞에서 [b]E[/b] 로 창을 열고 끌어 넣자냥!", "keys": "e", "text": "회복약을 든 채로 [b]보라색 포탈[/b] (전달 영역) 위에 서서 [b]E[/b] 를 누르고, 회복약을 [b]포탈로 끌어[/b] 넣으면 전달된다냥.", "zone": true, "check": func() -> bool: return _quest_done(), "target": "potion_hp"})
	# 3. 수면
	s.append({"text_bottom": "용사님이 잠들었다냥. 정리해 보자옹!", "keys": "", "pose": "G07", "react": "용사님도 잠들었으니… 하아암.", "text": "용사님이 잠들었다냥. 쿨쿨~ 잠든 동안에도 정리할 수 있다옹! 보자기의 아이템을 [b]E[/b] 창에서 맵으로 끌어 바닥에 놓고, 바닥의 아이템을 선반에 넣어 정리해 보자냥.", "enter": func() -> void: _start_sleep(), "check": func() -> bool: return _ui != null and _ui._village_active})
	# 4. 마을 판매: 고정 세트 (prepare_village) 에서 판매 목록은 물약 1 · 무기 1 · 방어구 1
	s.append({"text_bottom": "포탈 앞에서 [b]E[/b] 로 팔 물건을 넣어 보자냥!", "keys": "e", "hud": "sell", "text": "상인이 찾아왔다냥! 오른쪽 위 [b]판매 목록[/b] 에 있는 물건을 선반 창에서 꺼내,\n[b]포탈[/b] 위에서 [b]E[/b] 창을 열고 포탈로 끌어 넣으면 팔린다옹. 목록에 없는 물건은 포탈이 뱉어낸다냥!", "zone": true, "check": func() -> bool: return _sell_ok})
	# TUT-PLAY-01-02 T06: 추가 물품 정리 단계 제거. 판매 후 바로 정식 관리인 임명 → 작별
	s.append({"text_bottom": "[b]축하한다냥![/b] 이제 정식 관리인이다냥!", "keys": "", "info": true, "pose": "G08", "text": "[b]축하한다냥![/b] 이제 정식 관리인이다냥!", "enter": func() -> void: BgmService.play_sfx("appoint"); _end_tutorial_village()})
	s.append({"text_bottom": "그럼 나는 이만 가보겠다냥!", "keys": "", "info": true, "pose": "G01", "text": "그럼 나는 이만 가보겠다냥!"})
	s.append({"text_bottom": "아, 참고로 [b]월급은 없다냥![/b]", "keys": "", "auto_finish": 1.5, "pose": "G01", "text": "아, 참고로 [b]월급은 없다냥![/b]", "enter": func() -> void: _close_leftover_panels()})  # 마지막 장 (시작 버튼 없음): 월급 문구를 잠깐 보인 뒤 바로 다음 씬으로
	# TUT-PLAY-01-02 T03: 명판 문구는 단계 인덱스가 아니라 단계에 붙은 goal 을 쓴다 (재도전 단계 삽입 뒤에도 어긋나지 않게)
	for k in mini(s.size(), TUT_GOAL_TEXTS.size()):
		s[k]["goal"] = TUT_GOAL_TEXTS[k]
	# TUT-V3-01-P05-R03: 단계별 하단 문구 · 3/6/9초 힌트 (지시서 확정표). 상태 복합 단계는 text_open · keys_open 으로 갱신
	for k in mini(s.size(), BOTTOM_COPY.size()):
		for key in BOTTOM_COPY[k]:
			s[k][key] = BOTTOM_COPY[k][key]
	return s


## 단계별 하단 문구 (TUT-V3-01-P05-R03 확정표). 빈 항목은 해당 시점 힌트 없음
const BOTTOM_COPY := [
	{"text_bottom": "아이템 쪽으로 이동해 보자냥!", "keys": "move", "h3": "이동 키를 눌러 보자냥!", "h6": "노란색으로 표시된 아이템 쪽으로 가 보자냥!", "h9": "화살표가 가리키는 아이템 바로 앞까지 가 보자냥!", "target": "potion_hp"},
	{"text_bottom": "아이템을 주워 보자냥!", "keys": "space", "h3": "[b]Space[/b] 를 눌러 보자냥!", "h6": "노란색으로 표시된 아이템을 주워 보자냥!", "h9": "아이템 바로 앞에서 [b]Space[/b] 를 눌러 보자냥!", "target": "potion_hp"},
	{"text_bottom": "선반 앞으로 이동해 보자냥!", "keys": "move", "h3": "이동 키를 눌러 보자냥!", "h6": "선반 쪽으로 가 보자냥!", "h9": "선반 바로 앞까지 가 보자냥!"},
	{"text_bottom": "선반을 열어 보자냥!", "keys": "e", "h3": "[b]E[/b] 를 눌러 보자냥!", "h6": "선반 앞에서 [b]E[/b] 로 열어 보자냥!", "h9": "선반 바로 앞에서 [b]E[/b] 를 눌러 보자냥!"},
	{"text_bottom": "아이템을 선반의 빈칸에 끌어 놓자냥!", "keys": "drag", "h3": "아이템을 클릭한 채 끌어 보자냥!", "h6": "빈칸으로 옮겨 보자냥!", "h9": "아이템을 빈칸 위에서 놓아 보자냥!"},
	{"text_bottom": "선반 창을 닫아 보자냥!", "keys": "e", "h3": "[b]E[/b] 를 눌러 보자냥!", "h6": "선반 창을 닫으면 다시 움직일 수 있다냥!", "h9": "[b]E[/b] 를 눌러 창을 닫자냥!"},
	{"text_bottom": "남은 아이템을 모두 보자기에 넣어 보자냥!", "keys": "space", "h3": "[b]Space[/b] 를 눌러 주워 보자냥!", "h6": "남은 아이템 쪽으로 가 보자냥!", "h9": "아이템 앞에서 [b]Space[/b] 를 눌러 보자냥!"},
	{"text_bottom": "여러 아이템을 골라 한 번에 옮겨 보자냥!", "keys": "drag", "h3": "아이템을 클릭해 여러 개 골라 보자냥!", "h6": "고른 아이템을 한꺼번에 끌어 보자냥!", "h9": "고른 아이템을 선반 빈칸 위에 놓아 보자냥!"},
	{"text_bottom": "요청받은 회복약을 꺼내 보자냥!", "keys": "drag", "h3": "회복약을 클릭한 채 끌어 보자냥!", "h6": "노란색으로 표시된 회복약을 찾아보자냥!", "h9": "회복약을 보자기의 빈칸 위에서 놓아 보자냥!", "target": "potion_hp"},
	{"text_bottom": "포탈 앞에서 [b]E[/b] 로 전달 창을 열어 보자냥!", "keys": "e", "text_open": "회복약을 포탈로 끌어 넣자냥!", "keys_open": "drag", "h3": "[b]E[/b] 를 눌러 전달 창을 열어 보자냥!", "h6": "회복약을 포탈로 끌어 넣자냥!", "h9": "회복약을 포탈 위에 끌어 놓아 보자냥!", "target": "potion_hp"},
	{"text_bottom": "용사님이 잠들었다냥. 준비되면 시간을 보내자냥!", "keys": "enter"},
	{"text_bottom": "오른쪽 위 판매 목록을 확인해 보자냥!", "keys": "", "dyn": "s12", "h3": "판매 목록의 물건을 보자기로 꺼내 보자냥!", "h6": "포탈 쪽으로 가 보자냥!", "h9": "판매할 물건을 포탈로 끌어 넣자냥!", "target": "potion_hp"},
	{"text_bottom": "축하한다냥! 이제 정식 관리인이다냥!"},
	{"text_bottom": "그럼 나는 이만 가보겠다냥!"},
	{"text_bottom": "아, 참고로 월급은 없다냥!"},
]


## 선반 모드 창이 열려 있는지 (튜토리얼 단계 확인용)
func room_panel_visible() -> bool:
	return inventory_open() and inventory.mode == InventoryMode.Mode.SHELF


func _process(delta: float) -> void:
	super(delta)
	_freeze_timers()
	_apply_hud()
	_update_first_item_highlight()
	if _pose == "G07" and DungeonManager.flow.state != DungeonFlow.State.SLEEP:
		_set_pose("G01")  # 수면이 끝나면 졸림 연출을 멈춘다
	if not _first_store_done and _stored_count() >= 1:
		_first_store_done = true  # 실제 첫 선반 적재 성공 (1회)
		_say("오오! 재능이 있다냥!", "G04")
	if _react_showing and not completed:
		_react_left -= delta
		if _react_left <= 0.0:
			_next_say()
	_update_goal_and_idle(delta)
	if not _guide_running or _step >= _steps.size():
		return
	var step: Dictionary = _steps[_step]
	if step.has("check") and step["check"].call():
		_tlog("PASS step=%d  %s" % [_step, _short(step)])
		_step += 1
		_wait_frames = 0
		_show_step()
	else:
		# 완료 조건을 기다리는 중: 약 2초마다 상태를 남긴다 (멈춘 단계 찾기용)
		_wait_frames += 1
		if _wait_frames % 120 == 0:
			_tlog("WAIT step=%d  %s | %s" % [_step, _short(step), _state()])


func _show_step() -> void:
	if _step >= _steps.size():
		_tlog("END all steps done")
		_finish_tutorial()
		return
	if _steps[_step].has("hud"):
		_hud_level = maxi(_hud_level, HUD_ORDER.find(str(_steps[_step]["hud"])))
	var step: Dictionary = _steps[_step]
	_tlog("SHOW step=%d  %s | info=%s has_check=%s has_enter=%s | %s" % [_step, _short(step), str(step.get("info", false)), str(step.has("check")), str(step.has("enter")), _state()])
	if step.has("enter") and not step.get("entered", false):
		step["entered"] = true
		_tlog("ENTER step=%d run" % _step)
		step["enter"].call()
	if step.has("auto_finish"):
		get_tree().create_timer(float(step["auto_finish"]), true).timeout.connect(_finish_tutorial)  # 같은 단계 · 완료 뒤에는 _finish_tutorial 이 무시한다
	if _fail_lines and bottom_guide:
		_shown_guide = ""  # 실패 대사가 끝나면 단계 안내를 다시 쓴다
	else:
		_guide_label.text = _keep_words(_step_text(step))  # R03: 어절 중간 줄바꿈 방지
	if bottom_guide:
		_text_allowed = bool(step.get("info", false))  # 감정 문구는 조작 없는 정보 구간 · 실패 연출에서만 (교육 안내 우선)
		_react_label.visible = false
	if _guide_keys != null:
		_guide_keys.show_keys(str(step.get("keys", "")))
	_guide_panel.reset_size.call_deferred()  # R02: 텍스트에 맞춰 대화창 높이 다시 산정 (빈 공간 제거)
	if step.has("pose"):
		_set_pose(str(step["pose"]))
	if step.has("react"):
		var react_prio := TutorialGuidePose.priority_of(str(step["pose"])) if step.has("pose") else 2
		_say(str(step["react"]), "", react_prio)  # 감정 대사는 행동 안내와 분리된 줄에 (덮어쓰지 않는다)
	_set_guide_centered(step.get("center", false))
	# 전달 영역에 넣는 단계는 영역을 열고 깜빡여 알려 준다
	if _ui != null:
		_ui.set_zone_guide(bool(step.get("zone", false)))
	_guide_button.visible = step.get("info", false)
	if _guide_button.visible:
		_guide_button.call_deferred("grab_focus")
	_guide_button.text = "시작" if _step == _steps.size() - 1 else "다음"


## 말풍선 위치: 가운데 (화면 1280x720 기준) 또는 기본 (방 아래, 꼬리 표시)
func _set_guide_centered(on: bool) -> void:
	_guide_centered = on
	for t in _guide_tails:
		t.visible = not on and not bottom_guide
	if on:
		_center_guide_panel.call_deferred()
	else:
		_place_panel()


## R03: 한 어절 안에서 줄이 끊기지 않도록 글자 사이에 단어 결합 문자 (U+2060) 를 넣는다. 공백은 그대로 줄바꿈 기준. BBCode 태그는 건드리지 않는다
static func _keep_words(text: String) -> String:
	var re := RegEx.create_from_string("\\[[^\\]]*\\]|[^\\s\\[]+")
	var out := ""
	var last := 0
	for m in re.search_all(text):
		out += text.substr(last, m.get_start() - last)
		var tok := m.get_string()
		if tok.begins_with("["):
			out += tok
		else:
			var parts := PackedStringArray()
			for i in tok.length():
				parts.append(tok[i])
			out += "⁠".join(parts)
		last = m.get_end()
	return out + text.substr(last)


## 좌측 말풍선: 하단을 캐릭터 머리 위에 고정하고 글이 길어지면 위로 자란다. 꼬리는 하단에 3px 겹쳐 캐릭터를 가리킨다
func _place_panel() -> void:
	if _guide_panel == null or _guide_centered or bottom_guide:
		return
	_guide_panel.position = Vector2(TUT_DIALOGUE_X, TUT_DIALOGUE_BOTTOM - _guide_panel.size.y)
	_place_tail()


func _place_tail() -> void:
	if _guide_panel == null or _guide_tails.is_empty() or bottom_guide:
		return
	var tail: TextureRect = _guide_tails[0]
	tail.position = Vector2(132, _guide_panel.position.y + _guide_panel.size.y - 1.0)


func _center_guide_panel() -> void:
	if _guide_centered:
		_guide_panel.position = Vector2((1280.0 - _guide_panel.size.x) / 2.0, (720.0 - _guide_panel.size.y) / 2.0)


## 표정 바꾸기: 같은 우선순위 이상만 새로 튼다. 이전 연출은 취소하고 기준 위치로 되돌린 뒤 새로 만든다
func _set_pose(pose: String) -> void:
	if _guide_img == null or not is_instance_valid(_guide_img) or completed or _guide_gone:
		return
	if _pose_tween != null and _pose_tween.is_valid() and _pose_tween.is_running() and TutorialGuidePose.priority_of(pose) < TutorialGuidePose.priority_of(_pose):
		return  # 긴급 연출이 도는 동안 일반 칭찬은 무시한다
	var anim: String = TutorialGuidePose.anim_of(pose)
	_play_pose(pose, anim)


## 감정 대사 한 단위 (표정 + 한 줄). 대기열에 들어간 단위는 차례가 되어 표시될 때 표정과 줄이 함께 바뀐다.
## 노출 2.4초는 표시 시작부터 잰다 (대기 시간은 노출 시간에 넣지 않는다). 긴급 · 실패 (우선순위 3) 는 대기 중인 낮은 단위를 버린다.
func _say(text: String, pose := "", prio := -1) -> void:
	if completed or _guide_gone or _react_label == null or not is_instance_valid(_react_label):
		return
	if bottom_guide and not _text_allowed:
		if pose != "":
			_set_pose(pose)  # 교육 중에는 표정만 바꾼다 (지시서 R03 §1)
		return
	var p := prio
	if p < 0:
		p = TutorialGuidePose.priority_of(pose) if pose != "" else 2
	if p >= 3:
		_react_queue = _react_queue.filter(func(u: Dictionary) -> bool: return int(u["prio"]) >= 3)
	_react_queue.append({"text": text, "pose": pose, "prio": p})
	if not _react_showing:
		_next_say()


func _next_say() -> void:
	while not _react_queue.is_empty():
		var u: Dictionary = _react_queue.pop_front()
		if _react_stale(int(u["prio"])):
			continue  # 지금 더 높은 연출이 도는 중이면 오래된 칭찬은 버린다
		_react_showing = true
		if bottom_guide:
			_guide_label.text = _keep_words(str(u["text"]))  # 하단 배치: 감정 반응도 같은 대화창에 보인다
		else:
			_react_label.text = str(u["text"])
			_react_label.visible = true
		_react_left = REACT_HOLD_SEC
		if str(u["pose"]) != "":
			_play_pose(str(u["pose"]), TutorialGuidePose.anim_of(str(u["pose"])))
		return
	_react_showing = false
	_fail_lines = false
	_react_label.visible = false
	if bottom_guide and _guide_running and _step < _steps.size():
		_guide_label.text = _keep_words(_step_text(_steps[_step]))  # 반응이 끝나면 교육 안내로 돌아간다


## 단계 문구: 하단 배치는 짧은 문구 (text_bottom), 그 밖에는 기존 문구
## 상태별 안내 (TUT-V3-01-P05-R03 복합 단계): S07 정리 · S12 판매
func _dyn_copy(step: Dictionary) -> Dictionary:
	var kind := str(step.get("dyn", ""))
	var open := room_panel_visible()
	var carrying := not ItemManager.carried_ids.is_empty()
	if kind == "s12":
		if open:
			return {"text": "판매할 물건을 포탈로 끌어 넣자냥!", "keys": "drag"} if carrying else {"text": "팔 물건을 보자기로 꺼내 보자냥!", "keys": ""}
		return {"text": "오른쪽 위 판매 목록을 확인해 보자냥!", "keys": ""}
	return {}


func _step_text(step: Dictionary) -> String:
	if not bottom_guide:
		return str(step["text"])
	if step.has("dyn"):
		return str(_dyn_copy(step).get("text", step.get("text_bottom", step["text"])))
	if step.has("text_open") and room_panel_visible():
		return str(step["text_open"])
	return str(step.get("text_bottom", step["text"]))


## 하단 대화창 갱신: 무진행 3 · 6 · 9초 단계에 맞는 힌트 문구, 아니면 단계 문구. 바뀔 때만 다시 쓴다
func _refresh_guide(step: Dictionary) -> void:
	if not bottom_guide or _guide_label == null or _fail_lines:
		return
	var stage := 0
	if _idle >= IDLE_HINT_SEC:
		stage = 9
	elif _idle >= IDLE_PULSE_SEC:
		stage = 6
	elif _idle >= IDLE_KEY_SEC:
		stage = 3
	var text := _step_text(step)
	if stage > 0 and step.has("h%d" % stage):
		text = str(step["h%d" % stage])
	var keys := str(step.get("keys", ""))
	if step.has("keys_open") and room_panel_visible():
		keys = str(step["keys_open"])
	if step.has("dyn"):
		keys = str(_dyn_copy(step).get("keys", ""))
	var sig := text + "|" + keys
	if sig == _shown_guide:
		return
	_shown_guide = sig
	_guide_label.text = _keep_words(text)
	if _guide_keys != null:
		_guide_keys.show_keys(keys)


## 대기 단위가 지금 연출과 겹치는지: 더 높은 표정이 아직 움직이는 중이면 낮은 단위는 오래된 것으로 본다
func _react_stale(prio: int) -> bool:
	return _pose_tween != null and _pose_tween.is_valid() and _pose_tween.is_running() and TutorialGuidePose.priority_of(_pose) > prio


## 종료 시 가이드를 완전히 내린다: 연출 · 대사 · 지연 콜백 정리
func _stop_guide_visuals() -> void:
	_guide_gone = true
	if _pose_tween != null and _pose_tween.is_valid():
		_pose_tween.kill()
	_react_queue.clear()
	_react_showing = false
	if _react_label != null and is_instance_valid(_react_label):
		_react_label.visible = false
	if _guide_img != null and is_instance_valid(_guide_img):
		_guide_img.position = _guide_base
	if _guide != null and is_instance_valid(_guide):
		_guide.visible = false


func _play_pose(pose: String, anim: String) -> void:
	if _pose_tween != null and _pose_tween.is_valid():
		_pose_tween.kill()
	_pose = pose
	_guide_img.texture = TutorialGuidePose.texture_for(pose)
	_pose_tween = TutorialGuidePose.animate(_guide_img, _guide_base, anim)
	_tlog("POSE %s %s" % [pose, anim])


func _on_guide_next() -> void:
	_tlog("NEXT button pressed at step=%d" % _step)
	if _fail_lines and bottom_guide:  # 연출 도중 [다음]: 남은 대사가 재도전 안내를 덮지 않게 접는다
		_fail_lines = false
		_react_queue.clear()
		_react_showing = false
		_set_pose("G01")
	_step += 1
	_show_step()


# ----- 단계별 동작 -----

## 튜토리얼 긴급 퀘스트: 항상 회복약 1개. 첫 · 두 번째 도전 20초, 세 번째 이후 30초 (실습 전용)
func _spawn_potion_quest() -> void:
	_quest_kind = "potion_hp"
	_attempt += 1
	DungeonManager.spawn_quest_now({"quantity": 1, "line_max": 1, "time_limit": practice_limit(_attempt), "sp": 2, "fixed_lines": [{"item_kind": "potion_hp", "required": 1}]})


## 재도전: 직전에 실패한 요청 종류를 다시 낸다
func _retry_spawn() -> void:
	_ensure_exists("potion_hp")
	_spawn_potion_quest()


## 실습 긴급 요청 제한 시간 (n 번째 도전): 1 · 2 번째 20초, 3 번째 이후 30초
static func practice_limit(attempt: int) -> float:
	return PRACTICE_TIME_FIRST if attempt <= 2 else PRACTICE_TIME_LATER


## 튜토리얼 지원: 선반에 kind 아이템이 없으면 (이미 꺼냈거나 빠진 경우) 새로 만들어 선반에 넣는다
## 손에 들고 있거나 선반에 있으면 아무것도 하지 않는다. 칸이 없으면 바닥에 둔다
## F01: 자동 보충은 자동 행동 출처로 처리한다 (줍기·적재 효과음 · 직접 행동 집계 제외). 조기 반환에도 출처를 복원한다
func _ensure_on_shelf(kind: String) -> void:
	var prev := ItemManager.action_source
	ItemManager.action_source = "auto"
	_ensure_on_shelf_impl(kind)
	ItemManager.action_source = prev


func _ensure_on_shelf_impl(kind: String) -> void:
	if _carrying(kind) or _stored_kind(kind):
		return
	# 바닥에 있는 같은 종류 아이템이 있으면 그것을 쓰고, 없으면 새로 만든다
	var item: ItemInstance = null
	for id in ItemManager.items:
		var it: ItemInstance = ItemManager.items[id]
		if it.state == ItemInstance.State.INCOMING and it.data.item_id == kind:
			item = it
			break
	if item == null:
		item = add_item(load("res://data/items/%s.tres" % kind), shelves[0].position + Vector2(0, 60) * WorldView.k())
	if not ItemManager.try_pick_up(item, item.world_position):
		return
	for s in shelves:
		for slot in s.state.slot_count:
			if ItemManager.place_carried(item.instance_id, s.state, slot)["ok"]:
				_refresh()
				return


## 튜토리얼 마을 판매용: 같은 종류를 하나 더 선반에 넣는다 (보관 최소치 1개를 남기고 나머지를 팔 수 있게)
## F01: 판매 준비 보충도 자동 출처로 처리한다 (직접 행동 효과음 · 집계 제외)
func _store_new(kind: String) -> void:
	var prev := ItemManager.action_source
	ItemManager.action_source = "auto"
	_store_new_impl(kind)
	ItemManager.action_source = prev


func _store_new_impl(kind: String) -> void:
	var item := add_item(load("res://data/items/%s.tres" % kind), shelves[0].position + Vector2(0, 60) * WorldView.k())
	if not ItemManager.try_pick_up(item, item.world_position):
		return
	for s in shelves:
		for slot in s.state.slot_count:
			if ItemManager.place_carried(item.instance_id, s.state, slot)["ok"]:
				_refresh()
				return


## 선반(어느 칸이든)에 kind 아이템이 들어 있는지
func _stored_kind(kind: String) -> bool:
	for id in ItemManager.items:
		var it: ItemInstance = ItemManager.items[id]
		if it.state == ItemInstance.State.STORED and it.data.item_id == kind:
			return true
	return false


## 손에 든 아이템 중에 kind 가 있는지
func _carrying(kind: String) -> bool:
	for id in ItemManager.carried_ids:
		if ItemManager.items.has(id) and ItemManager.items[id].data.item_id == kind:
			return true
	return false


func _quest_done() -> bool:
	return DungeonManager.quests.quest != null and DungeonManager.quests.quest.status == Quest.Status.SUCCESS


## 튜토리얼: 마을 판매 시간을 99초에 묶어 둔다 (긴급 요청 시간은 실습 제한 시간을 그대로 쓴다)
func _freeze_timers() -> void:
	pass  # V2 P3: 판매 시간은 정식 계산식을 따른다


## 판매 연습이 끝나면 마을 판매를 닫는다 (시간이 줄지 않으므로 직접 끝낸다)
## R01: 완료 대사 진입 시 남은 보자기 · 선반 · 전달 패널을 기존 닫기 경로로 정리한다
func _close_leftover_panels() -> void:
	if inventory_open():
		close_inventory()


func _end_tutorial_village() -> void:
	if _ui != null and _ui.village != null and _ui.village.state == VillageFlow.State.SELL:
		_ui.village.finish_now()


func _start_sleep() -> void:
	DungeonManager.flow.begin_sleep()
	DungeonManager.flow.sleep_left = TUT_REST_SEC


func _on_tutorial_sell(r: Dictionary) -> void:
	# V2 P3: 1개 이상 실제 판매하면 교육 완료 조건 충족 (남은 목록은 강제 판매하지 않는다)
	if int(r.get("sold", 0)) > 0:
		_sell_ok = true


## 판매 목록을 다 비우지 못하고 마을 방문이 끝나면 잠들지 않고 마을 판매를 다시 연다 (튜토리얼에서는 수면을 한 번만 한다)
func _on_tutorial_village_done() -> void:
	if not _sell_ok and not completed:
		_ui.tutorial_reopen_village()


## 실습 종료 (자동 · 수동 · 건너뛰기 모두): 실습 모드 해제, 실습 중 쓰러짐 횟수는 정식 게임으로 넘기지 않는다
func _exit_tree() -> void:
	_set_first_item_highlight(null)
	if _pose_tween != null and _pose_tween.is_valid():
		_pose_tween.kill()
	if _guide_img != null and is_instance_valid(_guide_img):
		_guide_img.position = _guide_base
	DungeonManager.no_failures = false
	DungeonManager.failures.reset()
	if _ui != null and is_instance_valid(_ui):
		_ui._progress.visible = true  # 실습 HUD 제한 해제 (정식 화면은 기본 표시)
		_ui._quest_box.visible = false


## HUD 공개 순서 (실습 전용): 보자기 → 선반 → 요청 · 포탈 (요청 상자) → 긴급 타이머 (상단 진행 바) → 판매 · SP.
## 보자기와 선반은 조작에 필요하므로 항상 보인다. 요청 상자 · 진행 바만 단계에 따라 가린다
func _apply_hud() -> void:
	if _ui == null or not is_instance_valid(_ui):
		return
	_ui._quest_box.visible = _ui._quest_box.visible and _hud_level >= HUD_ORDER.find("request")
	_ui._progress.visible = _hud_level >= HUD_ORDER.find("urgent")
	# SP 표시는 판매 단계에 공개. 마을 판매 목록 (_quest_box) 은 판매 조작에 필요하므로 가리지 않는다 (조작 불능 방지 예외)
	if growth != null and is_instance_valid(growth) and growth.hud != null:
		growth.hud.visible = _hud_level >= HUD_ORDER.find("sell")
		growth.hud.position = TUT_SP_POS  # R01: 화면 가장자리에서 안쪽으로 (튜토리얼 전용, 일반 HUD 는 그대로)


## 긴급 요청 실패: 쓰러짐 (낙하) 은 DungeonManager 가 1회 처리한다. 여기서는 재정비 단계를 끼워 넣어 준비가 되면 다시 요청한다
func _on_quest_result(r: Dictionary) -> void:
	if r.get("result") == "failed" and _quest_kind != "" and not completed and not _quest_done() and DungeonManager.flow.state != DungeonFlow.State.GAME_OVER:
		# 실패: 울음 표정과 울음 대사 (2.4초) 를 한 단위로, 끝나면 격려 표정과 격려 대사를 한 단위로 바꾼다
		_text_allowed = true  # 실패는 감정 문구를 보여 준다 (지시서 R03 §3)
		_fail_lines = true  # PLAY-FIX-15 P02: 재도전 안내가 울음 · 격려 대사를 덮지 않는다
		_say("으아아악! 내 창고가아아!!", "G06")
		_say("괜찮다냥… 처음에는 다 그런 거다냥. 다시 해보자냥!", "G01")
		_insert_retry_steps()


## 재정비: 타이머 없이 멈춘 뒤 [다음] 으로 준비가 끝났음을 알리면 같은 회복약 요청을 다시 낸다 (새 물품 세트는 만들지 않는다)
func _insert_retry_steps() -> void:
	var next_attempt := _attempt + 1
	var ready_text := "요청이 실패했다냥! 용사님이 쓰러졌다옹. 바닥에 떨어진 물건을 정리하고, 준비가 되면 [b]다음[/b] 을 눌러 다시 요청을 받자옹."
	if next_attempt >= 3:
		ready_text += "\n[b]힌트:[/b] 요청받은 물건을 선반 창에서 보자기로 끌어 꺼낸 뒤, 포탈로 끌어 넣으면 된다냥."
	elif next_attempt == 2:
		ready_text += "\n[b]힌트:[/b] 요청받은 물건을 찾아보자옹."
	var goal := str(_steps[_step].get("goal", ""))  # TUT-PLAY-01-02 T03: 재도전 단계는 실패한 기준 단계의 목표 문구를 이어받는다
	var ready := {"info": true, "text": ready_text, "goal": goal, "text_bottom": "용사님이 쓰러졌다냥. 준비되면 다음을 눌러 보자냥!"}
	var retry := {"text": "다시 요청이 들어왔다냥! 요청받은 물건을 보자기로 꺼내 포탈로 전달해 보자옹.", "enter": func() -> void: _retry_spawn(), "check": func() -> bool: return _carrying(_quest_kind), "target": "potion_hp", "goal": goal}
	retry.merge(BOTTOM_COPY[8].duplicate())  # 회복약 요청 단계와 같은 3/6/9초 힌트
	retry["text_bottom"] = "다시 요청이 왔다냥! 회복약을 꺼내 보자냥!"
	_steps.insert(_step, retry)
	_steps.insert(_step, ready)
	_show_step()


## 튜토리얼 지원: 회복약이 어디에도 없을 때만 한 개 만든다 (바닥 · 선반 · 보자기에 있으면 아무것도 하지 않는다)
func _ensure_exists(kind: String) -> void:
	for id in ItemManager.items:
		if ItemManager.items[id].data.item_id == kind:
			return
	add_item(load("res://data/items/%s.tres" % kind), shelves[0].position + Vector2(0, 60) * WorldView.k())


## 아무 것에도 포커스가 없을 때 Tab 을 처음 누르면 건너뛰기 버튼으로 간다 (기본 포커스는 두지 않는다. Enter 는 포커스가 있을 때만 작동)
func _input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo or event.keycode != KEY_TAB:
		return
	if _skip_button == null or not _skip_button.visible or completed:
		return
	var vp := get_viewport()
	if vp.gui_get_focus_owner() != null:
		return
	_skip_button.grab_focus()
	vp.set_input_as_handled()


## 건너뛰기 버튼: 튜토리얼 완료와 같은 종료 경로를 쓴다 (보상 없음, 던전 1 로 한 번만 진입)
func _on_skip_pressed() -> void:
	_tlog("SKIP pressed at step=%d" % _step)
	_finish_tutorial(true)


func _finish_tutorial(skipped := false) -> void:
	if completed:
		return
	_guide_button.visible = false
	_skip_button.visible = false
	_guide_running = false
	completed = true
	_stop_guide_visuals()
	DungeonManager.failures.reset()  # 실습 중 쓰러짐은 정식 저장에 남기지 않는다
	SaveService.mark_tutorial_done()  # 완료 · 건너뛰기 모두 다음 새 게임의 자동 튜토리얼을 막는다
	if auto_return:
		# 완료 공지 없이 바로 다음 씬으로 (던전 1 또는 메인 메뉴). 멈춤은 풀고, 씬 전환은 프레임 끝에서 한다
		get_tree().paused = false
		_leave_tutorial.call_deferred()


## 던전 1 로 가는 경우: 튜토리얼이 남긴 판 저장이 있으면 지운 뒤 새 판을 연다 (정식 판에 튜토리얼 상태가 섞이지 않게)
func _leave_tutorial() -> void:
	var target := next_scene
	if target == GAME_SCENE:
		if SaveService.abandon_run():
			GameSession.continue_requested = false
			_reset_practice_state()
		else:
			SaveService.notice = "판 파일을 지우지 못해 던전 1 을 시작할 수 없어요. 메인 메뉴에서 다시 시도해 주세요"
			target = MENU_SCENE
			# 저장 포기가 실패해 메뉴로 돌아가면 연습 요청이 남아 사이렌 · 긴급 BGM 이 메뉴까지 이어진다 (TUT-06-S01 S03). 요청만 버린다
			DungeonManager.quests.clear_pending()
			DungeonManager.quests.quest = null
	get_tree().change_scene_to_file(target)


## 연습용 아이템 · 돈 · 던전 상태를 버리고 정식 판의 초기 상태로 돌린다 (메인 메뉴 새 게임과 같은 순서)
func _reset_practice_state() -> void:
	EconomyManager.reset_run()
	ItemManager.reset_run()
	DungeonManager.reset_run()


## P21: 1단계 (아이템 찾기) 동안 첫 아이템을 초록 외곽선으로 강조한다. 획득 · 단계 종료 · 화면 나가기 때 해제.
## 상태 기반이라 재진입 · 재시작에서도 잔류하지 않는다. 다른 기능의 외곽선 (찾기 스킬) 은 건드리지 않는다
const FIRST_ITEM_HIGHLIGHT_STEP := -1  # 최초 초록 강조 제거 (TUT-V3-01-P05-R02). 기능은 남겨 두고 단계를 끈다
var _hl_view: ItemView = null


func _update_first_item_highlight() -> void:
	var target: ItemView = null
	if _step == FIRST_ITEM_HIGHLIGHT_STEP and not tutorial_items.is_empty():
		var first: ItemInstance = tutorial_items[0]
		if first.state == ItemInstance.State.INCOMING and views.has(first.instance_id):
			var v = views[first.instance_id]
			if is_instance_valid(v):
				target = v
	_set_first_item_highlight(target)


func _set_first_item_highlight(view: ItemView) -> void:
	if _hl_view != null and _hl_view != view and is_instance_valid(_hl_view):
		_hl_view.set_find_outline(false)
	_hl_view = view
	if _hl_view != null:
		_hl_view.set_find_outline(true)


func _near_any_item() -> bool:
	for it in tutorial_items:
		if it.state == ItemInstance.State.INCOMING and player.position.distance_to(it.world_position) <= StorageService.pickup_range():
			return true
	return false


func _near_shelf0() -> bool:
	return StorageService.near_rect(player.position, shelves[0].bounds(), 1.0)


func _stored_count() -> int:
	var n := 0
	for it in tutorial_items:
		if it.state == ItemInstance.State.STORED:
			n += 1
	return n


## FIX-02-R01 P01: 나머지 단계 (_enter_rest 에서 입고한 물품) 가 모두 보자기에 있는지. 이미 보자기에 든 것은 한 번만 센다
func _rest_all_carried() -> bool:
	var rest := tutorial_items.slice(_rest_from)
	if rest.is_empty():
		return false
	for it in rest:
		if not ItemManager.carried_ids.has(it.instance_id):
			return false
	return true


## 나머지 단계 진입: 이 시점부터 입고한 물품만 완료 조건에 넣는다
func _enter_rest() -> void:
	_rest_from = tutorial_items.size()
	_spawn_rest_items()


func _all_stored() -> bool:
	return not tutorial_items.is_empty() and _stored_count() == tutorial_items.size()


## 디버그 로그 한 줄 (콘솔 + 파일)
func _tlog(msg: String) -> void:
	var line := "[TUTORIAL %s] %s" % [Time.get_time_string_from_system(), msg]
	print(line)
	var f: FileAccess = FileAccess.open(LOG_PATH, FileAccess.READ_WRITE) if FileAccess.file_exists(LOG_PATH) else FileAccess.open(LOG_PATH, FileAccess.WRITE)
	if f != null:
		f.seek_end()
		f.store_line(line)
		f.close()


## 단계 설명 요약 (BBCode 와 줄바꿈을 지운 앞부분)
func _short(step: Dictionary) -> String:
	var t: String = str(step.get("text", "(info)"))
	var plain := t.replace("[b]", "").replace("[/b]", "").replace("\n", " ")
	return "\"" + plain.substr(0, 40) + "\""


## 지금 게임 상태 (paused, 선반 패널, 던전 상태, 들고 있는 수, 선반 수, 증강 제안 열림)
func _state() -> String:
	var growth = find_child("GrowthUi", true, false)
	var offer_open: bool = growth != null and growth.get("_open") == true
	return "paused=%s panel=%s dungeon_state=%d carried=%d shelves=%d offer=%s village=%s" % [
		str(get_tree().paused), str(room_panel_visible()),
		DungeonManager.flow.state, ItemManager.carried_ids.size(), shelves.size(),
		str(offer_open), str(_ui._village_active if _ui != null else false)]


# ----- V2 단계 B: 상단 목표 · 무진행 힌트 (입력을 막지 않는 표시 전용) -----

## 상단 현재 목표 (화면 가운데 위). 입력을 막지 않는다
func _build_goal_banner() -> void:
	_goal_layer = CanvasLayer.new()
	_goal_layer.layer = 40
	add_child(_goal_layer)
	# TUT-UI-03: 목표 배너 승인 원화 (410×50, x435 y8). 9-slice 16px. 목표 문구는 중앙 정렬 23px
	var plate := NinePatchRect.new()
	plate.name = "goal-plate"
	plate.texture = load("res://assets/art/ui/tutorial/goal_plate.png")
	plate.patch_margin_left = 16
	plate.patch_margin_right = 16
	plate.patch_margin_top = 16
	plate.patch_margin_bottom = 16
	plate.position = Vector2(435, 8)
	plate.size = Vector2(410, 50)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_goal_layer.add_child(plate)
	_goal_label = Label.new()
	_goal_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_goal_label.position = Vector2(435, 8)
	_goal_label.size = Vector2(410, 50)
	_goal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_goal_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_goal_label.clip_text = true
	_goal_label.add_theme_font_size_override("font_size", 23)
	_goal_label.add_theme_color_override("font_color", Color(0.98, 0.93, 0.80))
	_goal_layer.add_child(_goal_label)
	_target_ring = Panel.new()
	_target_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_target_ring.size = Vector2(56, 56)
	var ring := StyleBoxFlat.new()
	ring.bg_color = Color(1, 0.9, 0.3, 0.0)
	ring.set_border_width_all(4)
	ring.border_color = Color(1, 0.85, 0.2, 0.95)
	ring.set_corner_radius_all(28)
	_target_ring.add_theme_stylebox_override("panel", ring)
	_target_ring.visible = false
	_goal_layer.add_child(_target_ring)
	_target_arrow = Label.new()
	_target_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_target_arrow.text = "▼"
	_target_arrow.add_theme_font_size_override("font_size", 28)
	_target_arrow.add_theme_color_override("font_color", Color(1, 0.9, 0.3))
	_target_arrow.visible = false
	_goal_layer.add_child(_target_arrow)
	# FIX-01 P03: 일시정지 · 메뉴가 열리면 힌트 링 · 화살표를 숨긴다. 이 감시자는 정지 중에도 돈다 (튜토리얼 노드 자체는 정지)
	var pause_watch := Timer.new()
	pause_watch.process_mode = Node.PROCESS_MODE_ALWAYS
	pause_watch.wait_time = 0.05
	pause_watch.timeout.connect(func() -> void:
		if get_tree().paused:
			_hide_target())
	add_child(pause_watch)
	pause_watch.start()


## 진행 signature (단계 번호 + 게임 상태) 가 바뀌면 무진행 시간을 0 으로 되돌린다.
## 일시정지 · 선반 창 · 판매 창이 열린 동안에는 무진행 시간을 세지 않는다
func _update_goal_and_idle(delta: float) -> void:
	if _goal_label == null:
		return
	if not _guide_running or _step >= _steps.size():
		_goal_label.text = ""
		_hide_target()
		return
	var step: Dictionary = _steps[_step]
	var sig := "%d|%s" % [_step, _state()]
	if sig != _idle_sig:
		_idle_sig = sig
		_idle = 0.0
		_idle_pulsed = false
		_hint_shown = false
	elif not get_tree().paused:
		_idle += delta  # 보자기 · 선반 창이 열려 있어도 정체 시간은 흐른다 (지시서 R03 §2)
	_refresh_guide(step)
	# 상단 명판: 총괄 확정 목표 문구 (대사는 대화창에만 표시)
	_goal_label.text = str(step.get("goal", ""))
	_target_kind = str(step.get("target", ""))
	# 두 번째 이후 긴급 도전은 대상을 바로 강조한다 (처음 도전은 무진행 5초 뒤)
	var instant := _target_kind == "potion_hp" and _attempt >= 2 and _quest_kind == "potion_hp"
	if _idle >= IDLE_HINT_SEC and not _hint_shown:
		_hint_shown = true
	elif _idle >= IDLE_PULSE_SEC and not _idle_pulsed:
		_idle_pulsed = true
		_pulse_guide()
	if _target_kind != "" and (instant or _idle >= IDLE_PULSE_SEC):
		_show_target(_target_kind, instant or _idle >= IDLE_HINT_SEC)
	else:
		_hide_target()


## 물품의 실제 위치 (FIX-02 P04): 화면에 실제로 보이는 아이템 칸의 가운데만 가리킨다.
## 바닥 (월드 노드의 전역 위치), 선반 창이 열린 동안의 선반 아이템 칸, 전달구역이 열린 동안의 보자기 아이템 칸.
## 선반 본체 · 보자기 패널 같은 빈 자리나 닫힌 창의 좌표는 쓰지 않는다 (잘못된 위치 표시 방지)
## 반환: {"where": "floor"|"shelf"|"carried"|"none", "screen": 화면 좌표 또는 Vector2.INF (보이지 않으면 INF)}
## 우선순위: 보자기 (전달구역 열림) > 선반 (선반 창 열림) > 바닥. 같은 종류가 여럿이면 보이는 쪽부터 고른다
func locate(kind: String) -> Dictionary:
	var found: Array = []  # [{"rank", "where", "screen"}]
	var vp := get_viewport()
	for id in ItemManager.items:
		var it: ItemInstance = ItemManager.items[id]
		if it.data.item_id != kind:
			continue
		if it.instance_id in ItemManager.carried_ids:
			found.append({"rank": 0, "where": "carried", "screen": _visible_cell_center(it.instance_id, "bag") if _zone_open_now() else Vector2.INF})
		elif it.state == ItemInstance.State.STORED:
			found.append({"rank": 1, "where": "shelf", "screen": _visible_cell_center(it.instance_id, "shelf")})
		elif it.state == ItemInstance.State.INCOMING and views.has(it.instance_id) and is_instance_valid(views[it.instance_id]):
			found.append({"rank": 2, "where": "floor", "screen": vp.get_canvas_transform() * views[it.instance_id].global_position})
	if found.is_empty():
		return {"where": "none", "screen": Vector2.INF}
	# 가장 우선인 위치를 쓴다. 그 자리가 지금 보이지 않으면 좌표는 비워 표시하지 않는다 (다른 자리를 대신 가리키지 않는다)
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["rank"] < b["rank"])
	return {"where": found[0]["where"], "screen": found[0]["screen"]}


## 전달구역이 열려 있는지 (보자기 대상 강조 조건)
func _zone_open_now() -> bool:
	return inventory != null and inventory.visible and inventory.zone_is_open()


## 창에 실제로 보이는 아이템 칸의 화면 가운데 (area: "bag" · "shelf" · "zone"). 없으면 INF
func _visible_cell_center(item_id: int, area: String) -> Vector2:
	if inventory == null or not inventory.visible:
		return Vector2.INF
	var cell: ItemSlot = inventory.visible_cell_of(item_id, area)
	if cell == null:
		return Vector2.INF
	return cell.get_global_rect().get_center()


## 대상 표시: 실제 화면 좌표에 링을 놓고, 필요하면 화살표를 위에 단다. 대상이 없거나 보이지 않으면 표시를 지운다
func _show_target(kind: String, arrow: bool) -> void:
	var loc := locate(kind)
	if loc["screen"] == Vector2.INF:
		_hide_target()
		return
	var at: Vector2 = loc["screen"]
	_target_ring.position = at - _target_ring.size * 0.5
	_target_ring.visible = true
	_target_arrow.position = at + Vector2(-14, -92)
	_target_arrow.visible = arrow


func _hide_target() -> void:
	if _target_ring != null:
		_target_ring.visible = false
	if _target_arrow != null:
		_target_arrow.visible = false


## 5초 무진행: 말풍선을 짧게 한 번 튕긴다 (입력 지연 없음)
func _pulse_guide() -> void:
	if _guide_panel == null:
		return
	_guide_panel.pivot_offset = _guide_panel.size * 0.5
	var tw := create_tween()
	tw.tween_property(_guide_panel, "scale", Vector2(1.05, 1.05), 0.12)
	tw.tween_property(_guide_panel, "scale", Vector2.ONE, 0.12)
