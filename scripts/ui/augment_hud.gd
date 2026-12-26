# 현재 런 보유 증강 HUD (UI-AUGMENT-HUD-01): 창고 좌측 하단에 보유 증강 아이콘을 한 줄로 보여 주고, 마우스를 올리면 이름 · 등급 · 설명을 띄운다.
# 표시 전용이다: EconomyManager 를 읽기만 하며 저장 · 게임 시간 · 증강 효과를 바꾸지 않는다. 도감 발견 기록 (MetaService.codex_augments) 은 쓰지 않는다.
# 정렬: 전설 → 희귀 → 일반, 같은 등급은 ID 순. 키보드 포커스를 받지 않는다.
class_name AugmentHud
extends Control

## 낙하 금지 영역이 바뀌었다 (월드 좌표, 넓이 0 = 없음). 화면에 보일 때만 넓이가 있다
signal guard_changed(rect: Rect2)
## HUD 위 우클릭 (보자기 여닫기는 창고가 처리한다)
signal right_clicked

const ICON := 40.0
const GAP := 4.0
const ORIGIN := Vector2(40, 464)  # 액티브 스킬 칸과 같은 윗선 (ActiveSkillBar 의 y 464)
const ICON_DIR := "res://assets/art/icons/augment/"
const RANK := {"epic": 0, "rare": 1, "normal": 2}
const TIP_WIDTH := 280.0
const TIP_GAP := 6.0
const HIGHLIGHT_SEC := 1.0
## 관리인과 겹치는 아이콘의 투명도 · 전환 시간 (R01 I-02). 반투명해진 아이콘은 FADE_MARGIN 만큼 더 벗어나야 돌아온다 (경계 깜빡임 방지)
const FADE_ALPHA := 0.25
const FADE_SEC := 0.12
const FADE_MARGIN := 3.0
## 툴팁 설명을 공백에서만 줄바꿈하려고 글자 사이에 넣는 보이지 않는 결합 문자 (원문은 바꾸지 않는다)
const WORD_JOINER := 0x2060

## 보자기 창이 차지하는 화면 영역 (Callable () -> Rect2, 닫혀 있으면 빈 Rect2). 겹치면 HUD 전체를 숨긴다
var covered_rect: Callable
## 이 값이 참이면 숨긴다 (Callable () -> bool: 마지막 요청)
var hide_check: Callable
## 관리인이 화면에서 차지하는 영역 (Callable () -> Rect2). 겹치는 아이콘만 반투명해진다
var keeper_rect: Callable

var _ids: Array = []
var _icons: Dictionary = {}  # id -> Panel
var _known: Variant = null  # 지난 갱신의 보유 ID (null = 첫 갱신 전: 이어하기로 복원된 증강은 강조하지 않는다)
var _pending: Array = []  # 강조를 기다리는 새 ID (선택창이 닫히고 HUD 가 보일 때 1회)
var _tween_of: Dictionary = {}  # id -> Tween
var _hover := ""
var _tip: PanelContainer
var _tip_name: Label
var _tip_grade: Label
var _tip_desc: Label
var _guard := Rect2()
var _faded: Dictionary = {}  # id -> true (반투명 대상)
var _snap_fade := true  # 다시 나타나거나 새로 만든 아이콘은 전환 없이 맞춘다


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # 일시정지 · 증강 선택 중에도 툴팁을 닫아야 한다
	position = ORIGIN
	size = Vector2(0, ICON)
	mouse_filter = Control.MOUSE_FILTER_STOP  # 아이콘 사이 틈의 클릭도 뒤의 바닥 · 선반으로 넘기지 않는다
	visible = false


func _ready() -> void:
	gui_input.connect(_on_gui_input)


func _process(delta: float) -> void:
	update()
	_fade(delta)


## 보유 목록 · 표시 여부 · 툴팁 · 낙하 금지 영역을 지금 상태에 맞춘다. 목록이 같으면 아이콘을 다시 만들지 않는다
func update() -> void:
	var ids := sorted_ids()
	if ids != _ids:
		_rebuild(ids)
	_track_new(ids)
	var shown := not ids.is_empty() and not _is_covered() and not (hide_check.is_valid() and bool(hide_check.call()))
	visible = shown
	if not shown:
		_snap_fade = true
		_faded.clear()
		for icon: Control in _icons.values():
			icon.modulate.a = 1.0
	_set_guard(_guard_rect() if shown else Rect2())
	var inside := is_inside_tree()
	var dragging := inside and get_viewport().gui_is_dragging()
	_set_mouse(not dragging)  # 끌어 놓기 중에는 아래의 놓는 자리를 막지 않는다
	var blocked := dragging or GrowthUi.any_open or (inside and get_tree().paused)
	if not shown or blocked:
		close_tip()
	elif _hover != "":
		_place_tip()
	if shown and not blocked:
		_play_pending()


