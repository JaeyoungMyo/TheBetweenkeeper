## 메인 메뉴에서 여는 마법서. 스킬 규칙과 재화는 MetaService가 관리한다.
class_name SkillPanel
extends Control

signal closed

const BookNode := preload("res://scripts/ui/skill_book_node.gd")
## 스킬 자산 한 폴더 (art/ui/skill): 아이콘 · 상태 · 판 · 버튼으로 나눈다
const ART := "res://assets/art/ui/skill/"
const ICON_DIR := "res://assets/art/icons/skill/"
const STATE_DIR := ART + "states/"
const PANEL_DIR := ART + "panels/"
const BUTTON_DIR := ART + "buttons/"
const CANVAS := Vector2(1536, 864)
const RESET_FEE := 20
const GOLD := Color("#ffe6a6")
const INK := Color("#3b2119")
## 연결선 색상 (잠금 · 선행 충족 · 습득 경로 · 최대 레벨 경로)
const LINE_OFF := Color("#80666A")
const LINE_MET := Color("#A0793E")
const LINE_PATH := Color("#926020")
const LINE_MAX := Color("#A36B21")
const LINE_WIDTH := 2.75
const GROUP_HALF_H := 18.0
const DETAIL_TIME := 0.15
const BUTTON_HOVER_SCALE := 1.03
const BUTTON_PRESS_SCALE := 0.97

# layout.json의 위치만 사용한다. 연결 관계와 레벨 수는 실제 스킬 데이터에서 가져온다.
## UI 전용 그룹 앵커 (스킬이 아니다). 경영 리본은 판매 자동화 · 리롤 무료의 시각적 부모일 뿐이고,
## 실제 선행 조건은 skills.json 의 requires (둘 다 sp_gain) 를 그대로 쓴다.
const GROUP_POS := {"management": Vector2(808, 550)}
const VISUAL_PARENT := {"sell_auto": "management", "reroll_free": "management"}
## 카테고리 리본 윗변 (262 - 높이 36 / 2). SP 분기선은 보석 아랫변과 이 값 사이에서 계산한다
const CATEGORY_TOP := 244.0
## 연결선이 보석 아랫변에서 떨어지는 간격
const LINK_GAP := 3.0
const POS := {
	"sp_gain": Vector2(508, 157),
	"speed": Vector2(208, 330),
	"dash": Vector2(161, 440),
	"pickup_skill": Vector2(255, 440),
	"light_step": Vector2(161, 550),
	"find_same": Vector2(255, 550),
	"swift_delivery": Vector2(161, 660),
	"quest_mark": Vector2(255, 660),
	"fail_limit": Vector2(408, 330),
	"time_bonus": Vector2(361, 440),
	"floor_skill": Vector2(455, 440),
	"boss_time": Vector2(361, 550),
	"sleep_time": Vector2(455, 550),
	"time_stop": Vector2(361, 660),
	"guard": Vector2(455, 660),
	"bag_skill": Vector2(608, 330),
	"shelf_skill": Vector2(561, 440),
	"sort_master": Vector2(655, 440),
	"slot_skill": Vector2(561, 550),
	"auto_sort": Vector2(655, 550),
	"temp_store": Vector2(561, 660),
	"auto_sort_cd": Vector2(655, 660),
	"auto_pick": Vector2(808, 330),
	"auto_pick_count": Vector2(761, 440),
	"auto_pick_cd": Vector2(855, 440),
	"sell_auto": Vector2(761, 660),
	"reroll_free": Vector2(855, 660),
}
# 아이콘 번호 (art/ui/skill/icons/nodeNN.png). 스킬북 · 도감 · V2.2 증강 카드 · HUD 모두 icon_path 로 같은 그림을 쓴다
const ICON_NUMBERS := {"sp_gain": 0, "speed": 1, "dash": 7, "pickup_skill": 3, "light_step": 6, "find_same": 5, "swift_delivery": 4, "quest_mark": 2, "fail_limit": 11, "time_bonus": 9, "floor_skill": 8, "boss_time": 13, "sleep_time": 12, "time_stop": 10, "guard": 14, "bag_skill": 15, "shelf_skill": 16, "sort_master": 21, "slot_skill": 19, "auto_sort": 17, "temp_store": 18, "auto_sort_cd": 20, "auto_pick": 23, "auto_pick_count": 24, "auto_pick_cd": 22, "sell_auto": 25, "reroll_free": 26}

