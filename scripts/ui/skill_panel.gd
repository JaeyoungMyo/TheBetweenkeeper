# 스킬 트리 화면 (메인 메뉴). 노드를 선으로 이은 트리에서 키보드로 고르고, 오른쪽 카드에서 효과와 강화 버튼을 본다.
# 선행 스킬을 찍어야 다음 스킬이 열린다. 판 중에는 열리지 않는다 (메인 메뉴에서만)
class_name SkillPanel
extends Control

const ART := "res://art/ui/skill_screen/"  # 스킬 아이콘
const CANVAS := Vector2(780, 600)
const NODE_D := 68.0
## 노드 중심 위치 (트리 캔버스 기준). 묶음 제목은 위쪽에 따로 쓴다
const POS := {
	"speed": Vector2(130, 90), "dash": Vector2(130, 250), "find_same": Vector2(130, 410), "quest_mark": Vector2(60, 500),
	"fail_limit": Vector2(390, 90), "time_bonus": Vector2(390, 240), "reroll_free": Vector2(320, 400), "floor_skill": Vector2(460, 400),
	"bag_skill": Vector2(660, 90), "shelf_skill": Vector2(660, 240), "slot_skill": Vector2(660, 390),
	"sell_auto": Vector2(560, 490), "sleep_time": Vector2(720, 490),
}
const CLUSTERS := [["이동 · 탐색", 130.0], ["긴급 · 생존 · 상점", 390.0], ["가방 · 선반 · 정리", 660.0]]
const GOLD := Color(1, 0.92, 0.65)
const LAVENDER := Color(0.88, 0.84, 1.0)
const LINE_OFF := Color(0.3, 0.27, 0.33)
const LINE_ON := Color(0.85, 0.65, 0.3)

