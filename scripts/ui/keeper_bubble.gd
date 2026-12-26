## 뚱냥이 관리인 말풍선 공통 컴포넌트 (UI-FEEDBACK-01-STEP-02).
## 기존 튜토리얼 대화창 자산 (dialogue_panel.png · dialogue_tail.png) 을 재사용한다. 기존 게임 이벤트에는 아직 연결하지 않는다 (STEP-03).
## 말풍선은 동시에 하나만 뜬다. 같은 대사가 뜨는 동안의 재호출은 무시해 수명이 늘어나지 않게 하고, 다른 대사는 즉시 교체한다.
## 떠 있는 대사보다 우선순위가 낮은 대사는 무시한다 (UI-FEEDBACK-02-R01: 바닥 한계 경고를 보관 거절 대사가 지우지 않게).
class_name KeeperBubble
extends Control

const LIFE_SEC := 1.5  # 등장 · 유지 · 퇴장을 모두 포함한 전체 수명
const FADE_IN_SEC := 0.15  # 짧은 페이드인
const FADE_OUT_SEC := 0.25  # 페이드아웃
const FONT_SIZE := 16
const MAX_WIDTH := 240.0  # 패널 전체 최대 너비
const PAD_X := 18.0  # 내용 좌우 여백 (튜토리얼 대화창과 동일)
const PAD_Y := 12.0
const NINE_MARGIN := 16  # 9-slice 원화 여백
const TAIL_SIZE := Vector2(50, 22)
const GAP := 6.0  # 캐릭터 가시 영역과 꼬리 끝 사이 간격 (목표 4~8px, 실측 7px)
const FALLBACK_FEET_OFFSET := 190.0  # feet 를 넘기지 않았을 때 머리 기준점 아래 캐릭터 높이 근사
const VIEW := Vector2(1280, 720)
## 레이어: SP 획득 연출 (z 22) 보다 항상 위. 동시 출력 시 SP 는 말풍선 뒤에 가려져도 위치를 바꾸지 않는다 (STEP-02-R02)
const BUBBLE_Z := 40
const SCREEN_MARGIN := 8.0
const TOP_MARGIN := 40.0  # 이보다 위로 올라가면 캐릭터 아래에 배치

var current_text := ""
var suppressed := false  # 보자기 개방 등 말풍선을 막아야 하는 상태
var current_priority := 0  # 떠 있는 대사의 우선순위 (0 일반, 1 중요 경고)
var _life := LIFE_SEC  # 떠 있는 대사의 전체 수명
var _age := 0.0
var _head := Vector2.ZERO
var _feet_y := 0.0  # 캐릭터 발밑 (하단 배치 기준)
var _below := false  # 캐릭터 아래 배치 여부 (꼬리는 위를 향한다)
var _panel: Panel
var _label: Label
var _tail: TextureRect


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = BUBBLE_Z
	visible = false
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	size = VIEW
	_panel = Panel.new()  # 컨테이너가 아닌 Panel: 크기를 계산한 그대로 유지한다
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxTexture.new()
	style.texture = load("res://assets/art/ui/tutorial/dialogue_panel.png")
	style.texture_margin_left = NINE_MARGIN
	style.texture_margin_right = NINE_MARGIN
	style.texture_margin_top = NINE_MARGIN
	style.texture_margin_bottom = NINE_MARGIN
	style.content_margin_left = PAD_X
	style.content_margin_right = PAD_X
	style.content_margin_top = PAD_Y
	style.content_margin_bottom = PAD_Y
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)
	_label = Label.new()
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_label.add_theme_font_size_override("font_size", FONT_SIZE)
	if FontService.bold != null:
		_label.add_theme_font_override("font", FontService.bold)
	_label.position = Vector2(PAD_X, PAD_Y)
	_panel.add_child(_label)
	_tail = TextureRect.new()
	_tail.name = "bubble-tail"
	_tail.texture = load("res://assets/art/ui/tutorial/dialogue_tail.png")
	_tail.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tail.stretch_mode = TextureRect.STRETCH_SCALE
	_tail.size = TAIL_SIZE
	_tail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tail)