## 아이콘 파일을 따로 쓰는 스킬 (번호 대신 그림 파일): 수면 시간 (달과 베개, 기존 그림), 시간 정지 (정지 시계), 자동 정리 쿨타임 (선반과 시계)
const ICON_FILES := {
	"sleep_time": ICON_DIR + "icon_sleep_time.png",
	"time_stop": ICON_DIR + "icon_time_stop.png",
	"auto_sort_cd": ICON_DIR + "icon_auto_sort_cd.png",
}
## 스킬 아이콘 경로의 단일 공급원 (스킬북 · 도감 · V2.2 증강 카드 fallback 이 모두 이것을 쓴다)
static func icon_path(id: String) -> String:
	return ICON_FILES.get(id, ICON_DIR + "node%02d.png" % ICON_NUMBERS[id])


## 스킬 장식 고리 상태 (왼쪽 트리 노드와 우측 상세가 같이 쓴다). 최대 레벨은 learned 이고 최대 링은 노드가 그린다
func _frame_state(id: String) -> String:
	var lv := MetaService.level(id)
	var unlocked := MetaService.requirement_met(id)
	var state := "learned" if lv > 0 else ("available" if unlocked else "locked")
	if lv >= _skill(id)["costs"].size():
		state = "learned"
	return state


static var _textures: Dictionary[String, Texture2D] = {}
var _canvas := Control.new()
var _links := Control.new()
var _nodes: Dictionary[String, BookNode] = {}
var _plaque_font_sizes: Dictionary[Label, int] = {}
var _points: Label
var _rebirths: Label
var _back: Button
var _buy: Button
var _reset_button: Button
var _reset_label: Label
var _reset_selected := false
var _reset_armed := false
var _sel_id := ""
var _detail := Control.new()
var _detail_id := ""
var _detail_tween: Tween
var _d_icon: TextureRect
## 우측 대형 아이콘의 장식 고리 (왼쪽 트리 노드와 같은 상태 프레임, 아이콘과 같은 크기로 겹침)
var _d_frame: TextureRect
var _d_name: Label
var _d_tag: Label
var _d_lv: Label
var _d_now: Label
var _d_next: Label
var _d_cost: Label
var _d_state: Label
var _button_tweens: Dictionary[Button, Tween] = {}
var _button_presses: Dictionary[Button, Tween] = {}


func _ready() -> void:
	top_level = true
	size = get_viewport_rect().size
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_canvas)
	_canvas.size = CANVAS
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_fit_book)
	_fit_book()
	_art(_canvas, _texture(PANEL_DIR + "background.png"), Rect2(Vector2.ZERO, CANVAS))

	_links.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_links)
	_links.draw.connect(_draw_lines)
	_build_headings()
	for skill in MetaService.SKILLS:
		_add_node(skill)
	_build_detail()
	SettingsService.changed.connect(refresh)
	hide()


func _fit_book() -> void:
	var factor := minf(size.x / CANVAS.x, size.y / CANVAS.y)
	_canvas.scale = Vector2.ONE * factor
	_canvas.position = (size - CANVAS * factor) * 0.5


func _build_headings() -> void:
	_plaque("category", Vector2(208, 262), Vector2(180, 36), "이동 · 탐색", 18)
	_plaque("category", Vector2(408, 262), Vector2(180, 36), "긴급 · 생존", 18)
	_plaque("category", Vector2(608, 262), Vector2(180, 36), "보관 · 정리", 18)
	_plaque("category", Vector2(808, 262), Vector2(180, 36), "자동화", 18)
	_plaque("category", GROUP_POS["management"], Vector2(180, 36), "경영", 18)
	_plaque("title", Vector2(315, 65), Vector2(380, 81), "관리인의 스킬", 31, INK)
	_points = _plaque("category", Vector2(601, 78), Vector2(190, 38), "", 19)
	_rebirths = _plaque("category", Vector2(823, 78), Vector2(190, 38), "", 19)


