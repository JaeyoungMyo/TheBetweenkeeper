# 도감: 아이템 · 스킬 · 증강을 아이콘 칸으로 보여 준다. 얻은 것은 그림과 이름, 얻지 않은 것은 "?" 칸 (이름도 나오지 않는다).
# 메인 메뉴 (도감 버튼) 와 메뉴 (P · ESC) 에서 연다. 방향키로 칸 고르기, Tab (또는 탭 버튼 클릭) 으로 탭 바꾸기, ESC · P 닫기.
# 칸을 마우스로 누르면 오른쪽 카드에 자세한 내용이 나온다.
class_name CodexPanel
extends Control

## EPILOGUE-01-P03: 엔딩 · 프롤로그 탭을 Story 탭 하나로 통합 (탭 4). 항목: 프롤로그 1 + 엔딩 8 + 에필로그 1
const TABS := ["아이템", "주문서", "스킬", "증강", "이야기"]  # 영어 설정에서는 UiText.EN 으로 Story 가 된다
## 주문서 탭: 효과 표 (효과 id, 이름, 설명). 발동하면 기록된다
const SCROLL_DESC := {
	"speed_x2": "30초 동안 이동 속도 2배",
	"pickup_range_x2": "20초 동안 줍기 범위 2배",
	"bag_light": "30초 동안 보자기 칸 +3",
	"floor_clear": "바닥 아이템을 선반에 정리한다",
	"sp_gain": "SP +3",
	"sp_random": "SP 1 ~ 10 무작위로 얻는다",
	"speed_half": "30초 동안 이동 속도 절반 (나쁜 효과)",
	"slow_pickup": "20초 동안 줍기 범위 절반 (나쁜 효과)",
}
const AUGMENT_ICON_DIR := "res://assets/art/icons/augment/"
## P14 R03 도감 프롤로그 · 엔딩 그림 (art/ui/codex_ending/<키>.png). 프롤로그 키는 PRO. 엔딩 9종 (G00 · N00 · H01~H05 · T00) 적용, 얻은 항목만 그림
const CODEX_ENDING_ICON_DIR := "res://assets/art/ui/codex/"
const CELL := 64.0
const COLUMNS := 9
const GOLD := Color(1, 0.92, 0.65)
const LAVENDER := Color(0.88, 0.84, 1.0)
const DIM := Color(0.6, 0.57, 0.7)
const LOCKED_DESC := "진엔딩을 처음 달성하면 열립니다."
## 증강 탭 (AUGMENT-GUIDE-01-STEP02-P01): 6열 × 7행 목록, 오른쪽은 빈 상세 영역
const AUG_TAB := 3
const AUG_FAMILIES := ["M", "C", "O", "D", "A", "R"]
const AUG_FAMILY_NAMES := ["이동(M)", "운반(C)", "정리(O)", "배송(D)", "마법(A)", "복구(R)"]
const AUG_GAP := 8.0
const AUG_LIST_W := 424.0  # 6 × 64 + 5 × 8
const AUG_LIST_H := 530.0  # 계열명 헤더 (약 26) + 7 × 64 + 6 × 8 = 496 을 담는 스크롤 높이
## 상세 패널: 상위 탭 아래로 내리고 하단 경계 (y 662) 는 유지한다 (높이 = 662 - 132)
const DETAIL_H := 530.0
const AUG_DETAIL_W := 752.0
## 증강 상세 가이드 콘텐츠 (AUGMENT-GUIDE-01-M01): 키는 증강 ID. 없는 증강은 카드 설명만 보인다
const GUIDE_DATA_PATH := "res://data/augments/augment_guide_v22.json"
const GUIDE_IMAGE_SIZE := Vector2(448, 252)
## 아이템 칸 묶음 순서 (category)
const ITEM_GROUPS := ["물약", "무기", "방어구", "장신구", "음식", "광물", "자연물", "전리품", "주문서"]
const OfferCard := preload("res://scripts/ui/augment_offer_card.gd")
const RARITY := {"normal": ["일반", Color(0.75, 0.75, 0.8)], "rare": ["희귀", Color(0.45, 0.7, 1.0)], "epic": ["전설", Color(0.85, 0.5, 1.0)]}

