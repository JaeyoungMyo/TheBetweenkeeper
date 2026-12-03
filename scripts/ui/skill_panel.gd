# 스킬 트리 화면 (메인 메뉴). 아이콘으로 된 노드를 키보드로 고르고, 오른쪽 상세 패널에서 설명을 본다.
# 선행 스킬을 찍어야 다음 스킬이 열린다. 판 중에는 열리지 않는다 (메인 메뉴에서만)
class_name SkillPanel
extends Control

const ART := "res://art/ui/skill_screen/"  # 스킬 화면 그림 (노드 프레임 · 아이콘 · 상세 패널)
const COLUMN_TITLES := ["이동 · 탐색", "긴급 · 생존 · 상점", "가방 · 선반 · 정리"]
const NODE_SIZE := Vector2(200, 100)
const GAP := Vector2(30, 8)

var _points: Label
var _back: Button
var _reset_label: Label
## 초기화 두 번 누르기: 첫 번째 누르면 확인 상태가 된다
var _reset_armed := false
var _tree: Control
var _nodes: Dictionary = {}
var _sel_id := ""
## 오른쪽 상세 패널
var _d_icon: TextureRect
var _d_name: Label
var _d_kind: Label
var _d_pips: Label
var _d_desc: Label
var _d_state: Label
var _d_hint: Label
## 닫혔을 때 (메인 메뉴가 라벨을 갱신하고 포커스를 되돌린다)
signal closed


func _ready() -> void:
	# 메인 메뉴 위에 화면 전체를 덮는다 (부모 크기에 기대지 않는다)
	top_level = true
	position = Vector2.ZERO
	size = get_viewport_rect().size
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.06, 0.1, 1.0)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	# 화면 전체를 쓴다 (가장자리 여백만 둔다)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 56)
	margin.add_theme_constant_override("margin_right", 56)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	add_child(margin)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(center)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 48)
	center.add_child(row)

	# 왼쪽: 제목, 포인트, 트리
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 14)
	row.add_child(left)
	left.add_child(_centered("스킬 트리", 32))
	_points = _centered("", 18)
	left.add_child(_points)
	var heads := HBoxContainer.new()
	heads.add_theme_constant_override("separation", GAP.x)
	left.add_child(heads)
	for t in COLUMN_TITLES:
		var h := _centered(t, 15)
		h.custom_minimum_size = Vector2(NODE_SIZE.x, 0)
		heads.add_child(h)
	# 선행 관계는 선으로 잇지 않는다 (잠김 표시와 상세 패널의 설명으로만 알려 준다)
	var rows := 0
	for s in MetaService.SKILLS:
		rows = maxi(rows, int(s.get("row", 0)) + 1)
	_tree = Control.new()
	_tree.custom_minimum_size = Vector2(3 * NODE_SIZE.x + 2 * GAP.x, rows * NODE_SIZE.y + (rows - 1) * GAP.y + 8)
	left.add_child(_tree)
	for s in MetaService.SKILLS:
		var node := _make_node(s)
		_tree.add_child(node)
		_nodes[s["id"]] = node
	var back := Button.new()
	back.text = "뒤로 (ESC)"
	back.custom_minimum_size = Vector2(160, 40)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(_close)
	_back = back

	# 오른쪽: 선택한 스킬 상세
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(420, 520)
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel.add_theme_stylebox_override("panel", _panel_style())
	row.add_child(panel)
	var d := VBoxContainer.new()
	d.add_theme_constant_override("separation", 10)
	panel.add_child(d)
	var icon_box := CenterContainer.new()
	d.add_child(icon_box)
	_d_icon = TextureRect.new()
	_d_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_d_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_d_icon.custom_minimum_size = Vector2(130, 130)
	icon_box.add_child(_d_icon)
	_d_name = _centered("", 26)
	d.add_child(_d_name)
	_d_kind = _centered("", 14)
	d.add_child(_d_kind)
	_d_pips = _centered("", 26)
	d.add_child(_d_pips)
	_d_desc = Label.new()
	_d_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_d_desc.custom_minimum_size = Vector2(370, 70)
	_d_desc.add_theme_font_size_override("font_size", 16)
	d.add_child(_d_desc)
	_d_state = Label.new()
	_d_state.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_d_state.custom_minimum_size = Vector2(370, 0)
	_d_state.add_theme_font_size_override("font_size", 15)
	d.add_child(_d_state)
	_d_hint = _centered("", 13)
	d.add_child(_d_hint)
	_reset_label = _centered("", 14)
	d.add_child(_reset_label)
	d.add_child(_centered("포인트는 판을 끝내거나 환생할 때 쌓인다. 찍은 스킬은 계속 남는다.", 13))
	d.add_child(_back)
	hide()