func _build_detail() -> void:
	_canvas.add_child(_detail)
	_detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_d_icon = _art(_detail, null, Rect2(1155, 69, 108, 108))
	_d_frame = _art(_detail, null, Rect2(1155, 69, 108, 108))
	_d_name = _label(_detail, "", Rect2(1000, 181, 420, 43), 30)
	_d_tag = _label(_detail, "", Rect2(1000, 226, 420, 34), 19)
	_d_lv = _label(_detail, "", Rect2(1000, 260, 420, 35), 23)
	for y in [302.0, 468.0]:
		var rule := Line2D.new()
		rule.points = PackedVector2Array([Vector2(1028, y), Vector2(1392, y)])
		rule.width = 1.5
		rule.default_color = Color("#925a38")
		_detail.add_child(rule)
	_label(_detail, "현재 효과", Rect2(1028, 312, 364, 28), 17, INK, HORIZONTAL_ALIGNMENT_LEFT)
	_d_now = _label(_detail, "", Rect2(1028, 341, 364, 42), 20, INK, HORIZONTAL_ALIGNMENT_LEFT)
	_label(_detail, "다음 레벨", Rect2(1028, 389, 364, 28), 17, INK, HORIZONTAL_ALIGNMENT_LEFT)
	_d_next = _label(_detail, "", Rect2(1028, 418, 364, 42), 20, Color("#215333"), HORIZONTAL_ALIGNMENT_LEFT)
	_label(_detail, "필요 스킬 포인트", Rect2(1028, 476, 250, 30), 17, INK, HORIZONTAL_ALIGNMENT_LEFT)
	_d_cost = _label(_detail, "", Rect2(1280, 476, 112, 30), 21, INK, HORIZONTAL_ALIGNMENT_RIGHT)
	_d_state = _label(_detail, "", Rect2(1028, 506, 364, 29), 15, INK, HORIZONTAL_ALIGNMENT_LEFT)
	_buy = _button("action", Rect2(1028, 538, 364, 56), 23, _on_buy_pressed)
	_reset_button = _button("action", Rect2(1028, 609, 364, 56), 18, _on_reset_pressed)
	_reset_label = _label(_canvas, "", Rect2(1028, 666, 364, 22), 14)
	_back = _button("back", Rect2(1096, 689, 228, 50), 20, _close_after_press)
	_back.text = "뒤로 (ESC)"
	_back.focus_mode = Control.FOCUS_ALL


func _texture(path: String, muted := false) -> Texture2D:
	var key := path + "#muted" if muted else path
	if _textures.has(key):
		return _textures[key]
	if not ResourceLoader.exists(path, "Texture2D"):
		return null
	var texture: Texture2D = null
	if muted:
		var original := _texture(path)
		var image := _safe_copy(original)
		if image == null:
			return null
		image.adjust_bcs(0.83, 1.0, 0.22)
		texture = ImageTexture.create_from_image(image)
	else:
		texture = load(path) as Texture2D
	if texture == null:
		return null
	_textures[key] = texture
	return texture


## 텍스처의 독립 RGBA8 복사본을 만든다 (공유 원본은 건드리지 않음). 실패하면 null
static func _safe_copy(src: Texture2D) -> Image:
	if src == null:
		return null
	var raw := src.get_image()
	if raw == null or raw.is_empty():
		return null
	var img := raw.duplicate() as Image
	if img == null or img.is_empty():
		return null
	if img.is_compressed() and img.decompress() != OK:
		return null
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	return img


func _icon(id: String, muted := false) -> Texture2D:
	return _texture(icon_path(id), muted)