var _tab := 0
var _sel := 0
var _augments: Array = []
var _items: Array = []
## 던전별 새 아이템 (아이템 설명용, 한 번만 읽는다)
var _dungeons: Array = []
## 지금 탭의 칸: {"key", "got", "name", "tag", "tag_color", "desc", "tex", "drawn", "edge"} 와 칸 노드 ("cell")
var _entries: Array = []
var _bg: ColorRect
var _root: Control
var _summary: Label
var _tab_buttons: Array[Button] = []
var _scroll: ScrollContainer
var _list: VBoxContainer
var _d_icon: TextureRect
var _d_drawn: SkillIcon
var _d_q: Label
var _d_name: Label
var _d_tag: Label
var _d_tag_box: PanelContainer
var _d_desc: Label
var _d_desc_rich: RichTextLabel  # 증강 탭에서 발견한 증강의 설명 (숫자 금색). 다른 표시는 _d_desc
## 다시 보기 (메인 메뉴에서만 켠다: 게임 중 도감은 판 상태를 두고 나갈 수 없다)
var allow_replay := false
var _replay_btn: Button
var _replay_special_btn: Button
var _replay_note: Label
var _detail_card: PanelContainer
var _detail_box: VBoxContainer
var _aug_filler: Control  # 증강 탭: 빈 상세 영역 (뒤로 버튼을 아래로 민다)
var _back_btn: Button
var _guides: Dictionary = {}
var _aug_guide: VBoxContainer
var _aug_icon: TextureRect
var _aug_name: Label
var _aug_tag: Label
var _aug_effect: Label
var _aug_image: TextureRect
var _aug_tip: Label
var _aug_warning: Label
## GIF 유형 가이드: 프레임을 타이머로 넘긴다 (Godot 은 GIF 를 직접 재생하지 않는다)
var _aug_timer: Timer
var _aug_frames: Array[Texture2D] = []
var _aug_frame := 0
var _hint: Label
const ENDING_SCENE := "res://scenes/ending/ending.tscn"
const STORY_TAB := 4
const STORY_GROUP := "이야기"
const FRAGMENT_GROUP := "아공간 조각"
const PROLOGUE_ID := "PRO"
const EPILOGUE_ID := "EPI"
## 프롤로그 다시보기 (P-05): 읽기 전용. 시청 표시 · 진행과 무관하게 항상 연다. 재생기는 도감 위에 겹쳐 띄우고 끝나면 제거한다
const PROLOGUE_SCENE := "res://scenes/prologue/prologue.tscn"
const PROLOGUE_TIMELINE := "res://scripts/prologue/prologue_player.gd"
var _playing := false
var _d_prologue: Label
## 닫힌 프레임 (같은 프레임에 메뉴가 P 입력을 다시 받아 열리지 않도록)
var closed_frame := -1
signal closed


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bg = ColorRect.new()
	_bg.color = Color(0.07, 0.06, 0.1, 1.0)
	_bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_bg)
	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	# 위: 제목 · 상위 탭 (모든 카테고리에서 같은 위치 · 크기). 아래: 칸 목록 (왼쪽) 과 상세 패널 (오른쪽)
	var row := VBoxContainer.new()
	row.position = Vector2(36, 20)
	row.add_theme_constant_override("separation", 10)
	_root.add_child(row)
	var left := row
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 24)
	left.add_child(head)
	head.add_child(_label("도감", 28, GOLD))
	_summary = _label("", 18, LAVENDER)
	_summary.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_summary)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	left.add_child(tabs)
	for i in TABS.size():
		var b := Button.new()
		b.text = TABS[i]
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(120, 40)
		b.add_theme_font_size_override("font_size", 18)
		b.pressed.connect(_set_tab.bind(i))
		tabs.add_child(b)
		_tab_buttons.append(b)
	var content := HBoxContainer.new()
	content.add_theme_constant_override("separation", 32)
	row.add_child(content)
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(COLUMNS * CELL + (COLUMNS - 1) * 10 + 40, 540)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.focus_mode = Control.FOCUS_NONE
	content.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 8)
	_scroll.add_child(_list)

	# 오른쪽: 고른 칸의 카드
	var card := PanelContainer.new()
	_detail_card = card
	card.custom_minimum_size = Vector2(360, DETAIL_H)
	card.add_theme_stylebox_override("panel", _flat(Color(0.14, 0.1, 0.2), Color(0.62, 0.46, 0.22), 3, 16, 18))
	content.add_child(card)
	var d := VBoxContainer.new()
	_detail_box = d
	d.add_theme_constant_override("separation", 8)
	card.add_child(d)
	var frame := PanelContainer.new()
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	frame.add_theme_stylebox_override("panel", _flat(Color(0.24, 0.17, 0.36), Color(0.9, 0.72, 0.35), 3, 14, 10))
	d.add_child(frame)
	_d_icon = TextureRect.new()
	_d_icon.custom_minimum_size = Vector2(96, 96)
	_d_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_d_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_d_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	frame.add_child(_d_icon)
	_d_drawn = SkillIcon.new()
	_d_drawn.size = Vector2(96, 96)
	_d_drawn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_d_icon.add_child(_d_drawn)
	_d_q = _label("?", 56, DIM)
	_d_q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_d_q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_d_q.size = Vector2(96, 96)
	_d_icon.add_child(_d_q)
	_d_prologue = _label("프롤로그", 18, GOLD)
	_d_prologue.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_d_prologue.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_d_prologue.size = Vector2(96, 96)
	_d_prologue.visible = false
	_d_icon.add_child(_d_prologue)
	_d_name = _label("", 24, GOLD)
	_d_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d.add_child(_d_name)
	var tag_row := CenterContainer.new()
	d.add_child(tag_row)
	_d_tag_box = PanelContainer.new()
	tag_row.add_child(_d_tag_box)
	_d_tag = _label("", 14, LAVENDER)
	_d_tag_box.add_child(_d_tag)
	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 2)
	rule.color = Color(0.5, 0.38, 0.2)
	d.add_child(rule)
	_d_desc = _label("", 18, LAVENDER)
	_d_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_d_desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	d.add_child(_d_desc)
	_d_desc_rich = RichTextLabel.new()
	_d_desc_rich.bbcode_enabled = true
	_d_desc_rich.scroll_active = false
	_d_desc_rich.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_d_desc_rich.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_d_desc_rich.add_theme_font_size_override("normal_font_size", 18)
	_d_desc_rich.add_theme_color_override("default_color", LAVENDER)
	_d_desc_rich.visible = false
	d.add_child(_d_desc_rich)
	# 줄 간격은 기존 설명 칸과 같게 (RichTextLabel 기본값은 더 좁다)
	_d_desc_rich.add_theme_constant_override("line_separation", _d_desc.get_theme_constant("line_spacing"))
	_replay_btn = _replay_button("다시 보기", false)
	d.add_child(_replay_btn)
	_replay_special_btn = _replay_button("특별판 다시 보기", true)
	d.add_child(_replay_special_btn)
	_replay_note = _label("", 14, DIM)
	_replay_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d.add_child(_replay_note)
	var hint := _label("방향키 칸 고르기 · Tab 탭 바꾸기\n칸 · 탭은 마우스로도 누를 수 있다", 13, DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint = hint
	d.add_child(hint)
	_guides = _load_guides()
	_aug_guide = _build_aug_guide()
	d.add_child(_aug_guide)
	_aug_filler = Control.new()
	_aug_filler.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_aug_filler.visible = false
	d.add_child(_aug_filler)
	var back := Button.new()
	_back_btn = back
	back.text = "뒤로 (ESC)"
	back.focus_mode = Control.FOCUS_NONE
	back.custom_minimum_size = Vector2(160, 40)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(_close)
	d.add_child(back)
	visible = false


func show_panel() -> void:
	# 열 때마다 화면 전체로 다시 맞춘다 (메뉴 안에 놓일 때 크기가 0 으로 남는 경우를 막는다)
	_fit_to_viewport()
	_items = _all_items().filter(func(d: ItemData) -> bool: return String(d.item_id) != ScrollEffects.SCROLL_ITEM_ID)  # 주문서는 주문서 탭에
	_augments = _load_augments()
	show()
	# 뒤에 있던 메뉴 버튼의 포커스를 풀어야 방향키가 도감 칸만 움직인다
	get_viewport().gui_release_focus()
	_set_tab(0)


## 화면 전체를 덮는다. 메뉴 안에서는 앵커 크기가 0 으로 남을 수 있어 실제 크기를 직접 준다
func _fit_to_viewport() -> void:
	var vp := get_viewport_rect().size
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = vp
	_bg.position = Vector2.ZERO
	_bg.size = vp
	# 가운데 정렬: 왼쪽 목록 + 카드 너비
	# 패널 전체 폭은 탭과 무관하게 고정 (탭 위치가 카테고리마다 움직이지 않도록). 증강 탭의 폭과 같다
	var w := AUG_LIST_W + 32 + AUG_DETAIL_W
	_root.position = Vector2(maxf(0.0, (vp.x - w) / 2.0 - 36.0), maxf(0.0, (vp.y - 680.0) / 2.0))


func _set_tab(i: int) -> void:
	_tab = i
	_sel = 0
	refresh()
	_fit_to_viewport()


## 증강 상세 패널 (해금된 증강만): 아이콘 · 이름 · 등급 · 효과 설명, 가이드가 있으면 이미지 · 활용 팁 · 주의
func _build_aug_guide() -> VBoxContainer:
	var g := VBoxContainer.new()
	g.add_theme_constant_override("separation", 8)
	g.visible = false
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	g.add_child(top)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", _flat(Color(0.24, 0.17, 0.36), Color(0.9, 0.72, 0.35), 3, 12, 6))
	top.add_child(frame)
	_aug_icon = TextureRect.new()
	_aug_icon.custom_minimum_size = Vector2(64, 64)
	_aug_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_aug_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_aug_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(_aug_icon)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 4)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(info)
	_aug_name = _label("", 24, GOLD)
	info.add_child(_aug_name)
	_aug_tag = _label("", 14, LAVENDER)
	info.add_child(_aug_tag)
	_aug_effect = _label("", 18, LAVENDER)
	_aug_effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(_aug_effect)
	_aug_image = TextureRect.new()
	_aug_image.custom_minimum_size = GUIDE_IMAGE_SIZE
	_aug_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_aug_image.stretch_mode = TextureRect.STRETCH_SCALE
	_aug_image.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_aug_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.add_child(_aug_image)
	_aug_tip = _label("", 18, LAVENDER)
	_aug_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	g.add_child(_aug_tip)
	_aug_warning = _label("", 18, Color(1, 0.8, 0.6))
	_aug_warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	g.add_child(_aug_warning)
	_aug_image.visible = false
	_aug_tip.visible = false
	_aug_warning.visible = false
	_aug_timer = Timer.new()
	_aug_timer.timeout.connect(_next_aug_frame)
	g.add_child(_aug_timer)
	return g