## 보유 증강 ID (전설 → 희귀 → 일반, 같은 등급은 ID 순). V2.2 판이 아니면 비어 있다
static func sorted_ids() -> Array:
	var out: Array = []
	if not EconomyManager.v22_mode:
		return out
	for id in EconomyManager.held_ids():
		if not AugmentV22Round.card_by_id(str(id)).is_empty():
			out.append(str(id))
	out.sort_custom(func(a: String, b: String) -> bool:
		var ra := int(RANK.get(str(AugmentV22Round.card_by_id(a)["rarity"]), 3))
		var rb := int(RANK.get(str(AugmentV22Round.card_by_id(b)["rarity"]), 3))
		return ra < rb if ra != rb else a < b)
	return out


func shown_ids() -> Array:
	return _ids.duplicate()


func icon_of(id: String) -> Control:
	return _icons.get(id)


func tip() -> PanelContainer:
	return _tip


func hovered() -> String:
	return _hover


## 아직 강조하지 않은 새 증강
func pending_highlight() -> Array:
	return _pending.duplicate()


func is_highlighting(id: String) -> bool:
	var t: Tween = _tween_of.get(id)
	return t != null and t.is_valid()


func open_tip(id: String) -> void:
	if not visible or GrowthUi.any_open or (is_inside_tree() and get_tree().paused) or not _icons.has(id):
		return
	var card := AugmentV22Round.card_by_id(id)
	var rarity: Array = CodexPanel.RARITY.get(str(card["rarity"]), CodexPanel.RARITY["normal"])
	_ensure_tip()
	_hover = id
	_tip_name.text = str(card["name"])
	_tip_grade.text = str(rarity[0])
	_tip_grade.add_theme_color_override("font_color", rarity[1])
	_tip_desc.text = keep_words(str(card["desc"]))
	(_tip.get_theme_stylebox("panel") as StyleBoxFlat).border_color = rarity[1]
	_tip.visible = true
	_tip.reset_size()
	_place_tip()


## 공백에서만 줄이 바뀌도록 낱말 안의 글자를 붙인다. 낱말 하나가 폭보다 길면 그 안에서 줄을 바꾼다
static func keep_words(text: String) -> String:
	var out := ""
	for i in text.length():
		if i > 0 and text[i] != " " and text[i - 1] != " " and text[i] != "\n" and text[i - 1] != "\n":
			out += char(WORD_JOINER)
		out += text[i]
	return out


func close_tip() -> void:
	_hover = ""
	if _tip != null:
		_tip.visible = false


func _rebuild(ids: Array) -> void:
	close_tip()
	for id in _icons:
		var old: Control = _icons[id]
		remove_child(old)
		old.queue_free()
	_icons.clear()
	_tween_of.clear()
	_faded.clear()
	_snap_fade = true
	_ids = ids.duplicate()
	for i in ids.size():
		var icon := _make_icon(str(ids[i]))
		icon.position = Vector2(i * (ICON + GAP), 0)
		add_child(icon)
		_icons[ids[i]] = icon
	size = Vector2(maxf(0.0, ids.size() * (ICON + GAP) - GAP), ICON)


func _make_icon(id: String) -> Panel:
	var card := AugmentV22Round.card_by_id(id)
	var rarity: Array = CodexPanel.RARITY.get(str(card["rarity"]), CodexPanel.RARITY["normal"])
	var box := Panel.new()
	box.name = "Augment_" + id
	box.size = Vector2(ICON, ICON)
	box.pivot_offset = box.size / 2.0
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.08, 0.08, 0.85)
	style.border_color = rarity[1]
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	box.add_theme_stylebox_override("panel", style)
	var path := ICON_DIR + id.to_lower() + ".png"
	if ResourceLoader.exists(path, "Texture2D"):
		var pic := TextureRect.new()
		pic.name = "Art"
		pic.texture = load(path)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.position = Vector2(2, 2)
		pic.size = Vector2(ICON - 4, ICON - 4)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(pic)
	box.mouse_entered.connect(open_tip.bind(id))
	box.mouse_exited.connect(func() -> void:
		if _hover == id:
			close_tip())
	return box