func _art(parent: Control, texture: Texture2D, rect: Rect2) -> TextureRect:
	var node := TextureRect.new()
	node.texture = texture
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.position = rect.position
	node.size = rect.size
	parent.add_child(node)
	return node


func _label(parent: Control, text: String, rect: Rect2, font_size: int, color := INK, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.position = rect.position
	label.size = rect.size
	parent.add_child(label)
	return label


func _plaque(asset: String, center: Vector2, dimensions: Vector2, text: String, font_size: int, color := GOLD) -> Label:
	var rect := Rect2(center - dimensions * 0.5, dimensions)
	_art(_canvas, _texture(PANEL_DIR + asset + ".png"), rect)
	var caption := _label(_canvas, text, rect.grow_individual(-20, 0, -20, 0), font_size, color)
	_plaque_font_sizes[caption] = font_size
	return caption


func _button(asset: String, rect: Rect2, font_size: int, action: Callable) -> Button:
	var button := Button.new()
	button.position = rect.position
	button.size = rect.size
	button.pivot_offset = rect.size * 0.5
	button.focus_mode = Control.FOCUS_NONE
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", GOLD)
	button.add_theme_color_override("font_hover_color", GOLD)
	button.add_theme_color_override("font_pressed_color", GOLD)
	button.add_theme_color_override("font_focus_color", GOLD)
	button.add_theme_color_override("font_disabled_color", Color("#e0c6b7"))
	var plate := _button_style(asset)
	for state in ["normal", "hover", "pressed"]:
		button.add_theme_stylebox_override(state, plate)
	button.add_theme_stylebox_override("disabled", _button_style("disabled"))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.pressed.connect(action)
	button.mouse_entered.connect(_sync_button.bind(button))
	button.mouse_exited.connect(_sync_button.bind(button))
	button.focus_entered.connect(_sync_button.bind(button))
	button.focus_exited.connect(_sync_button.bind(button))
	button.button_down.connect(_press_button.bind(button))
	button.button_up.connect(func() -> void: _sync_button.call_deferred(button))
	_canvas.add_child(button)
	return button


func _button_style(asset: String) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = _texture(BUTTON_DIR + asset + ".png")
	box.set_content_margin_all(14)
	return box


func _press_button(button: Button) -> void:
	if _button_presses.has(button):
		return
	var tween := _animate_button(button, BUTTON_PRESS_SCALE, 0.07)
	_button_presses[button] = tween
	tween.finished.connect(func() -> void:
		_button_presses.erase(button)
		_sync_button(button))


func _sync_button(button: Button) -> void:
	if _button_presses.has(button) or (not button.disabled and button.get_draw_mode() == BaseButton.DRAW_PRESSED):
		return
	var active := not button.disabled and (button.is_hovered() or button.has_focus() or (button == _reset_button and _reset_selected))
	_animate_button(button, BUTTON_HOVER_SCALE if active else 1.0, 0.15)


func _animate_button(button: Button, factor: float, duration: float) -> Tween:
	if _button_tweens.has(button):
		_button_tweens[button].kill()
	var tween := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(button, "scale", Vector2.ONE * factor, duration)
	_button_tweens[button] = tween
	return tween


func _close_after_press() -> void:
	if _button_presses.has(_back):
		await _button_presses[_back].finished
	if visible:
		_close()


func _add_node(skill: Dictionary) -> void:
	var id := str(skill["id"])
	var node := BookNode.new()
	node.name = "skill-%s" % id
	node.setup(_dia(id), (skill["costs"] as Array).size())
	node.position = POS[id] - node.size * 0.5
	node.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_reset_selected = false
			_sel_id = id
			refresh()
			node.accept_event())
	_canvas.add_child(node)
	_nodes[id] = node


func _dia(id: String) -> float:
	if id == "sp_gain":
		return 88.0
	return 64.0