## 해금된 증강만 보인다. 미획득은 이름 · 설명 없이 빈 영역
func _show_aug_guide(e: Dictionary) -> void:
	_stop_aug_anim()
	var got := bool(e.get("got", false))
	_aug_guide.visible = got
	if not got:
		# 미획득: 이전 증강의 이름 · 그림이 남지 않게 비운다
		_aug_name.text = ""
		_aug_tag.text = ""
		_aug_effect.text = ""
		_aug_icon.texture = null
		_aug_image.visible = false
		_aug_tip.visible = false
		_aug_warning.visible = false
		return
	var g: Dictionary = _guides.get(str(e.get("key", "")), {})
	_aug_icon.texture = e.get("tex")
	_aug_name.text = str(e.get("name", ""))
	_aug_tag.text = str(e.get("tag", ""))
	_aug_tag.add_theme_color_override("font_color", e.get("tag_color", LAVENDER))
	_aug_effect.text = str(g.get("effect_desc", e.get("desc", "")))
	var img := str(g.get("image", ""))
	_aug_image.visible = img != ""
	if img != "":
		_aug_image.texture = load(img)
	_start_aug_anim(g)
	var tip := str(g.get("usage_tip", ""))
	_aug_tip.visible = tip != ""
	_aug_tip.text = "▸ 활용 팁: " + tip
	var warn := str(g.get("warning", ""))
	_aug_warning.visible = warn != ""
	_aug_warning.text = "※ 주의: " + warn


## 프레임이 2장 이상인 가이드는 첫 프레임부터 반복 재생한다. 불러오지 못하면 대체 이미지 (image) 를 그대로 둔다
func _start_aug_anim(g: Dictionary) -> void:
	for path in g.get("frames", []):
		var tex := load(str(path)) as Texture2D
		if tex == null:
			_aug_frames.clear()
			return
		_aug_frames.append(tex)
	if _aug_frames.size() < 2:
		return
	_aug_image.texture = _aug_frames[0]
	_aug_timer.start(float(g.get("frame_ms", 100)) / 1000.0)


func _stop_aug_anim() -> void:
	if _aug_timer != null:
		_aug_timer.stop()
	_aug_frames.clear()
	_aug_frame = 0


func _next_aug_frame() -> void:
	if _aug_frames.is_empty() or not _aug_image.is_visible_in_tree():
		_stop_aug_anim()
		return
	_aug_frame = (_aug_frame + 1) % _aug_frames.size()
	_aug_image.texture = _aug_frames[_aug_frame]


## 증강 상세 콘텐츠 데이터 (키가 _ 로 시작하는 설명 항목은 뺀다)
func _load_guides() -> Dictionary:
	var out := {}
	var data = JSON.parse_string(FileAccess.get_file_as_string(GUIDE_DATA_PATH))
	if data is Dictionary:
		for k in data:
			if not str(k).begins_with("_"):
				out[str(k)] = data[k]
	return out


func _is_aug() -> bool:
	return _tab == AUG_TAB


