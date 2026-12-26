## 메인 메뉴에서 여는 마법서. 스킬 규칙과 재화는 MetaService가 관리한다.
## 왼쪽은 방사형 스킬 트리 (확대 · 이동 · 단계별 공개), 오른쪽은 상세창.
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
## 트리 전용 그림 (art/ui/skill/tree): 배경 · 마법진 · 뿌리 텍스처 · 잎
const TREE_ART := ART + "tree/"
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
## 연결선 발광: 선행을 찍으면 그 아래 선이 켜지고, 자식까지 찍으면 더 밝아진다
const GLOW_COLOR := Color("#FFD76A")
## 뿌리 텍스처 실루엣을 따라 번지는 발광 (블러 + 덧셈 합성). 넓은 단색 띠 대신 쓴다
const GLOW_WIDTH := 22.0
const GLOW_SHADER := """
shader_type canvas_item;
render_mode blend_add;
uniform vec4 glow_color : source_color = vec4(1.0, 0.84, 0.45, 1.0);
uniform float spread = 2.5;
uniform float strength = 0.55;
void fragment() {
	vec2 step_uv = TEXTURE_PIXEL_SIZE * spread;
	float a = 0.0;
	for (int x = -2; x <= 2; x++) {
		for (int y = -2; y <= 2; y++) {
			a += texture(TEXTURE, UV + vec2(float(x), float(y)) * step_uv).a;
		}
	}
	a /= 25.0;
	COLOR = vec4(glow_color.rgb * a * strength * COLOR.a, 1.0);
}
"""
static var _glow_material: ShaderMaterial
const GLOW_PARENT := 0.5
const GLOW_CHILD := 0.85
const GLOW_TIME := 0.4
## 뿌리 경로: 부모 → 자식 직선을 완만한 2차 곡선으로 (직선 길이 × BEND_RATIO 만큼 바깥으로 휨, 결정론적)
const BEND_RATIO := 0.16
const PATH_SAMPLES := 24
## 빛 흐름: 점등 완료 후 부모 → 자식 방향으로 짧은 빛 덩어리가 흐른다 (길이 비율, 시간), 이후 감쇠
const FLOW_LEN := 0.25
const FLOW_TIME := 0.7
const FLOW_FADE := 0.35
const DETAIL_TIME := 0.15
const BUTTON_HOVER_SCALE := 1.03
const BUTTON_PRESS_SCALE := 0.97

## 트리 영역 (캔버스 좌표). 확대 · 이동은 이 사각형 안에서만 일어난다
const TREE_RECT := Rect2(40, 180, 920, 668)
const ZOOM_START := 0.8
const ZOOM_MAX := 2.0
const ZOOM_STEP := 1.15
## 화면 이동 · 연결선 성장 · 신규 노드 등장 (초기값)
const PAN_TIME := 0.3
const GROW_TIME := 0.4
const APPEAR_TIME := 0.25
## 트리 바깥 여백 (이름표 · 보석 포함). 전체 보기 배율 계산에 쓴다
const BOUNDS_PAD := Vector2(80, 80)
const LINK_END_GAP := 4.0
## 마법진 그림 배율 (1254px 원본 → 월드 단위). 측정한 원 반지름 (약 227 · 362 · 492 px) 이 방사 깊이 1 · 2 · 3 (258 · 412 · 560) 과 맞도록 1.138
const MAGIC_SCALE := 1.138
## 마법진: 바탕은 흐리게 두고, 깊이 0 (중앙) · 1 · 2 · 3 띠를 해당 깊이 스킬이 모두 최대 레벨이면 켠다 (중앙 띠는 Depth 1 과 겹치지 않는다)
const MAGIC_BASE_ALPHA := 0.25
const RING_FADE_TIME := 0.4
## 점등 띠 바깥 경계 (UV): 중앙 Depth 0 (안쪽 링 ~84px 까지), Depth 1 (~302px 까지), Depth 2, Depth 3
const RING_UV_EDGES := [0.0695, 0.241, 0.3525, 0.5]
const RING_SHADER := """
shader_type canvas_item;
uniform float r_in = 0.0;
uniform float r_out = 0.5;
uniform float soft = 0.004;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float d = distance(UV, vec2(0.5));
	float m = smoothstep(r_in - soft, r_in + soft, d) * (1.0 - smoothstep(r_out - soft, r_out + soft, d));
	COLOR = vec4(c.rgb, c.a * m);
}
"""