## 연결선: 부모 아이콘 아래 짧은 줄기 → 보석 줄 건너뜀 → 보석 아래 3px 에서 재개 → 자식 아이콘 윗변
## 보석 위치와 선택 링은 BookNode.gem_center_offset 한 곳에서만 계산한다 (여기서는 같은 함수를 쓴다)
func _draw_lines() -> void:
	for s in MetaService.SKILLS:
		var parent = s.get("requires")
		if parent == null:
			continue
		var id := str(s["id"])
		var b: Vector2 = POS[id]
		var child_top := b.y - _dia(id) * 0.5 - 1.0
		var color := _link_color(str(parent), id)
		var start: Vector2
		var on_sp_row: bool = str(parent) == "sp_gain" and not VISUAL_PARENT.has(id)
		if VISUAL_PARENT.has(id):
			var group: Vector2 = GROUP_POS[VISUAL_PARENT[id]]
			start = Vector2(group.x, group.y + GROUP_HALF_H + 3.0)
		else:
			var a: Vector2 = POS[parent]
			var radius := _dia(parent) * 0.5
			var gem_top := a.y + BookNode.gem_center_offset(_dia(parent)) - BookNode.GEM_SIZE.y * 0.5 * BookNode.GEM_SCALE
			_links.draw_polyline(PackedVector2Array([Vector2(a.x, a.y + radius), Vector2(a.x, gem_top - 1.0)]), color, LINE_WIDTH, true)
			start = Vector2(a.x, a.y + BookNode.gem_bottom_offset(_dia(parent)) + LINK_GAP)
		if child_top - start.y < 1.0:
			continue  # 가용 공간이 없으면 음수 길이 선을 그리지 않는다
		var points: PackedVector2Array
		if absf(start.x - b.x) < 0.5:
			points = PackedVector2Array([start, Vector2(b.x, child_top)])
		else:
			var mid_y := (start.y + child_top) * 0.5
			if on_sp_row:
				mid_y = _sp_branch_y(start.y)
			points = PackedVector2Array([start, Vector2(start.x, mid_y), Vector2(b.x, mid_y), Vector2(b.x, child_top)])
		_links.draw_polyline(points, color, LINE_WIDTH, true)


## sp_gain 가로 분기선: 보석 아랫변 + 여백 (start_y) 과 카테고리 리본 윗변 사이의 가용 공간 중앙.
## 공간이 모자라면 start_y 에 붙인다 (좌표 역전 · 음수 길이 방지)
func _sp_branch_y(start_y: float) -> float:
	var top := CATEGORY_TOP - LINE_WIDTH - 1.0
	var mid := (start_y + top) * 0.5
	return clampf(mid, start_y, maxf(start_y, top))


## 선행 조건 미충족: 잠금 색. 선행 충족 후 자식 습득 전: 선행 색. 자식 습득 중: 경로 색. 선행이 최대 레벨: 최대 색
func _link_color(parent_id: String, child_id: String) -> Color:
	if not MetaService.requirement_met(child_id):
		return LINE_OFF
	if MetaService.level(parent_id) >= _skill(parent_id)["costs"].size():
		return LINE_MAX
	if MetaService.level(child_id) > 0:
		return LINE_PATH
	return LINE_MET


func show_panel() -> void:
	_reset_selected = false
	_reset_armed = false
	_reset_label.text = ""
	show()
	# 쓸 수 있는 첫 스킬을 고른다. 없으면 뒤로에 포커스
	_sel_id = ""
	for s in MetaService.SKILLS:
		if MetaService.can_upgrade(s["id"]):
			_sel_id = str(s["id"])
			break
	# 뒤에 있던 메인 메뉴 버튼의 포커스를 풀어야 방향키가 스킬만 움직인다
	get_viewport().gui_release_focus()
	if _sel_id == "":
		_sel_id = str(MetaService.SKILLS[0]["id"])
		_back.focus_neighbor_left = _back.get_path()
		_back.focus_neighbor_right = _back.get_path()
		_back.call_deferred("grab_focus")
	refresh()


func _close() -> void:
	hide()
	closed.emit()