func _left_width() -> float:
	return AUG_LIST_W if _is_aug() else COLUMNS * CELL + (COLUMNS - 1) * 10 + 40


func _card_width() -> float:
	return AUG_DETAIL_W if _is_aug() else 360.0


## 증강 탭은 목록 424px · 빈 상세 영역 (탭 버튼도 좁게). 다른 탭은 기존 크기 그대로
func _apply_tab_layout() -> void:
	_stop_aug_anim()
	var aug := _is_aug()
	_scroll.custom_minimum_size = Vector2(_left_width(), AUG_LIST_H if aug else DETAIL_H)
	_detail_card.custom_minimum_size = Vector2(_card_width(), DETAIL_H)
	for c in _detail_box.get_children():
		if c == _aug_guide:
			c.visible = false  # 가이드는 고른 증강에 따라 _show_aug_guide 가 정한다
			continue
		c.visible = (c == _back_btn or c == _aug_filler) if aug else true
	_aug_filler.visible = aug


## 탭과 요약, 칸 목록을 현재 기록에 맞춰 다시 만든다
func refresh() -> void:
	_apply_tab_layout()
	for i in _tab_buttons.size():
		var on := i == _tab
		var b := _tab_buttons[i]
		for st in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(st, _flat(Color(0.36, 0.26, 0.6) if on else Color(0.16, 0.13, 0.22), Color(1, 0.9, 0.55) if on else Color(0.35, 0.3, 0.45), 2, 10, 6))
		b.add_theme_color_override("font_color", GOLD if on else LAVENDER)
		b.add_theme_color_override("font_hover_color", GOLD)
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_entries = _build_entries()
	if _is_aug():
		_entries = _augment_grid_order(_entries)
	for k in _entries.size():
		_entries[k]["index"] = k
	var got := _entries.filter(func(e: Dictionary) -> bool: return e["got"]).size()
	_summary.text = "%s  %d / %d  (남은 %d)" % [TABS[_tab], got, _entries.size(), _entries.size() - got]
	if _tab == STORY_TAB:
		_summary.text = tr(STORY_GROUP) + "  " + EndingCodex.summary(EndingCodex.view_owned(MetaService.codex_endings), MetaService.ending_fragments)
	if _is_aug():
		_build_augment_grid()
		_scroll.scroll_vertical = 0
		_select(clampi(_sel, 0, maxi(0, _entries.size() - 1)))
		return
	# 묶음 (아이템은 종류별, 나머지는 한 묶음) 마다 제목과 칸 격자
	var groups: Array = []
	for e: Dictionary in _entries:
		if groups.is_empty() or groups[-1][0] != e["group"]:
			groups.append([e["group"], []])
		groups[-1][1].append(e)
	for g in groups:
		if str(g[0]) != "":
			_list.add_child(_label(str(g[0]), 15, DIM))
		var grid := GridContainer.new()
		grid.columns = COLUMNS
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 10)
		_list.add_child(grid)
		for e: Dictionary in g[1]:
			e["cell"] = _cell(e, int(e["index"]))
			grid.add_child(e["cell"])
	_scroll.scroll_vertical = 0
	_select(clampi(_sel, 0, maxi(0, _entries.size() - 1)))


## 증강 칸 순서를 화면 행 순서 (1행 M01 C01 O01 D01 A01 R01 ...) 로 바꾼다. 방향키 ←→ 가 줄을 따라 움직이게 한다
func _augment_grid_order(list: Array) -> Array:
	var out: Array = []
	for r in 7:
		for f in AUG_FAMILIES:
			var id := "%s%02d" % [f, r + 1]
			for e: Dictionary in list:
				if str(e["key"]) == id:
					out.append(e)
	return out


## 증강 목록: 계열 여섯 열, 각 열에 계열명 헤더와 7칸 (64px 칸, 8px 간격)
func _build_augment_grid() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(AUG_GAP))
	for c in AUG_FAMILIES.size():
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 6)
		var head := _label(AUG_FAMILY_NAMES[c], 15, GOLD)
		head.custom_minimum_size = Vector2(CELL, 0)
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(head)
		var grid := GridContainer.new()
		grid.columns = 1
		grid.add_theme_constant_override("h_separation", int(AUG_GAP))
		grid.add_theme_constant_override("v_separation", int(AUG_GAP))
		col.add_child(grid)
		for e: Dictionary in _entries:
			if str(e["key"]).begins_with(AUG_FAMILIES[c]):
				e["cell"] = _cell(e, int(e["index"]))
				grid.add_child(e["cell"])
		row.add_child(col)
	_list.add_child(row)