# 고정 좌표 (캔버스 단위, 원점 = 획득 SP 증가). 마법진 그림 (MAGIC_SCALE 1.138) 의 링 선 중심 251 · 437 · 570 에 깊이 1 · 2 · 3 을 맞췄다 (이중선의 가운데를 쟀다).
# 최초 5방향 -90 · -18 · 54 · 126 · 198 도는 그림의 외곽 장식 방향과 같다. 각 가지는 ±36도 부채꼴을 하위 잎 개수 비율로 나눴다.
# 신규 공개 때 이 좌표는 바뀌지 않는다. 트리에는 스킬 이름을 쓰지 않는다 (블러 아이콘 · 습득 아이콘 모두 이름 없이 구분).
const POS := {
	"sp_gain": Vector2(0, 0),
	"speed": Vector2(0, -251),
	"dash": Vector2(-90.9, -427.5),
	"light_step": Vector2(-231.8, -520.7),
	"swift_delivery": Vector2(0, -570),
	"reroll_free": Vector2(177.7, -399.2),
	"bag_skill": Vector2(238.7, -77.6),
	"sort_master": Vector2(353.5, -256.9),
	"auto_sort": Vector2(461.1, -335),
	"time_bonus": Vector2(437, 0),
	"boss_time": Vector2(570, 0),
	"pickup_skill": Vector2(147.5, 203.1),
	"find_same": Vector2(353.5, 256.9),
	"quest_mark": Vector2(461.1, 335),
	"shelf_skill": Vector2(135, 415.6),
	"slot_skill": Vector2(176.1, 542.1),
	"fail_limit": Vector2(-147.5, 203.1),
	"floor_skill": Vector2(-177.7, 399.2),
	"temp_store": Vector2(-118.5, 557.5),
	"time_stop": Vector2(-335, 461.1),
	"guard": Vector2(-378.5, 218.5),
	"auto_pick": Vector2(-238.7, -77.6),
	"sell_auto": Vector2(-437, 0),
	"magic_light": Vector2(-353.5, -256.9),
	"sleep_time": Vector2(-461.1, -335),
}
# 아이콘 번호 (art/ui/skill/icons/nodeNN.png). 스킬북 · 도감 · V2.2 증강 카드 · HUD 모두 icon_path 로 같은 그림을 쓴다
const ICON_NUMBERS := {"sp_gain": 0, "speed": 1, "dash": 7, "pickup_skill": 3, "light_step": 6, "find_same": 5, "swift_delivery": 4, "quest_mark": 2, "fail_limit": 11, "time_bonus": 9, "floor_skill": 8, "boss_time": 13, "sleep_time": 12, "time_stop": 10, "magic_light": 20, "guard": 14, "bag_skill": 15, "shelf_skill": 16, "sort_master": 21, "slot_skill": 19, "auto_sort": 17, "temp_store": 18, "auto_pick": 23, "sell_auto": 25, "reroll_free": 26}