func _input(event: InputEvent) -> void:
	if DebugMenu.blocking():
		return  # 전역 디버그 메뉴가 열려 있으면 이 화면은 입력을 받지 않는다
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		_close()
		get_viewport().set_input_as_handled()
		return
	if _reset_selected:
		if event.is_action_pressed("ui_up"):
			_reset_selected = false
			_reset_armed = false
			_reset_label.text = ""
			refresh()
		elif GrowthUi.is_confirm_key(event):
			_on_reset_pressed()
		else:
			return
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_right"):
		_move(Vector2.RIGHT)
	elif event.is_action_pressed("ui_left"):
		_move(Vector2.LEFT)
	elif event.is_action_pressed("ui_down"):
		_move(Vector2.DOWN)
	elif event.is_action_pressed("ui_up"):
		_move(Vector2.UP)
	elif GrowthUi.is_confirm_key(event) and _sel_id != "":
		_upgrade(_sel_id)
	else:
		return
	get_viewport().set_input_as_handled()


## 방향키: 그 방향(±45도 안)에서 가장 가까운 스킬로 옮긴다
func _move(dir: Vector2) -> void:
	if _sel_id == "":
		return
	var from: Vector2 = POS[_sel_id]
	var best := ""
	var best_score := INF
	for s in MetaService.SKILLS:
		var id := str(s["id"])
		if id == _sel_id:
			continue
		var d: Vector2 = (POS[id] as Vector2) - from
		var along := d.dot(dir)
		if along <= 0.0:
			continue
		var across := absf(d.x * dir.y - d.y * dir.x)
		if across > along:
			continue
		var score := along + across * 2.0
		if score < best_score:
			best_score = score
			best = id
	if best != "":
		_sel_id = best
		refresh()
	elif dir == Vector2.DOWN:
		# 아래에 스킬이 없으면 초기화 버튼을 고른다
		_reset_selected = true
		refresh()


## 초기화 버튼: 한 번 누르면 확인, 한 번 더 누르면 초기화 (찍은 포인트 전부 환급, 비용 20 SP)
func _on_reset_pressed() -> void:
	if not _reset_armed:
		_reset_armed = true
		refresh()
		return
	_reset_armed = false
	MetaService.save_error = false
	if MetaService.reset_skills(RESET_FEE):
		_sel_id = str(MetaService.SKILLS[0]["id"])
		_reset_label.text = tr("스킬을 초기화했어요 (%d SP 사용, 찍은 포인트 환급)") % RESET_FEE
	elif MetaService.save_error:
		_reset_label.text = tr("저장하지 못해 초기화를 취소했어요 (저장 공간을 확인해 주세요)")
	else:
		_reset_label.text = tr("포인트가 모자라요 (초기화 비용 %d SP)") % RESET_FEE
	refresh()


func _skill(id: String) -> Dictionary:
	for s in MetaService.SKILLS:
		if s["id"] == id:
			return s
	return {}


func refresh() -> void:
	_points.text = tr("보유 SP: %d") % MetaService.points
	_rebirths.text = tr("환생 %d회") % MetaService.rebirths
	for caption in _plaque_font_sizes:
		_fit_text(caption, _plaque_font_sizes[caption], caption.size.x)
	var empty := _texture(STATE_DIR + "empty.png")
	var filled := _texture(STATE_DIR + "filled.png")
	for skill in MetaService.SKILLS:
		var id := str(skill["id"])
		var lv := MetaService.level(id)
		var unlocked := MetaService.requirement_met(id)
		_nodes[id].update_state(_icon(id, not unlocked), _texture(STATE_DIR + _frame_state(id) + ".png"), empty, filled, lv, id == _sel_id and not _reset_selected)
	_links.queue_redraw()
	_refresh_detail()
	_reset_button.text = tr("정말 초기화? 한 번 더 누르기 (%d SP)") % RESET_FEE if _reset_armed else tr("스킬 초기화 (%d SP, 포인트 환급)") % RESET_FEE
	_fit_text(_reset_button, 18, 336)
	_sync_button(_reset_button)
	if _reset_selected and not _reset_armed and _reset_label.text == "":
		_reset_label.text = tr("Enter: 초기화 선택 · ↑: 스킬로 돌아가기")
	_fit_text(_reset_label, 14, _reset_label.size.x)
	FontService.use_light(_reset_label)