## 관리인과 겹치는 아이콘만 흐리게, 벗어난 아이콘은 원래대로. 투명도만 바꾸고 아이콘은 다시 만들지 않는다
func _fade(delta: float) -> void:
	if not visible:
		return
	var keeper: Rect2 = keeper_rect.call() if keeper_rect.is_valid() else Rect2()
	var step := INF if _snap_fade else (1.0 - FADE_ALPHA) / FADE_SEC * delta
	_snap_fade = false
	for id: String in _icons:
		var icon: Control = _icons[id]
		var area := Rect2(ORIGIN + icon.position, Vector2(ICON, ICON))
		if _faded.has(id):
			area = area.grow(FADE_MARGIN)
		if keeper.has_area() and keeper.intersects(area):
			_faded[id] = true
		else:
			_faded.erase(id)
		icon.modulate.a = move_toward(icon.modulate.a, FADE_ALPHA if _faded.has(id) else 1.0, step)


func _track_new(ids: Array) -> void:
	if _known != null:
		for id in ids:
			if not (_known as Array).has(id) and not _pending.has(id):
				_pending.append(id)
	_known = ids.duplicate()
	_pending = _pending.filter(func(id: String) -> bool: return ids.has(id))


func _play_pending() -> void:
	if _pending.is_empty() or not is_inside_tree():
		return
	for id: String in _pending:
		var icon: Control = _icons.get(id)
		if icon == null:
			continue
		icon.z_index = 1
		var t := icon.create_tween()
		t.tween_property(icon, "scale", Vector2.ONE * 1.3, HIGHLIGHT_SEC * 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		for channel in ["modulate:r", "modulate:g", "modulate:b"]:
			t.parallel().tween_property(icon, channel, 1.6, HIGHLIGHT_SEC * 0.3)
		t.tween_interval(HIGHLIGHT_SEC * 0.3)
		t.tween_property(icon, "scale", Vector2.ONE, HIGHLIGHT_SEC * 0.4)
		for channel in ["modulate:r", "modulate:g", "modulate:b"]:
			t.parallel().tween_property(icon, channel, 1.0, HIGHLIGHT_SEC * 0.4)
		t.tween_callback(func() -> void: icon.z_index = 0)
		_tween_of[id] = t
	_pending.clear()


func _is_covered() -> bool:
	if not covered_rect.is_valid():
		return false
	var other: Rect2 = covered_rect.call()
	return other.has_area() and other.intersects(Rect2(ORIGIN, size))


## HUD 가 차지하는 화면 영역을 월드 좌표로 바꾸고 아이템 반지름만큼 넓힌다 (ActiveSkillBar.drop_guard_rect 와 같은 방식)
func _guard_rect() -> Rect2:
	var zoom := WorldView.zoom()
	return Rect2(WorldView.to_world(ORIGIN, zoom), size / zoom).grow(ItemManager.ITEM_HALF)


func _set_guard(rect: Rect2) -> void:
	if rect == _guard:
		return
	_guard = rect
	guard_changed.emit(rect)


func _set_mouse(on: bool) -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_IGNORE
	for id in _icons:
		(_icons[id] as Control).mouse_filter = Control.MOUSE_FILTER_PASS if on else Control.MOUSE_FILTER_IGNORE


## 좌클릭은 STOP 필터가 소비한다. 우클릭은 창 밖과 같은 보자기 여닫기로 넘긴다
func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		accept_event()
		right_clicked.emit()


func _ensure_tip() -> void:
	if _tip != null:
		return
	_tip = PanelContainer.new()
	_tip.name = "AugmentTip"
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip.z_index = 2  # 강조 중인 아이콘보다 위
	var style := StyleBoxFlat.new()
	style.bg_color = InventoryWindow.PANEL_BG
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	style.set_content_margin_all(10)
	_tip.add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip.add_child(column)
	_tip_name = _tip_label(column, 18)
	_tip_grade = _tip_label(column, 14)
	_tip_desc = _tip_label(column, 16)
	_tip_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip_desc.custom_minimum_size = Vector2(TIP_WIDTH, 0)
	add_child(_tip)


func _tip_label(parent: Control, font_size: int) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	parent.add_child(label)
	return label


## 툴팁은 아이콘 위로 펼치고 화면 (1280x720) 밖으로 나가지 않게 민다
func _place_tip() -> void:
	var icon: Control = _icons.get(_hover)
	if _tip == null or icon == null:
		return
	var w := _tip.size.x
	var x := clampf(ORIGIN.x + icon.position.x, 4.0, 1280.0 - w - 4.0)
	var y := maxf(4.0, ORIGIN.y - TIP_GAP - _tip.size.y)
	_tip.position = Vector2(x, y) - ORIGIN