func _make_node(s: Dictionary) -> PanelContainer:
	var node := PanelContainer.new()
	node.name = "skill-%s" % s["id"]
	node.custom_minimum_size = NODE_SIZE
	node.position = Vector2(int(s.get("col", 0)) * (NODE_SIZE.x + GAP.x), int(s.get("row", 0)) * (NODE_SIZE.y + GAP.y))
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# 왼쪽: 아이콘, 오른쪽: 이름 (위) · 찍은 개수 (아래)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 10)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_child(h)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(44, 44)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.name = "icon"
	icon.texture = load(ART + "icon_%s.png" % s["id"])
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(icon)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(v)
	var name := _centered(str(s["name"]), 12)
	name.name = "name"
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name.custom_minimum_size = Vector2(NODE_SIZE.x - 28 - 44 - 10, 0)
	v.add_child(name)
	var pips := _centered("", 16)
	pips.name = "pips"
	pips.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	v.add_child(pips)
	return node


func _centered(text: String, font_size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func show_panel() -> void:
	refresh()
	show()
	# 쓸 수 있는 첫 스킬을 고른다. 없으면 뒤로에 포커스
	_sel_id = ""
	for s in MetaService.SKILLS:
		if MetaService.can_upgrade(s["id"]):
			_sel_id = s["id"]
			break
	# 뒤에 있던 메인 메뉴 버튼의 포커스를 풀어야 ←→ 가 스킬 칸만 움직인다 (메뉴 하이라이트가 따라가지 않도록)
	get_viewport().gui_release_focus()
	if _sel_id == "":
		_sel_id = str(MetaService.SKILLS[0]["id"])
		# 뒤로 버튼에서 ←→ 를 눌러도 메뉴로 빠지지 않게 자기 자신을 이웃으로 둔다
		_back.focus_neighbor_left = _back.get_path()
		_back.focus_neighbor_right = _back.get_path()
		_back.call_deferred("grab_focus")
	refresh()


func _close() -> void:
	hide()
	closed.emit()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		_close()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("skill_reset"):
		_on_reset_pressed()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_right"):
		_move(1, 0)
	elif event.is_action_pressed("ui_left"):
		_move(-1, 0)
	elif event.is_action_pressed("ui_down"):
		_move(0, 1)
	elif event.is_action_pressed("ui_up"):
		_move(0, -1)
	elif GrowthUi.is_confirm_key(event) and _sel_id != "":
		_upgrade(_sel_id)
	else:
		return
	get_viewport().set_input_as_handled()


## 방향키: 그 방향에 있는 스킬로 옮긴다 (없으면 같은 방향으로 더 찾는다)
func _move(dx: int, dy: int) -> void:
	var cur := _skill(_sel_id)
	if cur.is_empty():
		return
	var col := int(cur.get("col", 0))
	var row := int(cur.get("row", 0))
	for step in range(1, 4):
		var target_col := col + dx * step
		var target_row := row + dy * step
		for s in MetaService.SKILLS:
			if int(s.get("col", 0)) == target_col and int(s.get("row", 0)) == target_row:
				_sel_id = str(s["id"])
				refresh()
				return


## R: 한 번 누르면 확인, 한 번 더 누르면 초기화 (찍은 포인트 전부 환급, 비용 20 SP)
func _on_reset_pressed() -> void:
	if not _reset_armed:
		_reset_armed = true
		refresh()
		return
	_reset_armed = false
	if MetaService.reset_skills(20):
		_sel_id = str(MetaService.SKILLS[0]["id"])
		_reset_label.text = "스킬을 초기화했어요 (20 SP 사용, 찍은 포인트 환급)"
	else:
		_reset_label.text = "포인트가 모자라요 (초기화 비용 20 SP)"
	refresh()


func _skill(id: String) -> Dictionary:
	for s in MetaService.SKILLS:
		if s["id"] == id:
			return s
	return {}


func refresh() -> void:
	_points.text = "보유 스킬 포인트  %d     환생 %d 회" % [MetaService.points, MetaService.rebirths]
	for s in MetaService.SKILLS:
		var id: String = s["id"]
		var node: PanelContainer = _nodes[id]
		var lv := MetaService.level(id)
		var max_lv: int = (s["costs"] as Array).size()
		var unlocked := MetaService.requirement_met(id)
		var maxed := lv >= max_lv
		var icon := _find_icon(node)
		var tint := Color(0.4, 0.4, 0.45)
		if maxed:
			tint = Color(1.0, 0.95, 0.8)
		elif unlocked:
			tint = Color(1, 1, 1)
		icon.modulate = tint
		var pips: Label = node.find_child("pips", true, false)
		pips.text = _pips(lv, max_lv)
		# 노란 선택 그림 위에서는 글자를 어둡게 (읽기 쉽게)
		var on_gold := id == _sel_id
		var ink := Color(0.2, 0.14, 0.05) if on_gold else Color(1, 1, 1)
		pips.add_theme_color_override("font_color", ink)
		(node.find_child("name", true, false) as Label).add_theme_color_override("font_color", ink)
		node.add_theme_stylebox_override("panel", _node_style(id == _sel_id, unlocked, maxed))
	_refresh_detail()
	if not _reset_armed and _reset_label.text == "":
		_reset_label.text = "R: 스킬 초기화 (비용 20 SP, 찍은 포인트 환급)"
	elif _reset_armed:
		_reset_label.text = "정말 초기화할까요? R 한 번 더 (비용 20 SP)"


func _find_icon(node: Node) -> TextureRect:
	return node.find_child("icon", true, false) as TextureRect


func _pips(lv: int, max_lv: int) -> String:
	var out := ""
	for i in max_lv:
		out += "●" if i < lv else "○"
	return out


## 노드 프레임: 고른 노드는 선택 그림, 찍은 스킬은 금색, 열린 스킬은 파란 테두리, 잠긴 스킬은 어두운 그림
func _node_style(selected: bool, unlocked: bool, maxed: bool) -> StyleBoxTexture:
	var kind := "locked"
	if unlocked:
		kind = "open"
	if maxed:
		kind = "learned"
	if selected:
		kind = "selected"
	var sb := _texture_style(ART + "node_%s.png" % kind, 48, 6)
	# 아이콘이 테두리 밖으로 나가지 않도록 위쪽 여백을 넉넉히 둔다
	sb.content_margin_top = 12
	sb.content_margin_bottom = 4
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	return sb


func _panel_style() -> StyleBoxTexture:
	return _texture_style(ART + "detail_panel.png", 40, 34)


## 9-슬라이스 그림 스타일 (모서리 margin 픽셀, 안쪽 여백 pad)
func _texture_style(path: String, margin: int, pad: int) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load(path)
	sb.texture_margin_left = margin
	sb.texture_margin_right = margin
	sb.texture_margin_top = margin
	sb.texture_margin_bottom = margin
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad
	sb.content_margin_bottom = pad
	return sb


func _refresh_detail() -> void:
	var s := _skill(_sel_id)
	if s.is_empty():
		return
	var id: String = s["id"]
	var lv := MetaService.level(id)
	var max_lv: int = (s["costs"] as Array).size()
	var cost := MetaService.next_cost(id)
	_d_icon.texture = load(ART + "icon_%s.png" % id)
	_d_icon.modulate = Color(1.0, 0.95, 0.8) if lv >= max_lv else Color(1, 1, 1)
	_d_name.text = str(s["name"])
	_d_kind.text = "패시브" if s["kind"] == "passive" else "액티브"
	_d_pips.text = _pips(lv, max_lv)
	_d_desc.text = str(s["desc"])
	if cost < 0:
		_d_state.text = "최대 레벨입니다"
		_d_hint.text = ""
	elif not MetaService.requirement_met(id):
		_d_state.text = "잠김: %s Lv %d 이상이 필요해요" % [_skill_name(str(s["requires"])), int(s["req_level"])]
		_d_hint.text = "먼저 선행 스킬을 찍으세요"
	else:
		_d_state.text = "다음 레벨 %d 포인트 (보유 %d)" % [cost, MetaService.points]
		_d_hint.text = "Enter: 찍기" if MetaService.can_upgrade(id) else "포인트가 모자라요"


func _skill_name(id: String) -> String:
	return str(_skill(id).get("name", id))


func _upgrade(id: String) -> void:
	MetaService.upgrade(id)
	refresh()