func _refresh_detail() -> void:
	var s := _skill(_sel_id)
	if s.is_empty():
		return
	var id := str(s["id"])
	if _detail_id != "" and id != _detail_id:
		if _detail_tween:
			_detail_tween.kill()
		_detail.modulate.a = 0.0
		_detail_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_detail_tween.tween_property(_detail, "modulate:a", 1.0, DETAIL_TIME)
	_detail_id = id
	var lv := MetaService.level(id)
	var max_lv: int = (s["costs"] as Array).size()
	var cost := MetaService.next_cost(id)
	var effects: Array = s["effects"]
	_d_icon.texture = _icon(id)
	_d_frame.texture = _texture(STATE_DIR + _frame_state(id) + ".png")
	_d_name.text = tr(str(s["name"]))
	var passive := str(s["kind"]) == "passive"
	_d_tag.text = "패시브 스킬" if passive else "액티브 스킬"
	_d_tag.add_theme_color_override("font_color", Color("#235639") if passive else Color("#443674"))
	_d_lv.text = "Lv. %d / %d" % [lv, max_lv]
	_d_now.text = tr(str(effects[lv - 1])) if lv > 0 and lv <= effects.size() else tr("아직 습득하지 않았어요")
	_d_next.text = tr(str(effects[lv])) if lv < effects.size() else tr("최대 레벨입니다")
	_d_cost.text = "%d SP" % cost if cost >= 0 else "–"
	if cost < 0:
		_d_state.text = ""
		_buy.text = "최대 레벨"
	elif not MetaService.requirement_met(id):
		var requirement := str(s["requires"])
		_d_state.text = tr("선행 스킬 필요: %s") % tr(str(_skill(str(s["requires"]))["name"]))
		_buy.text = tr("선행 스킬 필요")
	elif MetaService.points < cost:
		_d_state.text = tr("%d SP가 부족해요") % (cost - MetaService.points)
		_buy.text = "포인트 부족"
	else:
		_d_state.text = tr("Enter 키로 강화할 수 있어요") if lv > 0 else tr("Enter 키로 습득할 수 있어요")
		_buy.text = "스킬 습득" if lv == 0 else "스킬 강화 (Enter)"
	_buy.disabled = not MetaService.can_upgrade(id)
	_fit_text(_buy, 22, 336)
	_sync_button(_buy)
	for label in [_d_name, _d_now, _d_next, _d_state]:
		var font_size := 24 if label == _d_name else (15 if label == _d_state else 20)
		_fit_text(label, font_size, label.size.x)
		# FONT-07-03 판정: 밝은 배경 본문은 Light. 효과 증가량 (다음 레벨) 과 필요 SP 상태는 핵심 수치라 Bold 유지.
		if label != _d_name and label != _d_next and label != _d_state:
			FontService.use_light(label)


func _fit_text(control: Control, maximum_size: int, width: float) -> void:
	var message := tr(str(control.get("text")))
	var font := control.get_theme_font("font")
	var font_size := maximum_size
	# FONT-07-03: 자동 축소 하한 15px. 그래도 안 맞으면 15px 로 두고 강제 잘림 없이 검수 대상으로 남긴다.
	while font_size > 15 and font.get_string_size(message, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width:
		font_size -= 1
	control.add_theme_font_size_override("font_size", font_size)


func _on_buy_pressed() -> void:
	if _sel_id != "":
		_upgrade(_sel_id)


func _upgrade(id: String) -> void:
	MetaService.save_error = false
	if not MetaService.upgrade(id) and MetaService.save_error:
		_reset_label.text = tr("저장하지 못해 구매를 취소했어요 (저장 공간을 확인해 주세요)")
	refresh()