## 아이콘 파일을 따로 쓰는 스킬 (번호 대신 그림 파일): 수면 시간 (달과 베개, 기존 그림), 시간 정지 (정지 시계)
const ICON_FILES := {
	"sleep_time": ICON_DIR + "icon_sleep_time.png",
	"time_stop": ICON_DIR + "icon_time_stop.png",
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
## 트리 뷰포트 (클립됨). 안의 _world 만 확대 · 이동한다 (캔버스 · 상세창은 그대로)
var _viewport := Panel.new()
var _world := Control.new()
var _decor := Control.new()
var _magic := Sprite2D.new()
## 깊이 1 · 2 · 3 링 띠 (켜짐 투명도 0 → 1)
var _bands: Array[Sprite2D] = []
var _band_on: Array[bool] = [false, false, false, false]
var _depth: Dictionary[String, int] = {}
var _links := Control.new()
## 실제 선행 연결선 (뿌리 텍스처 Line2D). 키는 자식 스킬 id
var _lines: Dictionary[String, Line2D] = {}
var _glows: Dictionary[String, Line2D] = {}
## 부모 → 자식 곡선 경로 (한 번 계산하고 고정), 경로 길이, 빛 흐름 선
var _paths: Dictionary[String, PackedVector2Array] = {}
var _flows: Dictionary[String, Line2D] = {}
var _flow_busy: Dictionary[String, bool] = {}
var _glow_target: Dictionary[String, float] = {}
var _root_texture: Texture2D
var _nodes: Dictionary[String, BookNode] = {}
## 선행 → 직계 하위 목록 (공개 계산용)
var _children: Dictionary[String, Array] = {}
## 공개 여부 (노드 · 이름표 · 들어오는 연결선). 이번 refresh 에서 계산한다
var _revealed: Dictionary[String, bool] = {}
## 연결선 성장 진행도 (0~1). 공개된 직후 부모에서 자식 방향으로 늘어난다
var _grow: Dictionary[String, float] = {}
var _bounds := Rect2()
var _animate_reveal := true
var _pan_tween: Tween
var _drag := false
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

	_build_tree()
	_build_headings()
	_build_detail()
	SettingsService.changed.connect(refresh)
	hide()


func _fit_book() -> void:
	var factor := minf(size.x / CANVAS.x, size.y / CANVAS.y)
	_canvas.scale = Vector2.ONE * factor
	_canvas.position = (size - CANVAS * factor) * 0.5


func _build_headings() -> void:
	_plaque("title", Vector2(315, 65), Vector2(380, 81), "관리인의 스킬", 31, INK)
	_points = _plaque("category", Vector2(601, 78), Vector2(190, 38), "", 19)
	_rebirths = _plaque("category", Vector2(823, 78), Vector2(190, 38), "", 19)
	_button("action", Rect2(40, 124, 200, 46), 18, _fit_all).text = "전체 보기"


## 트리 뷰포트 · 노드 · 이름표 · 연결선 · 장식을 만든다. 좌표는 POS 한 곳에서만 읽는다
func _build_tree() -> void:
	for s in MetaService.SKILLS:
		_children[str(s["id"])] = []
	for s in MetaService.SKILLS:
		var req = s.get("requires")
		if req != null:
			_children[str(req)].append(str(s["id"]))
	var lo := Vector2(INF, INF)
	var hi := -lo
	for id in POS:
		lo = lo.min(POS[id])
		hi = hi.max(POS[id])
	_bounds = Rect2(lo - BOUNDS_PAD, hi - lo + BOUNDS_PAD * 2.0)

	_viewport.position = TREE_RECT.position
	_viewport.size = TREE_RECT.size
	_viewport.clip_contents = true
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color("#1f1030")
	frame.border_color = Color("#a77a35")
	frame.set_border_width_all(2)
	frame.set_corner_radius_all(14)
	_viewport.add_theme_stylebox_override("panel", frame)
	_canvas.add_child(_viewport)
	_viewport.gui_input.connect(_on_viewport_input)

	var backdrop := TextureRect.new()
	backdrop.texture = _texture(TREE_ART + "skill_tree_background.png")
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.position = Vector2.ONE * 2.0
	backdrop.size = TREE_RECT.size - Vector2.ONE * 4.0
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_viewport.add_child(backdrop)

	_viewport.add_child(_world)
	_world.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_decor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world.add_child(_decor)
	_magic.texture = _texture(TREE_ART + "skill_tree_magic_circle.png")
	_magic.scale = Vector2.ONE * MAGIC_SCALE
	_magic.modulate.a = MAGIC_BASE_ALPHA
	_decor.add_child(_magic)
	var ring_shader := Shader.new()
	ring_shader.code = RING_SHADER
	var inner := 0.0
	for k in RING_UV_EDGES.size():
		var band := Sprite2D.new()
		band.texture = _magic.texture
		band.scale = _magic.scale
		var mat := ShaderMaterial.new()
		mat.shader = ring_shader
		mat.set_shader_parameter("r_in", inner)
		mat.set_shader_parameter("r_out", RING_UV_EDGES[k])
		band.material = mat
		band.modulate.a = 0.0
		_decor.add_child(band)
		_bands.append(band)
		inner = RING_UV_EDGES[k]
	_compute_depth()
	_links.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world.add_child(_links)
	_root_texture = _texture(TREE_ART + "skill_tree_root_texture.png")
	for skill in MetaService.SKILLS:
		var id := str(skill["id"])
		if skill.get("requires") == null:
			continue
		var glow := Line2D.new()
		glow.width = GLOW_WIDTH
		glow.texture = _root_texture
		glow.texture_mode = Line2D.LINE_TEXTURE_TILE
		glow.width_curve = _taper_curve()
		glow.material = _glow_material_shared()
		glow.default_color = Color(1, 1, 1, 0.0)
		glow.joint_mode = Line2D.LINE_JOINT_ROUND
		_links.add_child(glow)
		_glows[id] = glow
		var parent := str(skill["requires"])
		_paths[id] = link_path(POS[parent], POS[id], _dia(parent), _dia(id))
		var line := Line2D.new()
		line.width = 14.0
		line.width_curve = _taper_curve()
		line.texture = _root_texture
		line.texture_mode = Line2D.LINE_TEXTURE_TILE
		line.joint_mode = Line2D.LINE_JOINT_ROUND
		_links.add_child(line)
		_lines[id] = line
		var flow := Line2D.new()
		flow.width = 5.0
		var fade := Gradient.new()
		fade.set_offset(0, 0.0)
		fade.set_color(0, Color(1.0, 0.95, 0.7, 0.0))
		fade.add_point(0.5, Color(1.0, 0.95, 0.7, 1.0))
		fade.set_color(fade.get_point_count() - 1, Color(1.0, 0.95, 0.7, 0.0))
		flow.gradient = fade
		flow.default_color = Color(1, 1, 1, 0.0)
		flow.visible = false
		_links.add_child(flow)
		_flows[id] = flow
	for skill in MetaService.SKILLS:
		_add_node(skill)
	_tween_view(ZOOM_START, _clamped_pos(TREE_RECT.size * 0.5 - POS["sp_gain"] * ZOOM_START, ZOOM_START), false)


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


func _icon(id: String) -> Texture2D:
	return _texture(icon_path(id))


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


## 노드 한 개와 이름표 한 개. 클릭하면 선택하고 그 자리로 이동한다
func _add_node(skill: Dictionary) -> void:
	var id := str(skill["id"])
	var node := BookNode.new()
	node.name = "skill-%s" % id
	var diameter := _dia(id)
	node.setup(diameter, (skill["costs"] as Array).size())
	node.position = POS[id] - node.size * 0.5
	node.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_on_node_clicked(id)
			node.accept_event())
	_world.add_child(node)
	_nodes[id] = node