func _build_entries() -> Array:
	var out: Array = []
	match _tab:
		0:
			var sorted := _items.duplicate()
			sorted.sort_custom(func(a: ItemData, b: ItemData) -> bool:
				var ga := ITEM_GROUPS.find(a.category)
				var gb := ITEM_GROUPS.find(b.category)
				if ga != gb:
					return ga < gb
				# 같은 분류 안에서는 처음 나오는 던전 순서 (잡템은 던전 테마별로 모인다), 같으면 이름순
				var da := _first_dungeon(String(a.item_id))
				var db := _first_dungeon(String(b.item_id))
				return a.display_name < b.display_name if da == db else da < db)
			for d: ItemData in sorted:
				var got := String(d.item_id) in MetaService.codex_items
				out.append({"key": String(d.item_id), "got": got, "group": d.category, "name": d.display_name,
					"tag": d.category, "tag_color": LAVENDER, "desc": _item_desc(String(d.item_id)), "tex": d.icon(), "smooth": true, "drawn": "", "edge": Color(0.78, 0.6, 0.3)})
		1:
			for e: Dictionary in ScrollEffects.EFFECTS:
				var sid := str(e["id"])
				var sgot := sid in MetaService.codex_scrolls
				var sname := str(e["name"])
				out.append({"key": sid, "got": sgot, "group": "", "name": sname,
					"tag": "주문서 · 좋은 효과" if bool(e["good"]) else "주문서 · 나쁜 효과", "tag_color": Color(1, 0.84, 0.3) if bool(e["good"]) else Color(1, 0.45, 0.38),
					"desc": SCROLL_DESC.get(sid, ""), "tex": _magic_tex(sid), "drawn": "", "name_only": _magic_tex(sid) == null, "edge": Color(0.78, 0.6, 0.3)})
		2:
			for s: Dictionary in MetaService.SKILLS:
				var id := str(s["id"])
				var got := id in MetaService.codex_skills or MetaService.level(id) > 0
				var effects: Array = s.get("effects", [])
				var active := str(s["kind"]) != "passive"
				out.append({"key": id, "got": got, "group": "", "name": str(s["name"]),
					"tag": "액티브 스킬" if active else "패시브 스킬", "tag_color": Color(0.7, 0.85, 1) if active else Color(0.7, 1, 0.7),
					"desc": "\n".join(effects.map(func(x: Variant) -> String: return "· " + str(x))), "tex": _png(id), "drawn": id, "edge": Color(0.78, 0.6, 0.3)})
		3:
			for a: Dictionary in _augments:
				var id := str(a["id"])
				var r: Array = RARITY.get(str(a.get("rarity", "normal")), RARITY["normal"])
				out.append({"key": id, "got": id in MetaService.codex_augments, "group": "", "name": str(a["name"]),
					"tag": "증강 · %s" % r[0], "tag_color": r[1], "desc": str(a.get("desc", "")), "markup": OfferCard.highlight_numbers(str(a.get("desc", ""))), "tex": _augment_tex(id), "drawn": "", "name_only": _augment_tex(id) == null, "edge": r[1]})
		STORY_TAB:
			# 프롤로그 1 → 엔딩 8종 → 에필로그 1 (이야기 묶음). 아공간 조각 5종은 뒤에 따로 묶는다. 조회만 한다 (지급 · 수집 없음)
			out.append({"kind": "prologue", "id": PROLOGUE_ID, "key": PROLOGUE_ID, "got": true, "group": STORY_GROUP, "name": "프롤로그",
				"tag": "언제든 다시 볼 수 있어요", "tag_color": LAVENDER, "desc": "", "tex": _codex_ending_tex(PROLOGUE_ID), "drawn": "",
				"name_only": true, "cell": "프롤로그", "edge": Color(0.78, 0.6, 0.3)})
			var epilogue_added := false
			for x: Dictionary in EndingCodex.entries(EndingCodex.view_owned(MetaService.codex_endings), MetaService.ending_fragments):
				var is_frag := str(x["kind"]) == "fragment"
				if is_frag and not epilogue_added:
					out.append(_epilogue_entry())
					epilogue_added = true
				var got := bool(x["got"])
				var shown := str(x["name"]) if got else "???"  # R05: 미획득 조각 이름도 가린다
				var desc := str(x["hint"])
				if got and is_frag:
					desc = str(x["monologue"])
				# R04: 엔딩 8종과 아공간 조각 5종을 카테고리 제목으로 나눠 배치한다 (아이템 도감과 같은 방식)
				out.append({"kind": str(x["kind"]), "id": str(x["id"]), "key": str(x["id"]), "got": got, "group": FRAGMENT_GROUP if is_frag else STORY_GROUP, "name": shown,
					"tag": "아공간 조각" if is_frag else "엔딩", "tag_color": LAVENDER, "desc": desc,
					"cell": shown, "tex": _codex_ending_tex(str(x["id"])), "drawn": "", "name_only": true, "edge": Color(0.78, 0.6, 0.3)})
			if not epilogue_added:
				out.append(_epilogue_entry())
	return out


## 에필로그 항목: 진엔딩 (T00) 을 처음 달성하면 열린다. 미해금은 ??? (그림 · 이름 · 설명 없음, 재생 불가)
func _epilogue_entry() -> Dictionary:
	var got := "T00" in EndingCodex.view_owned(MetaService.codex_endings)
	return {"kind": "epilogue", "id": EPILOGUE_ID, "key": EPILOGUE_ID, "got": got, "group": STORY_GROUP,
		"name": "에필로그" if got else "???", "tag": "언제든 다시 볼 수 있어요" if got else "아직 발견하지 못했어요",
		"tag_color": LAVENDER if got else DIM, "desc": "", "tex": _codex_ending_tex(EPILOGUE_ID) if got else null, "drawn": "",
		"cell": "에필로그" if got else "???", "name_only": true, "edge": Color(0.78, 0.6, 0.3)}


## 아이템이 처음 들어오는 던전 번호 (없으면 99, 주문서 등)
func _first_dungeon(id: String) -> int:
	_load_dungeons()
	for dg: Dictionary in _dungeons:
		if id in (dg.get("items", []) as Array):
			return int(dg["no"])
	return 99


func _load_dungeons() -> void:
	if _dungeons.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/dungeons/dungeon_items.json"))
		_dungeons = parsed.get("dungeons", []) if parsed is Dictionary else []


## 아이템 설명: 입고되는 던전 (dungeon_items.json 의 items). 주문서는 어디서나 드물게
func _item_desc(id: String) -> String:
	if id == "scroll":
		return "어느 던전에서나 아주 드물게 들어온다. 집으면 바로 효과가 난다."
	_load_dungeons()
	var names := PackedStringArray()
	for dg: Dictionary in _dungeons:
		if id in (dg.get("items", []) as Array):
			names.append("%d %s" % [int(dg["no"]), str(dg["name"])])
	if names.is_empty():
		return "창고에 들어오는 아이템."
	return "들어오는 던전: %s" % " · ".join(names)


## 주문서 효과 아이콘 (아이콘 파일이 없는 효과는 null: 칸에 이름을 쓴다)
func _magic_tex(id: String) -> Texture2D:
	var file := str(MagicIcon.ICON_FILES.get(id, ""))
	var p := MagicIcon.ICON_DIR + file + ".png"
	return load(p) if file != "" and ResourceLoader.exists(p) else null


## V2.2 증강 그림: 오퍼 카드와 같은 폴더 (assets/art/icons/augment/<id 소문자>.png). 없으면 이름만 보인다
func _augment_tex(id: String) -> Texture2D:
	var p := AUGMENT_ICON_DIR + id.to_lower() + ".png"
	return load(p) if ResourceLoader.exists(p, "Texture2D") else null