## 대사를 띄운다. head 는 뚱냥이 보이는 머리 최상단의 기준점 (이 노드의 좌표계). 말풍선은 이 점 위에 놓인다.
## 막힌 상태 · 빈 문구면 아무것도 하지 않고 false. 같은 대사가 떠 있는 중이면 수명을 늘리지 않고 무시한다.
func say(text: String, head: Vector2, feet_y := NAN, priority := 0, life := LIFE_SEC) -> bool:
	var clean := text.strip_edges()
	if suppressed or clean == "" or (visible and priority < current_priority):
		return false
	_head = head
	_feet_y = feet_y if not is_nan(feet_y) else head.y + FALLBACK_FEET_OFFSET
	if visible and clean == current_text:
		return false
	current_text = clean
	current_priority = priority
	_life = life
	_label.text = clean
	_age = 0.0
	visible = true
	_layout()
	_apply_alpha()
	return true


## 캐릭터가 움직이면 매 프레임 기준점을 갱신한다. 말풍선이 떠 있을 때만 의미가 있다.
func follow(head: Vector2, feet_y := NAN) -> void:
	_head = head
	if not is_nan(feet_y):
		_feet_y = feet_y
	elif _feet_y == 0.0:
		_feet_y = head.y + FALLBACK_FEET_OFFSET
	if visible:
		_layout()


## 말풍선을 즉시 제거한다 (보자기 개방, 게임오버, 화면 전환).
func clear() -> void:
	current_text = ""
	current_priority = 0
	_age = 0.0
	visible = false


## 보자기 개방 등으로 막을 때: 떠 있는 말풍선을 즉시 지우고 새 말풍선도 막는다.
func set_suppressed(on: bool) -> void:
	suppressed = on
	if on:
		clear()


func is_showing() -> bool:
	return visible and current_text != ""


func _process(delta: float) -> void:
	if not visible:
		return
	_age += delta
	if _age >= _life:
		clear()
		return
	_apply_alpha()


func _apply_alpha() -> void:
	var a := 1.0
	if _age < FADE_IN_SEC:
		a = _age / FADE_IN_SEC
	elif _age > _life - FADE_OUT_SEC:
		a = maxf(0.0, (_life - _age) / FADE_OUT_SEC)
	modulate.a = clampf(a, 0.0, 1.0)


## 패널 크기 · 위치 · 꼬리 위치를 계산한다.
func _layout() -> void:
	var font: Font = _label.get_theme_font("font")
	var text_w := font.get_string_size(current_text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	var max_content := MAX_WIDTH - PAD_X * 2.0
	var content_w := minf(text_w, max_content)
	# 줄바꿈 후 높이를 폰트 기준으로 직접 계산해 라벨 최소 크기로 고정한다 (트리 밖 · 첫 프레임에도 같은 값)
	var text_h := font.get_multiline_string_size(current_text, HORIZONTAL_ALIGNMENT_LEFT, content_w, FONT_SIZE).y
	_label.custom_minimum_size = Vector2(content_w, text_h)
	_label.size = Vector2(content_w, text_h)
	var panel_size := Vector2(content_w + PAD_X * 2.0, text_h + PAD_Y * 2.0)
	_panel.size = panel_size

	# 위쪽 공간이 부족하면 캐릭터 아래에 둔다 (꼬리는 위를 향한다)
	_below = _head.y - GAP - panel_size.y < TOP_MARGIN
	var panel_y: float
	if _below:
		# 하단: 발밑 아래에 두고 꼬리는 위를 향해 발밑 (캐릭터 아래) 을 가리킨다
		panel_y = _feet_y + GAP + TAIL_SIZE.y - 2.0
	else:
		# 상단: 머리 최상단 위에 두고 꼬리는 아래를 향해 머리를 가리킨다
		panel_y = _head.y - GAP - TAIL_SIZE.y - panel_size.y + 2.0
	# 좌우는 화면 안으로 보정. 꼬리는 캐릭터 쪽을 가리키도록 패널 안쪽 범위로 제한한다
	var panel_x := clampf(_head.x - panel_size.x * 0.5, SCREEN_MARGIN, VIEW.x - SCREEN_MARGIN - panel_size.x)
	_panel.position = Vector2(panel_x, panel_y)
	var tail_x := clampf(_head.x - TAIL_SIZE.x * 0.5, panel_x + NINE_MARGIN, panel_x + panel_size.x - NINE_MARGIN - TAIL_SIZE.x)
	var tail_y := panel_y + panel_size.y - 2.0 if not _below else panel_y - TAIL_SIZE.y + 2.0
	_tail.position = Vector2(tail_x, tail_y)
	_tail.flip_v = _below