func _dia(id: String) -> float:
	if id == "sp_gain":
		return 88.0
	return 64.0


## 실제 선행 연결선: 부모 가장자리 → 자식 가장자리. 뿌리 텍스처 Line2D 로 그리고, 공개 직후에는 부모 쪽에서 자라난다
func _update_links() -> void:
	for s in MetaService.SKILLS:
		var req = s.get("requires")
		if req == null:
			continue
		var id := str(s["id"])
		var line: Line2D = _lines[id]
		var glow: Line2D = _glows[id]
		if not _revealed.get(id, false):
			line.visible = false
			glow.visible = false
			continue
		var parent := str(req)
		var grow: float = _grow.get(id, 1.0)
		var pts := arc_slice(_paths[id], 0.0, grow)
		line.visible = pts.size() >= 2
		line.points = pts
		line.default_color = _link_color(parent, id)
		glow.visible = line.visible
		glow.points = pts
		_set_glow(id, _glow_level(parent, id))


## 부모 → 자식 곡선 경로. a · b 는 노드 중심, da · db 는 지름. 양 끝은 노드 가장자리에서 조금 띄운다
## 휨 방향은 원점 (획득 SP 증가) 쪽이 아닌 바깥쪽으로 고정한다 (같은 입력이면 항상 같은 경로)
static func link_path(a: Vector2, b: Vector2, da: float, db: float) -> PackedVector2Array:
	var d := b - a
	var len := d.length()
	var u := d / len
	var s := a + u * (da * 0.5 + LINK_END_GAP)
	var e := b - u * (db * 0.5 + LINK_END_GAP)
	var mid := (s + e) * 0.5
	var n := Vector2(-u.y, u.x)
	if n.dot(mid) < 0.0:
		n = -n
	var c := mid + n * BEND_RATIO * s.distance_to(e)
	var pts := PackedVector2Array()
	for i in PATH_SAMPLES + 1:
		var t := float(i) / PATH_SAMPLES
		pts.append((1.0 - t) * (1.0 - t) * s + 2.0 * (1.0 - t) * t * c + t * t * e)
	return pts