## 엔딩 · 프롤로그 그림 (없으면 null: 칸에 이름을 쓴다). 칸과 상세 패널은 얻은 항목에만 이 그림을 쓴다
func _codex_ending_tex(key: String) -> Texture2D:
	var p := CODEX_ENDING_ICON_DIR + key.to_lower() + ".png"
	return load(p) if ResourceLoader.exists(p, "Texture2D") else null


## 스킬 그림: 스킬북과 같은 공급원 (SkillPanel.icon_path)
func _png(id: String) -> Texture2D:
	if id == "" or not (SkillPanel.ICON_FILES.has(id) or SkillPanel.ICON_NUMBERS.has(id)):
		return null
	var p := SkillPanel.icon_path(id)
	return load(p) if ResourceLoader.exists(p) else null


## 칸 하나: 얻었으면 그림, 아니면 "?"
func _cell(e: Dictionary, index: int) -> Panel:
	var p := Panel.new()
	p.custom_minimum_size = Vector2(CELL, CELL)
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			get_viewport().gui_release_focus()  # OBS-07: 칸을 누르면 다시 보기 버튼 포커스를 놓아 방향키로 목록을 움직일 수 있게 한다
			_select(index))
	if e["got"]:
		var tex: Texture2D = e["tex"]
		if tex != null:
			var t := TextureRect.new()
			t.texture = tex
			t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			t.texture_filter = ItemData.FILTER if e.get("smooth", false) else CanvasItem.TEXTURE_FILTER_NEAREST
			t.position = Vector2(10, 10)
			t.size = Vector2(CELL - 20, CELL - 20)
			t.mouse_filter = Control.MOUSE_FILTER_IGNORE
			p.add_child(t)
		elif bool(e.get("name_only", false)):
			var nm := _label(str(e.get("cell", e["name"])), 16, GOLD)
			nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			nm.size = Vector2(CELL, CELL)
			p.add_child(nm)
		elif str(e["drawn"]) != "":
			var ic := SkillIcon.new()
			ic.position = Vector2(10, 10)
			ic.size = Vector2(CELL - 20, CELL - 20)
			ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			p.add_child(ic)
			ic.set_kind(str(e["drawn"]), GOLD)
	else:
		var q := _label("?", 26, Color(0.4, 0.37, 0.48))
		q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		q.size = Vector2(CELL, CELL)
		p.add_child(q)
	return p


func _select(i: int) -> void:
	if _entries.is_empty():
		_sel = 0
		_show_detail({})
		return
	_sel = clampi(i, 0, _entries.size() - 1)
	for k in _entries.size():
		var e: Dictionary = _entries[k]
		var got: bool = e["got"]
		var fill := Color(0.24, 0.17, 0.36) if got else Color(0.11, 0.09, 0.15)
		var edge: Color = e["edge"] if got else Color(0.28, 0.25, 0.34)
		if k == _sel:
			edge = Color(1, 0.95, 0.6)
		(e["cell"] as Panel).add_theme_stylebox_override("panel", _flat(fill, edge, 4 if k == _sel else 2, 12, 0))
	call_deferred("_scroll_to", _entries[_sel]["cell"])
	_show_detail(_entries[_sel])


## 고른 칸이 보이게 스크롤한다 (탭을 바꿔 칸이 없어졌으면 건너뛴다)
func _scroll_to(cell: Control) -> void:
	if is_instance_valid(cell) and cell.is_inside_tree() and _list.is_ancestor_of(cell):
		_scroll.ensure_control_visible(cell)


func _show_detail(e: Dictionary) -> void:
	if _is_aug():
		# 증강 탭 오른쪽: 이전 탭의 설명이 남지 않게 지우고, 고른 증강의 상세를 보인다
		_d_desc.visible = false
		_d_desc_rich.visible = false
		_d_desc_rich.text = ""
		_show_aug_guide(e)
		return
	var rich: bool = e.get("got", false) and e.has("markup")
	_d_desc.visible = not rich
	_d_desc_rich.visible = rich
	_d_desc_rich.text = str(e["markup"]) if rich else ""
	if _tab == STORY_TAB:
		match str(e.get("kind", "")):
			"prologue":
				_show_prologue_detail()
			"epilogue":
				_show_epilogue_detail(e)
			_:
				_show_ending_detail(e)
		return
	_update_replay({})
	_d_prologue.visible = false
	var got: bool = e.get("got", false)
	var tex: Texture2D = e.get("tex") if got else null
	_d_icon.texture = tex
	_d_icon.texture_filter = ItemData.FILTER if e.get("smooth", false) else CanvasItem.TEXTURE_FILTER_NEAREST
	_d_drawn.visible = got and tex == null and str(e.get("drawn", "")) != ""
	if _d_drawn.visible:
		_d_drawn.set_kind(str(e["drawn"]), GOLD)
	_d_q.visible = not got
	_d_name.text = str(e.get("name", "")) if got else "???"
	_d_tag.text = str(e.get("tag", "")) if got else "아직 발견하지 못했어요"
	_d_tag.add_theme_color_override("font_color", e.get("tag_color", LAVENDER) if got else DIM)
	_d_tag_box.add_theme_stylebox_override("panel", _flat(Color(0.18, 0.15, 0.26), Color(0, 0, 0, 0), 0, 10, 5))
	if e.is_empty():
		_d_desc.text = ""
	elif got:
		_d_desc.text = str(e.get("desc", ""))
	elif _tab == STORY_TAB:
		_d_desc.text = str(e.get("hint", ""))
	else:
		_d_desc.text = ["창고에 처음 들어온 아이템을 집으면 기록된다.", "주문서를 처음 집어 발동하면 그 효과가 기록된다.", "스킬 화면에서 처음 찍으면 기록된다.", "던전 끝 증강 제안에서 처음 고르면 기록된다.", ""][_tab]