var _points: Label
var _back: Button
var _buy: Button
var _reset_label: Label
## 초기화 두 번 누르기: 첫 번째 누르면 확인 상태가 된다
var _reset_armed := false
var _canvas: Control
var _nodes: Dictionary = {}
var _sel_id := ""
## 오른쪽 상세 카드
var _d_icon: TextureRect
var _d_name: Label
var _d_tag: Label
var _d_tag_box: PanelContainer
var _d_lv: Label
var _d_now: Label
var _d_next: Label
var _d_cost: Label
var _d_state: Label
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
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 36)
	margin.add_theme_constant_override("margin_right", 36)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	add_child(margin)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(center)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 32)
	center.add_child(row)

	# 왼쪽: 제목 줄과 트리
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	row.add_child(left)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 24)
	left.add_child(head)
	head.add_child(_label("스킬 트리", 28, GOLD, HORIZONTAL_ALIGNMENT_LEFT))
	_points = _label("", 18, LAVENDER, HORIZONTAL_ALIGNMENT_LEFT)
	_points.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_points)
	_canvas = Control.new()
	_canvas.custom_minimum_size = CANVAS
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_lines)
	left.add_child(_canvas)
	for c in CLUSTERS:
		var t := _label(str(c[0]), 15, Color(0.7, 0.66, 0.8))
		t.position = Vector2(float(c[1]) - 120, 0)
		t.size = Vector2(240, 22)
		_canvas.add_child(t)
	for s in MetaService.SKILLS:
		_add_node(s)

	# 오른쪽: 선택한 스킬 카드
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(380, 0)
	card.add_theme_stylebox_override("panel", _flat(Color(0.14, 0.1, 0.2), Color(0.62, 0.46, 0.22), 3, 16, 18))
	row.add_child(card)
	var d := VBoxContainer.new()
	d.add_theme_constant_override("separation", 5)
	card.add_child(d)
	var frame := PanelContainer.new()
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	frame.add_theme_stylebox_override("panel", _flat(Color(0.24, 0.17, 0.36), Color(0.9, 0.72, 0.35), 3, 14, 8))
	d.add_child(frame)
	_d_icon = TextureRect.new()
	_d_icon.custom_minimum_size = Vector2(64, 64)
	_d_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_d_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	frame.add_child(_d_icon)
	_d_name = _label("", 24, GOLD)
	d.add_child(_d_name)
	var tag_row := CenterContainer.new()
	d.add_child(tag_row)
	_d_tag_box = PanelContainer.new()
	tag_row.add_child(_d_tag_box)
	_d_tag = _label("", 13, Color(0.7, 1, 0.7))
	_d_tag_box.add_child(_d_tag)
	_d_lv = _label("", 18, LAVENDER)
	d.add_child(_d_lv)
	d.add_child(_rule())
	d.add_child(_label("현재 효과", 13, Color(0.7, 0.66, 0.8), HORIZONTAL_ALIGNMENT_LEFT))
	_d_now = _wrapped(_label("", 20, GOLD, HORIZONTAL_ALIGNMENT_LEFT))
	d.add_child(_d_now)
	d.add_child(_label("다음 레벨", 13, Color(0.7, 0.66, 0.8), HORIZONTAL_ALIGNMENT_LEFT))
	_d_next = _wrapped(_label("", 17, LAVENDER, HORIZONTAL_ALIGNMENT_LEFT))
	d.add_child(_d_next)
	d.add_child(_rule())
	var cost_row := HBoxContainer.new()
	d.add_child(cost_row)
	var cost_name := _label("필요 스킬 포인트", 15, LAVENDER, HORIZONTAL_ALIGNMENT_LEFT)
	cost_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cost_row.add_child(cost_name)
	_d_cost = _label("", 20, GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	cost_row.add_child(_d_cost)
	_d_state = _wrapped(_label("", 14, Color(1, 0.75, 0.65), HORIZONTAL_ALIGNMENT_LEFT))
	d.add_child(_d_state)
	# 강화 버튼은 표시용이다. Enter 로 찍고 (포커스를 주지 않아 Enter 가 두 번 눌리지 않는다)
	_buy = Button.new()
	_buy.focus_mode = Control.FOCUS_NONE
	_buy.custom_minimum_size = Vector2(0, 50)
	_buy.add_theme_font_size_override("font_size", 20)
	_buy.add_theme_stylebox_override("normal", _flat(Color(0.36, 0.26, 0.6), Color(0.62, 0.46, 0.9), 2, 12, 8))
	_buy.add_theme_stylebox_override("hover", _flat(Color(0.42, 0.31, 0.68), Color(0.7, 0.55, 0.95), 2, 12, 8))
	_buy.add_theme_stylebox_override("pressed", _flat(Color(0.3, 0.22, 0.5), Color(0.62, 0.46, 0.9), 2, 12, 8))
	_buy.add_theme_stylebox_override("disabled", _flat(Color(0.18, 0.16, 0.22), Color(0.3, 0.27, 0.36), 2, 12, 8))
	_buy.add_theme_color_override("font_color", Color(1, 0.97, 0.9))
	_buy.add_theme_color_override("font_disabled_color", Color(0.6, 0.58, 0.66))
	_buy.pressed.connect(_on_buy_pressed)
	d.add_child(_buy)
	_reset_label = _wrapped(_label("", 13, Color(0.8, 0.78, 0.9), HORIZONTAL_ALIGNMENT_CENTER))
	d.add_child(_reset_label)
	d.add_child(_wrapped(_label("포인트는 판을 끝내거나 환생할 때 쌓인다.", 12, Color(0.6, 0.58, 0.7))))
	_back = Button.new()
	_back.text = "뒤로 (ESC)"
	_back.custom_minimum_size = Vector2(160, 40)
	_back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_back.pressed.connect(_close)
	d.add_child(_back)
	hide()


## 노드 하나: 원형 칸 (아이콘) + 이름 + 찍은 개수
func _add_node(s: Dictionary) -> void:
	var id := str(s["id"])
	var c: Vector2 = POS[id]
	var panel := Panel.new()
	panel.name = "skill-%s" % id
	panel.size = Vector2(NODE_D, NODE_D)
	panel.position = c - Vector2(NODE_D, NODE_D) / 2.0
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(panel)
	var icon := TextureRect.new()
	icon.name = "icon"
	icon.texture = load(ART + "icon_%s.png" % id)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.position = Vector2(12, 12)
	icon.size = Vector2(44, 44)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(icon)
	var nm := _label(str(s["name"]), 13, Color(1, 1, 1))
	nm.name = "name"
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nm.position = Vector2(c.x - 65, c.y + 38)
	nm.size = Vector2(130, 34)
	nm.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_canvas.add_child(nm)
	var pips := _label("", 14, LAVENDER)
	pips.name = "pips"
	pips.position = Vector2(c.x - 65, c.y + 74)
	pips.size = Vector2(130, 18)
	_canvas.add_child(pips)
	_nodes[id] = {"panel": panel, "icon": icon, "name": nm, "pips": pips}


## 선행 관계 선: 선행 스킬을 찍었으면 금색으로 잇는다
func _draw_lines() -> void:
	for s in MetaService.SKILLS:
		if s.get("requires") == null:
			continue
		var parent_id := str(s["requires"])
		if not POS.has(parent_id):
			continue
		var on := MetaService.level(parent_id) > 0
		_canvas.draw_line(POS[parent_id], POS[str(s["id"])], LINE_ON if on else LINE_OFF, 5.0 if on else 3.0, true)


func _rule() -> ColorRect:
	var r := ColorRect.new()
	r.custom_minimum_size = Vector2(0, 2)
	r.color = Color(0.5, 0.38, 0.2)
	return r


func _label(text: String, font_size: int, color: Color, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _wrapped(l: Label) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _flat(bg: Color, border: Color, bw: int, radius: int, pad: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	return sb


func _pips(lv: int, max_lv: int) -> String:
	var out := ""
	for i in max_lv:
		out += "●" if i < lv else "○"
	return out


func show_panel() -> void:
	refresh()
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
		var id := str(s["id"])
		var n: Dictionary = _nodes[id]
		var lv := MetaService.level(id)
		var max_lv: int = (s["costs"] as Array).size()
		var unlocked := MetaService.requirement_met(id)
		var maxed := lv >= max_lv
		var sel := id == _sel_id
		var fill := Color(0.12, 0.1, 0.15)
		var edge := Color(0.32, 0.28, 0.38)
		if unlocked:
			fill = Color(0.24, 0.17, 0.36)
			edge = Color(0.78, 0.6, 0.3)
		if maxed:
			fill = Color(0.5, 0.38, 0.16)
			edge = Color(1, 0.9, 0.5)
		var bw := 6 if sel else 3
		if sel:
			edge = Color(1, 0.95, 0.6)
		(n["panel"] as Panel).add_theme_stylebox_override("panel", _flat(fill, edge, bw, 34, 0))
		(n["icon"] as TextureRect).modulate = Color(1, 1, 1) if unlocked else Color(0.4, 0.4, 0.45)
		(n["pips"] as Label).text = _pips(lv, max_lv)
		var nm: Label = n["name"]
		nm.add_theme_color_override("font_color", GOLD if sel else (Color(1, 1, 1) if unlocked else Color(0.6, 0.58, 0.66)))
	_canvas.queue_redraw()
	_refresh_detail()
	if not _reset_armed and _reset_label.text == "":
		_reset_label.text = "R: 스킬 초기화 (비용 20 SP, 찍은 포인트 환급)"
	elif _reset_armed:
		_reset_label.text = "정말 초기화할까요? R 한 번 더 (비용 20 SP)"


func _refresh_detail() -> void:
	var s := _skill(_sel_id)
	if s.is_empty():
		return
	var id := str(s["id"])
	var lv := MetaService.level(id)
	var max_lv: int = (s["costs"] as Array).size()
	var cost := MetaService.next_cost(id)
	var effects: Array = s.get("effects", [])
	_d_icon.texture = load(ART + "icon_%s.png" % id)
	_d_name.text = str(s["name"])
	var passive := str(s["kind"]) == "passive"
	_d_tag.text = "패시브 스킬" if passive else "액티브 스킬"
	_d_tag.add_theme_color_override("font_color", Color(0.7, 1, 0.7) if passive else Color(0.7, 0.85, 1))
	_d_tag_box.add_theme_stylebox_override("panel", _flat(Color(0.15, 0.3, 0.2) if passive else Color(0.15, 0.24, 0.38), Color(0, 0, 0, 0), 0, 10, 4))
	_d_lv.text = "Lv. %d / %d" % [lv, max_lv]
	_d_now.text = str(effects[lv - 1]) if lv > 0 and lv <= effects.size() else "아직 찍지 않았어요"
	_d_next.text = str(effects[lv]) if lv < effects.size() else "최대 레벨입니다"
	_d_cost.text = "%d SP" % cost if cost >= 0 else "-"
	if cost < 0:
		_d_state.text = ""
		_buy.text = "최대 레벨"
	elif not MetaService.requirement_met(id):
		_d_state.text = "잠김: %s Lv %d 이상이 필요해요" % [str(_skill(str(s["requires"])).get("name", s["requires"])), int(s["req_level"])]
		_buy.text = "잠김"
	elif MetaService.points < cost:
		_d_state.text = "포인트가 %d 모자라요" % (cost - MetaService.points)
		_buy.text = "포인트 부족"
	else:
		_d_state.text = "Enter 로 찍을 수 있어요"
		_buy.text = "스킬 강화 (Enter)"
	_buy.disabled = not MetaService.can_upgrade(id)


func _on_buy_pressed() -> void:
	if _sel_id != "":
		_upgrade(_sel_id)


func _upgrade(id: String) -> void:
	MetaService.upgrade(id)
	refresh()