## 경로의 길이 비율 g0 ~ g1 구간 (호 길이 기준). 끝점은 선분 위에서 보간한다. 뿌리 성장 · 빛 흐름이 같이 쓴다
static func arc_slice(pts: PackedVector2Array, g0: float, g1: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	if pts.size() < 2 or g1 <= g0:
		return out
	var total := 0.0
	for i in pts.size() - 1:
		total += pts[i].distance_to(pts[i + 1])
	var from := total * clampf(g0, 0.0, 1.0)
	var to := total * clampf(g1, 0.0, 1.0)
	var acc := 0.0
	for i in pts.size() - 1:
		var seg := pts[i].distance_to(pts[i + 1])
		var seg_end := acc + seg
		if seg > 0.0 and seg_end >= from and acc <= to:
			if out.is_empty():
				out.append(pts[i].lerp(pts[i + 1], clampf((from - acc) / seg, 0.0, 1.0)))
			if seg_end >= to:
				out.append(pts[i].lerp(pts[i + 1], clampf((to - acc) / seg, 0.0, 1.0)))
				break
			out.append(pts[i + 1])
		acc = seg_end
	return out


## 뿌리 끝이 가늘어지는 폭 곡선 (위치 0 = 부모 쪽 굵게, 1 = 자식 쪽 가늘게)
static var _taper: Curve
static func _taper_curve() -> Curve:
	if _taper == null:
		_taper = Curve.new()
		_taper.add_point(Vector2(0.0, 1.0))
		_taper.add_point(Vector2(0.6, 0.85))
		_taper.add_point(Vector2(1.0, 0.3))
	return _taper


## 발광 재질 (모든 연결선이 같이 쓴다)
static func _glow_material_shared() -> ShaderMaterial:
	if _glow_material == null:
		var shader := Shader.new()
		shader.code = GLOW_SHADER
		_glow_material = ShaderMaterial.new()
		_glow_material.shader = shader
		_glow_material.set_shader_parameter("glow_color", Color(GLOW_COLOR))
	return _glow_material


## 발광 강도: 선행 미습득 0, 선행 습득 GLOW_PARENT, 자식도 습득 GLOW_CHILD
func _glow_level(parent_id: String, child_id: String) -> float:
	if MetaService.level(child_id) > 0:
		return GLOW_CHILD
	if MetaService.level(parent_id) > 0:
		return GLOW_PARENT
	return 0.0


func _set_glow(id: String, level: float) -> void:
	if _glow_target.get(id, -1.0) == level:
		return
	var rising: bool = level > _glow_target.get(id, 0.0)
	_glow_target[id] = level
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(_glows[id], "default_color:a", level, GLOW_TIME)
	if rising and _grow.get(id, 1.0) >= 1.0:
		_run_flow(id)


## 빛 흐름: 경로를 따라 짧은 금빛 덩어리가 부모 → 자식으로 지나가고, 끝나면 감쇠한다
func _run_flow(id: String) -> void:
	if _flow_busy.get(id, false):
		return
	_flow_busy[id] = true
	var flow: Line2D = _flows[id]
	flow.visible = true
	flow.modulate.a = 1.0
	var t := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_method(_set_flow.bind(id), 0.0, 1.0, FLOW_TIME)
	t.tween_property(flow, "modulate:a", 0.0, FLOW_FADE)
	t.tween_callback(func() -> void:
		flow.visible = false
		_flow_busy[id] = false)


func _set_flow(t: float, id: String) -> void:
	var pts := arc_slice(_paths[id], maxf(0.0, t - FLOW_LEN), t)
	_flows[id].points = pts


## 선행 조건 미충족: 잠금 색. 선행 충족 후 자식 습득 전: 선행 색. 자식 습득 중: 경로 색. 선행이 최대 레벨: 최대 색
func _link_color(parent_id: String, child_id: String) -> Color:
	if not MetaService.requirement_met(child_id):
		return LINE_OFF
	if MetaService.level(parent_id) >= _skill(parent_id)["costs"].size():
		return LINE_MAX
	if MetaService.level(child_id) > 0:
		return LINE_PATH
	return LINE_MET


## 습득한 스킬 비율 (마법진 완성도)
## 깊이 (루트 0, 1단계 1 · 2단계 2 · 3단계 3) 을 선행 관계에서 계산한다
func _compute_depth() -> void:
	for id in _children.get("sp_gain", []):
		_depth_walk(str(id), 1)
	_depth["sp_gain"] = 0


func _depth_walk(id: String, d: int) -> void:
	_depth[id] = d
	for c in _children.get(id, []):
		_depth_walk(str(c), d + 1)


## 깊이 k (1~3) 의 스킬이 모두 최대 레벨이면 그 링이 켜진다
func _ring_complete(k: int) -> bool:
	var any := false
	for s in MetaService.SKILLS:
		var id := str(s["id"])
		if _depth.get(id, -1) != k:
			continue
		any = true
		if MetaService.level(id) < (s["costs"] as Array).size():
			return false
	return any


func _update_rings() -> void:
	for k in _bands.size():
		var on := _ring_complete(k)
		if on == _band_on[k]:
			continue
		_band_on[k] = on
		var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tween.tween_property(_bands[k], "modulate:a", 1.0 if on else 0.0, RING_FADE_TIME)


func _progress() -> float:
	var learned := 0
	for s in MetaService.SKILLS:
		if MetaService.level(str(s["id"])) > 0:
			learned += 1
	return float(learned) / maxf(1.0, float(MetaService.SKILLS.size()))


## 공개 규칙: 습득했거나, 선행이 없거나 (루트), 선행을 습득했거나, 아래에 습득한 스킬이 있으면 (경로 유지) 공개
func _is_revealed(id: String) -> bool:
	if MetaService.level(id) > 0:
		return true
	var req = _skill(id).get("requires")
	if req == null or MetaService.level(str(req)) > 0:
		return true
	return _subtree_learned(id)


func _subtree_learned(id: String) -> bool:
	for child in _children.get(id, []):
		if MetaService.level(child) > 0 or _subtree_learned(child):
			return true
	return false


func _update_reveal() -> void:
	_revealed.clear()
	for s in MetaService.SKILLS:
		var id := str(s["id"])
		_revealed[id] = _is_revealed(id)


## 신규 공개: 연결선이 부모에서 자라고, 노드 · 이름표가 잠시 뒤 나타난다
func _appear(id: String) -> void:
	var node := _nodes[id]
	node.modulate.a = 0.0
	var fade := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	fade.tween_property(node, "modulate:a", 1.0, APPEAR_TIME).set_delay(GROW_TIME * 0.6)
	_grow[id] = 0.0
	var grow := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	grow.tween_method(_set_grow.bind(id), 0.0, 1.0, GROW_TIME)


func _set_grow(value: float, id: String) -> void:
	_grow[id] = value
	_update_links()
	if value >= 1.0 and _glow_target.get(id, 0.0) > 0.0:
		_run_flow(id)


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
	# 열 때는 현재 상태를 그대로 보여준다 (연출 없이 공개 상태만 맞춘다)
	_animate_reveal = false
	refresh()
	_animate_reveal = true
	_tween_view(ZOOM_START, _clamped_pos(TREE_RECT.size * 0.5 - POS[_sel_id] * ZOOM_START, ZOOM_START), false)


func _close() -> void:
	hide()
	closed.emit()


func _input(event: InputEvent) -> void:
	if DebugMenu.blocking():
		return  # 전역 디버그 메뉴가 열려 있으면 이 화면은 입력을 받지 않는다
	if not visible:
		return
	# 트리 빈 공간 드래그 (화면 이동). 손을 뗄 때까지 마우스 움직임을 받는다
	if _drag and event is InputEventMouseMotion:
		_world.position = _clamped_pos(_world.position + event.relative / _canvas.scale.x, _world.scale.x)
		get_viewport().set_input_as_handled()
		return
	if _drag and event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_drag = false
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
	elif GrowthUi.is_confirm_key(event) and _sel_id != "" and not _back.has_focus():
		_upgrade(_sel_id)  # 뒤로에 포커스가 있으면 확인 키는 버튼이 처리한다 (OBS-P04: 살 스킬이 없을 때 Enter 가 닫지 못하던 문제)
	else:
		return
	get_viewport().set_input_as_handled()


## 트리 빈 공간: 드래그 시작 · 휠 확대 · 축소 (커서 기준)
func _on_viewport_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_drag = true
			if _pan_tween:
				_pan_tween.kill()
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_at(event.position, ZOOM_STEP)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_at(event.position, 1.0 / ZOOM_STEP)
		else:
			return
		_viewport.accept_event()


func _on_node_clicked(id: String) -> void:
	if not _revealed.get(id, false):
		return
	_reset_selected = false
	_sel_id = id
	refresh()
	_center_on(id)


## 방향키: 그 방향(±45도 안)에서 가장 가까운 공개된 스킬로 옮기고 그 자리로 이동한다. 숨은 스킬은 건너뛴다
func _move(dir: Vector2) -> void:
	if _sel_id == "":
		return
	var from: Vector2 = POS[_sel_id]
	var best := ""
	var best_score := INF
	# 1차: 그 방향 ±45도 안에서 가장 가까운 공개 스킬. 없으면 2차: 그 방향 반평면 안에서 가장 가까운 스킬 (반대로 가지 않는다)
	for cone in [true, false]:
		for s in MetaService.SKILLS:
			var id := str(s["id"])
			if id == _sel_id or not _revealed.get(id, false):
				continue
			var d: Vector2 = (POS[id] as Vector2) - from
			var along := d.dot(dir)
			if along <= 0.0:
				continue
			var across := absf(d.x * dir.y - d.y * dir.x)
			if cone and across > along:
				continue
			var score := along + across * 2.0
			if score < best_score:
				best_score = score
				best = id
		if best != "":
			break
	if best != "":
		_sel_id = best
		refresh()
		_center_on(best)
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
		refresh()
		_center_on(_sel_id)
		return
	elif MetaService.save_error:
		_reset_label.text = tr("저장하지 못해 초기화를 취소했어요 (저장 공간을 확인해 주세요)")
	else:
		_reset_label.text = tr("포인트가 모자라요 (초기화 비용 %d SP)") % RESET_FEE
	refresh()


## 전체 보기: 트리 전체가 보이는 배율 (최소 배율) 로 가운데에 맞춘다
func _fit_all() -> void:
	var zoom := _fit_zoom()
	_tween_view(zoom, _clamped_pos(TREE_RECT.size * 0.5 - _bounds.get_center() * zoom, zoom))


## 최소 배율: 트리 전체 (여백 포함) 가 뷰포트 안에 들어오는 배율
func _fit_zoom() -> float:
	return minf(TREE_RECT.size.x / _bounds.size.x, TREE_RECT.size.y / _bounds.size.y)


func _center_on(id: String) -> void:
	var zoom := _world.scale.x
	_tween_view(zoom, _clamped_pos(TREE_RECT.size * 0.5 - POS[id] * zoom, zoom))


## 커서 위치를 고정하고 배율을 바꾼다. 배율은 전체 보기 배율 이상 · ZOOM_MAX 이하
func _zoom_at(anchor: Vector2, factor: float) -> void:
	if _pan_tween:
		_pan_tween.kill()
	var old := _world.scale.x
	var zoom := clampf(old * factor, _fit_zoom(), ZOOM_MAX)
	var world_point := (anchor - _world.position) / old
	_world.scale = Vector2.ONE * zoom
	_world.position = _clamped_pos(anchor - world_point * zoom, zoom)


## 배율 · 위치를 함께 옮긴다 (animate 이면 PAN_TIME 동안 부드럽게)
func _tween_view(zoom: float, pos: Vector2, animate := true) -> void:
	if _pan_tween:
		_pan_tween.kill()
		_pan_tween = null
	if not animate:
		_world.scale = Vector2.ONE * zoom
		_world.position = pos
		return
	_pan_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_pan_tween.tween_property(_world, "position", pos, PAN_TIME)
	_pan_tween.tween_property(_world, "scale", Vector2.ONE * zoom, PAN_TIME)


## 트리 바깥이 뷰포트 밖으로 너무 멀리 나가지 않게 위치를 제한한다. 트리가 뷰포트보다 작으면 가운데에 둔다
func _clamped_pos(pos: Vector2, zoom: float) -> Vector2:
	var view := TREE_RECT.size
	var low := view - (_bounds.position + _bounds.size) * zoom
	var high := -_bounds.position * zoom
	var out := pos
	for axis in 2:
		if low[axis] > high[axis]:
			out[axis] = view[axis] * 0.5 - _bounds.get_center()[axis] * zoom
		else:
			out[axis] = clampf(pos[axis], low[axis], high[axis])
	return out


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
	_update_reveal()
	for skill in MetaService.SKILLS:
		var id := str(skill["id"])
		var lv := MetaService.level(id)
		var node := _nodes[id]
		var shown: bool = _revealed.get(id, false)
		var newly := shown and not node.visible
		node.visible = shown
		if newly and _animate_reveal:
			_appear(id)
		node.update_state(_icon(id), _texture(STATE_DIR + _frame_state(id) + ".png"), empty, filled, lv, id == _sel_id and not _reset_selected)
		# 미습득: 물음표만 보인다. 최초 습득 순간 실제 아이콘으로 바뀐다
		node.set_mystery(lv == 0)
	_update_links()
	_update_rings()
	_refresh_detail()
	_reset_button.text = tr("정말 초기화? 한 번 더 누르기 (%d SP)") % RESET_FEE if _reset_armed else tr("스킬 초기화 (%d SP, 포인트 환급)") % RESET_FEE
	_fit_text(_reset_button, 18, 300 if _reset_armed else 336)
	PopupStyle.mark_danger(_reset_button, _reset_armed)
	_sync_button(_reset_button)
	if _reset_selected and not _reset_armed and _reset_label.text == "":
		_reset_label.text = tr("Enter: 초기화 선택 · ↑: 스킬로 돌아가기")
	_fit_text(_reset_label, 14, _reset_label.size.x)
	FontService.use_light(_reset_label)


## 우측 상세. 미습득 스킬은 이름 · 구매 SP · 선행 상태만 보여준다 (임시 사양). 아이콘 · 효과 · 수치 · 최대 레벨 · 종류는 숨긴다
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
	var learned := lv > 0
	var max_lv: int = (s["costs"] as Array).size()
	var cost := MetaService.next_cost(id)
	var effects: Array = s["effects"]
	_d_icon.texture = _icon(id)
	_d_icon.material = null if learned else BookNode.unlearned_material()
	_d_frame.texture = _texture(STATE_DIR + _frame_state(id) + ".png")
	_d_name.text = tr(str(s["name"])) if learned else tr("???")
	var passive := str(s["kind"]) == "passive"
	_d_tag.text = ("패시브 스킬" if passive else "액티브 스킬") if learned else tr("종류는 습득 후 공개")
	_d_tag.add_theme_color_override("font_color", (Color("#235639") if passive else Color("#443674")) if learned else INK)
	_d_lv.text = "Lv. %d / %d" % [lv, max_lv] if learned else tr("아직 습득하지 않았어요")
	_d_now.text = tr(str(effects[lv - 1])) if lv > 0 and lv <= effects.size() else tr("아직 습득하지 않았어요")
	_d_next.text = (tr(str(effects[lv])) if lv < effects.size() else tr("최대 레벨입니다")) if learned else tr("습득하면 효과가 공개돼요")
	_d_cost.text = "%d SP" % cost if cost >= 0 else "–"
	if cost < 0:
		_d_state.text = ""
		_buy.text = "최대 레벨"
	elif not MetaService.requirement_met(id):
		_d_state.text = tr("선행 스킬을 먼저 습득해야 해요")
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