## 방향키: ←→ 는 칸 순서대로 (줄 끝에서 다음 줄로), ↑↓ 는 위아래로 가장 가까운 칸 (묶음 사이도 넘어간다)
func _move(dir: Vector2) -> void:
	if _entries.is_empty():
		return
	if dir.y == 0.0:
		_select(clampi(_sel + int(dir.x), 0, _entries.size() - 1))
		return
	var from: Vector2 = (_entries[_sel]["cell"] as Control).get_global_rect().get_center()
	var best := -1
	var best_score := INF
	for k in _entries.size():
		if k == _sel:
			continue
		var d: Vector2 = (_entries[k]["cell"] as Control).get_global_rect().get_center() - from
		var along := d.dot(dir)
		if along <= 1.0:
			continue
		var across := absf(d.x * dir.y - d.y * dir.x)
		var score := along + across * 3.0
		if score < best_score:
			best_score = score
			best = k
	if best >= 0:
		_select(best)


func _label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l


func _flat(bg: Color, border: Color, bw: int, radius: int, pad: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	return sb


func _all_items() -> Array:
	var out: Array = []
	for f in DirAccess.get_files_at("res://data/items"):
		# 내보낸 빌드에서는 .tres 가 .tres.remap 으로 남는다
		var name := f.trim_suffix(".remap")
		if name.ends_with(".tres"):
			var d = load("res://data/items/" + name)
			if d is ItemData and not out.has(d):
				out.append(d)
	return out


## 증강 도감은 런타임 V2.2 카드 데이터 (augments_v22.json) 를 그대로 쓴다 (구형 augments.json 은 쓰지 않는다)
func _load_augments() -> Array:
	return AugmentV22Round.cards()


func _close() -> void:
	_stop_aug_anim()
	closed_frame = Engine.get_process_frames()
	hide()
	closed.emit()


func _input(event: InputEvent) -> void:
	if DebugMenu.blocking():
		return  # 전역 디버그 메뉴가 열려 있으면 이 화면은 입력을 받지 않는다
	# 프롤로그 재생 중에는 도감 입력을 받지 않는다 (ESC 는 재생기가 스킵으로 처리)
	if not visible or _playing:
		return
	# 엔딩 탭 키보드 다시 보기 (I). 기존 방향키 · 확인 · 취소 키만 쓴다. 다른 탭 · 목록 조작은 그대로
	if _tab == STORY_TAB and _keyboard_replay(event):
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		_close()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_TAB:
		_set_tab((_tab + (TABS.size() - 1 if event.shift_pressed else 1)) % TABS.size())
	elif event.is_action_pressed("ui_left"):
		_move(Vector2.LEFT)
	elif event.is_action_pressed("ui_right"):
		_move(Vector2.RIGHT)
	elif event.is_action_pressed("ui_down"):
		_move(Vector2.DOWN)
	elif event.is_action_pressed("ui_up"):
		_move(Vector2.UP)
	else:
		return
	get_viewport().set_input_as_handled()


## 엔딩 탭 키보드 흐름. 목록에서 확인 키 → 다시 보기 버튼 포커스 (사용 가능한 것 중 첫 번째)
## 포커스가 버튼일 때: 위·아래 = 다른 버튼, 좌·우 = 무시, 취소 = 목록으로 복귀 (도감은 닫지 않는다)
func _keyboard_replay(event: InputEvent) -> bool:
	var focus := get_viewport().gui_get_focus_owner()
	var on_replay := focus != null and (focus == _replay_btn or focus == _replay_special_btn)
	if on_replay:
		if event.is_action_pressed("ui_cancel"):
			get_viewport().gui_release_focus()
			return true
		if event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down"):
			var other: Button = _replay_special_btn if focus == _replay_btn else _replay_btn
			if _replay_ready(other):
				other.grab_focus()
			return true
		if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
			return true
		return false  # 확인 (ui_accept) 은 버튼이 처리한다
	if event.is_action_pressed("ui_accept") and focus == null:
		if _replay_ready(_replay_btn):
			_replay_btn.grab_focus()
			return true
		if _replay_ready(_replay_special_btn):
			_replay_special_btn.grab_focus()
			return true
	return false


func _replay_ready(b: Button) -> bool:
	return b != null and b.visible and not b.disabled


## 엔딩 탭 상세: 이름 · 힌트 (또는 조각 독백) 와 다시 보기 버튼
func _show_ending_detail(e: Dictionary) -> void:
	var got: bool = e.get("got", false)
	_d_prologue.visible = false
	# 얻은 엔딩만 그림을 보인다. 미획득은 물음표 (그림 · 이름 비공개)
	var tex: Texture2D = e.get("tex") if got else null
	_d_icon.texture = tex
	_d_drawn.visible = false
	_d_q.visible = not got
	_d_name.text = str(e.get("name", ""))
	_d_tag.text = str(e.get("tag", ""))
	_d_tag.add_theme_color_override("font_color", LAVENDER if got else DIM)
	_d_tag_box.add_theme_stylebox_override("panel", _flat(Color(0.18, 0.15, 0.26), Color(0, 0, 0, 0), 0, 10, 5))
	_d_desc.text = str(e.get("desc", ""))
	_update_replay(e)


## 에필로그 카드: 해금 전에는 ??? (그림 · 설명 비공개). 해금 후 다시 보기 버튼 (게임 중 제한은 엔딩과 같다)
func _show_epilogue_detail(e: Dictionary) -> void:
	var got: bool = e.get("got", false)
	_d_icon.texture = e.get("tex") if got else null
	_d_drawn.visible = false
	_d_q.visible = not got
	_d_prologue.visible = false
	_d_name.text = str(e.get("name", "???"))
	_d_tag.text = str(e.get("tag", ""))
	_d_tag.add_theme_color_override("font_color", LAVENDER if got else DIM)
	_d_tag_box.add_theme_stylebox_override("panel", _flat(Color(0.18, 0.15, 0.26), Color(0, 0, 0, 0), 0, 10, 5))
	_d_desc.text = "진엔딩을 처음 달성한 뒤의 이야기입니다. 다시 봐도 진행, 저장, 보상 상태는 바뀌지 않아요." if got else LOCKED_DESC
	_replay_btn.visible = true
	_replay_btn.disabled = not allow_replay or not got
	_replay_special_btn.visible = false
	_replay_special_btn.disabled = true
	_replay_note.visible = true
	if not allow_replay:
		_replay_note.text = "게임 중에는 다시 볼 수 없어요"
	elif not got:
		_replay_note.text = "아직 열리지 않았어요"
	else:
		_replay_note.text = ""


## 프롤로그 탭 카드: 기록과 무관한 읽기 전용 안내
func _show_prologue_detail() -> void:
	var pro := _codex_ending_tex(PROLOGUE_ID)
	_d_icon.texture = pro
	_d_drawn.visible = false
	_d_q.visible = false
	_d_prologue.visible = pro == null
	_d_name.text = "프롤로그"
	_d_tag.text = "언제든 다시 볼 수 있어요"
	_d_tag.add_theme_color_override("font_color", LAVENDER)
	_d_tag_box.add_theme_stylebox_override("panel", _flat(Color(0.18, 0.15, 0.26), Color(0, 0, 0, 0), 0, 10, 5))
	_d_desc.text = "처음 새 게임을 시작할 때 나오는 도입 장면입니다. 다시 봐도 진행, 튜토리얼, 저장 상태는 바뀌지 않아요."
	# 엔딩 탭과 같은 위치의 다시 보기 버튼 (게임 중 제한은 엔딩과 같다)
	_replay_btn.visible = true
	_replay_btn.disabled = not allow_replay
	_replay_special_btn.visible = false
	_replay_special_btn.disabled = true
	_replay_note.visible = true
	_replay_note.text = "" if allow_replay else "게임 중에는 다시 볼 수 없어요"


## 다시 보기 버튼 상태. 보유한 엔딩만 켜지며 조각 · 미구현 T00 은 버튼이 없다
func _update_replay(e: Dictionary) -> void:
	var is_ending := not e.is_empty() and str(e.get("kind", "")) == "ending"
	var id := str(e.get("id", ""))
	var owned := EndingCodex.view_owned(MetaService.codex_endings)
	_replay_btn.visible = is_ending
	_replay_special_btn.visible = is_ending and id == "N00" and "T00" in owned
	_replay_btn.disabled = not allow_replay or not EndingPlayback.can_view(id, owned, false)
	_replay_special_btn.disabled = not allow_replay or not EndingPlayback.can_view(id, owned, true)
	_replay_note.visible = is_ending
	if not is_ending:
		_replay_note.text = ""
	elif not allow_replay:
		_replay_note.text = "게임 중에는 다시 볼 수 없어요"
	elif not bool(e.get("got", false)):
		_replay_note.text = "아직 보지 못한 엔딩입니다"
	elif not EndingPlayback.playable(id):
		_replay_note.text = "아직 재생할 수 없는 엔딩입니다"
	else:
		_replay_note.text = ""


func _replay_button(label: String, special: bool) -> Button:
	var b := Button.new()
	b.text = label
	# 키보드 접근 (I): 엔딩 탭에서 확인 키로 포커스 진입, 방향키로 두 버튼 사이 이동, 취소로 목록 복귀
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(220, 40)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(_on_replay.bind(special))
	return b


func _on_replay(special: bool) -> void:
	if not allow_replay or _sel < 0 or _sel >= _entries.size():
		return
	var e: Dictionary = _entries[_sel]
	if str(e.get("kind", "")) == "prologue":
		_play_prologue()
		return
	if str(e.get("kind", "")) == "epilogue":
		if bool(e.get("got", false)):
			EndingPlayback.request_epilogue_replay(_sel)
			get_tree().change_scene_to_file(ENDING_SCENE)
		return
	var id := str(e.get("id", ""))
	if not EndingPlayback.can_view(id, EndingCodex.view_owned(MetaService.codex_endings), special):
		return
	EndingPlayback.request_replay(id, special, _sel)
	get_tree().change_scene_to_file(ENDING_SCENE)


## 메인 메뉴가 되돌아올 때 도감 엔딩 탭의 같은 칸을 연다
## 프롤로그 다시 보기: 재생기를 도감 위에 올리고, 끝나면 (완주 · 스킵 · 오류 모두) 한 번만 도감으로 돌아온다
func _play_prologue() -> void:
	if _playing:
		return
	_playing = true
	var player: Control = load(PROLOGUE_SCENE).instantiate()
	player.autoplay = false
	add_child(player)
	player.finished.connect(_on_prologue_finished.bind(player), CONNECT_ONE_SHOT)
	BgmService.set_suspended(true)
	player.start(load(PROLOGUE_TIMELINE).load_timeline())


func _on_prologue_finished(reason: String, player: Control) -> void:
	if not _playing:
		return
	_playing = false
	if is_instance_valid(player):
		remove_child(player)
		player.queue_free()
	BgmService.set_suspended(false)
	if reason != "completed" and reason != "skipped":
		push_warning("프롤로그 다시 보기 오류: %s" % reason)
	# 탭 · 칸 (프롤로그 칸) 은 그대로 둔다. 포커스는 버튼에 주지 않고 푼다: 버튼에 남으면 복귀 후 첫 ESC 가 포커스 해제로 소비돼 도감이 닫히지 않는다 (PLAY-FIX-05-R01).
	# 엔딩 · 에필로그 복귀와 같은 상태 (포커스 없음) 가 되어, 다음 ESC 한 번에 도감이 닫힌다
	var keep := _sel
	_set_tab(STORY_TAB)
	_select(clampi(keep, 0, maxi(0, _entries.size() - 1)))
	get_viewport().gui_release_focus()


## 메인 메뉴가 되돌아올 때 도감 엔딩 탭의 같은 칸을 연다
func open_at(tab: int, sel: int) -> void:
	show_panel()
	_set_tab(clampi(tab, 0, TABS.size() - 1))  # 탭 전환은 선택을 0 으로 되돌리므로 먼저 한다
	# 복귀 위치 (I): 같은 칸을 다시 고른다 (상세 · 다시 보기 버튼 갱신 포함)
	if not _entries.is_empty():
		_select(clampi(sel, 0, _entries.size() - 1))
