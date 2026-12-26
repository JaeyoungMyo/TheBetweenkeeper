# 아공간 방: 벽, 선반, 플레이어, UI 연결 (U1)
class_name StorageRoom
extends Node2D

## 디버그 · 성능 테스트용 아이템 종류 전부 (data/items)
const ITEM_IDS := ["bat_wing", "battle_hammer", "black_iron_armor", "black_iron_sword", "boar_hide", "cactus",
	"camp_stew", "copper_ore", "copper_ring", "curved_sword", "dark_crystal", "dark_slime_gel",
	"demon_king_crown", "dragon_scales", "dried_jerky", "flame_crystal", "flame_flower", "flame_greatsword",
	"flame_slime_gel", "fur_leather_armor", "gargoyle_wing", "grilled_mushroom_skewer", "herb", "holy_sword",
	"ice_crystal", "imp_horn", "iron_armor", "iron_helmet", "iron_ore", "iron_sword",
	"leather_armor", "poison_slime_gel", "potion_hp", "potion_hp_l", "potion_hp_m", "royal_helmet",
	"ruby", "ruby_ring", "sandworm_carapace", "scorpion_tail", "scroll", "slime_gel",
	"traveler_bread", "wolf_fang", "wooden_sword", "yeti_fur"]
## 맵: 화면 전체 (위 HUD · 아래 진행 바 사이). 좌우 열은 없고, 보자기 · 선반 · 포탈 창은 맵 위에 뜬다 (INV-01, 03)
const START_SHELVES := 3
## 선반 최대 6개 (기본 3개 + 선반 추가 영구 스킬 최대 3단계, MAP-LAYOUT-01-R04-R01)
## 선반 그림은 최대 96 x 85 (6칸). 위치는 선반 바닥선 중심보다 42 위. 줄 사이에 서서 지나갈 공간을 둔다
const FLY_SECONDS := 0.3  # 줍기 · 넣기 · 꺼내기 날아가는 시간

var player: PlayerController
## 아공간 월드 (바닥 · 벽 · 선반 · 아이템 · 관리인). 야간 밝기는 이 노드에만 건다 (HUD · 용사 패널 · 말풍선은 밖에 둔다)
var world: Node2D
## 야간 덮개 (STEP03): 월드 안 (NIGHT_Z) 에서 바닥 · 선반 · 아이템 · 관리인을 덮는다. 조명 마스크가 있는 곳은 덮개를 걷는다.
## 화면 덮개는 아래에 있는 모든 것을 덮는다. 전달 영역 (포탈) · 외곽선은 층을 올리지 않고 마스크로 밝기를 유지한다 (STEP05-FIX:
## 층을 올리면 관리인과 마지막 요청의 황금 포탈을 가린다). SP 연출 · 말풍선은 원래 이 값보다 위에 있다
const NIGHT_Z := 10
var night: NightOverlay
var _player_light: Sprite2D
var _player_radius_px := 0.0
## 선반 조명 (선반과 같은 순서). 선반을 다시 만들면 같이 다시 만든다
var _shelf_lights: Array[Sprite2D] = []
## 찾기 · 긴급 요청 외곽선의 밝기 유지 (마스크 안)
var outline_layer: OutlineLayer
var growth: GrowthUi
## 마지막으로 다가간 선반
var shelf: StorageFacility
var shelves: Array[StorageFacility] = []
var views: Dictionary = {}
## E 창 (보자기 창, INV-03). 열려 있는 동안 inventory_mode 를 따른다
var inventory: InventoryWindow
var sp_fx: SpGainFx  # SP 획득 공통 연출 (STEP-04)
## 플레이어가 전달구역 위에 서 있는지 · 전달구역이 열렸는지 (던전 UI 가 채운다)
var zone_check: Callable
var zone_open_check: Callable
## 자동 정리가 보자기에 남길 아이템 (긴급 요청에 필요한 것). dungeon_ui 가 wants_for_quest 를 넣는다
var keep_for_quest: Callable
## 전달 모드 끌어 놓기 (던전 UI 가 채운다): zone_deliver(ids) -> 넣은 개수, zone_take_back(ids) -> 되찾은 개수
var zone_deliver: Callable
var express_deliver: Callable  # V2.2 D06: (아이템, 선반) → 전달 영역으로 바로 보냈으면 true
var zone_take_back: Callable
var message: Label
## 지속 주문서 효과 아이콘 목록
var magic_box: VBoxContainer
var skill_bar: ActiveSkillBar
## 액티브 스킬 칸 전용 레이어 (CanvasLayer 3). 마지막 요청 중에는 칸 자체를 숨긴다 (보관실 HUD 와 같은 방식)
var _skill_layer: CanvasLayer
## 현재 런 보유 증강 HUD (좌측 하단, 스킬 칸과 같은 레이어) 와 그 낙하 금지 영역
var augment_hud: AugmentHud
var _augment_guard := Rect2()
var _magic_ids: Array = []
## 이름과 남은 초를 보여 줄 남은 시간 (주문서를 먹은 뒤 2초). 아이콘은 항상 보인다
const MAGIC_TEXT_SECONDS := 2.0
var _magic_text_left := 0.0
## 선반 말고도 아이템이 떨어지면 안 되는 영역 (전달 영역). 던전 UI 가 채운다
var extra_blocked: Array = []


func _ready() -> void:
	_magic_rng.randomize()
	MagicService.changed.connect(_refresh)
	MagicService.expired.connect(_on_magic_expired)
	# P05-02: 액티브 스킬 HUD 판 (화면 고정, 최대 5종 기준) 위에는 아이템이 떨어지지 않게 한다
	extra_blocked.append(ActiveSkillBar.drop_guard_rect())
	ItemManager.floor_blocked = extra_blocked.duplicate()
	world = Node2D.new()
	world.name = "World"
	add_child(world)
	night = NightOverlay.new()
	night.name = "NightOverlay"
	night.z_index = NIGHT_Z
	world.add_child(night)
	night.setup(WorldView.floor_area(), WorldView.zoom())
	_player_light = night.add_circle(Vector2.ZERO, NightDim.player_radius_px())
	outline_layer = OutlineLayer.new()
	outline_layer.name = "OutlineLayer"
	outline_layer.room = self
	night.add_mask_node(outline_layer)
	_build_room()
	_setup_trial_camera()
	ItemManager.floor_bounds = WorldView.play_floor()
	# 자동 낙하 전용 영역 (ITEM-DROP-AREA-01): 바닥 페이드 안쪽 (아이템 본체 + 외곽선 여유)
	ItemManager.auto_drop_bounds = WorldView.auto_drop_zone(ItemManager.ITEM_HALF + ItemManager.ITEM_OUTLINE_PAD)
	_build_ui()
	ItemManager.item_state_changed.connect(_on_state_changed)
	ItemManager.store_rejected.connect(_on_store_rejected)
	ItemManager.capacity_changed.connect(_on_capacity_changed)
	DungeonManager.delivery_changed.connect(_refresh_inventory_zone)
	_refresh()


## 용사의 마지막 요청 모드 (진엔딩 5-2). null 이면 일반 창고다.
## 기존 전달 영역 (dungeon_ui.gd DELIVERY_SHELF 와 같은 값). 마지막 요청 포탈 위치로 재사용한다

var last_request: LastRequestMode = null
var _last_request_layer: CanvasLayer = null
## 숨긴 HUD 노드와 원래 visible 값 (복구용). 일시정지 · 설정 · 증강 · 디버그 메뉴와 저장 오류 안내는 숨기지 않는다
var _last_request_hidden: Array = []
var _last_request_hint_text := ""


## 마지막 요청 모드로 들어간다. 창고 상태 (선반 · 아이템 · 가방 · 레벨 · 스킬) 는 건드리지 않는다.
## 일반 HUD 는 숨기고, 요청 문구 창과 금빛 포탈만 보인다. 이미 켜져 있으면 아무 일도 하지 않는다.
func enter_last_request() -> LastRequestMode:
	if last_request != null and last_request.active:
		return last_request
	if last_request == null:
		last_request = LastRequestMode.new()
		add_child(last_request)
	# 황금빛 포탈 = 기존 전달 영역 (새 출구 아님). 던전 UI 가 채운 zone_click_rect 를 우선 쓰고, 없으면 같은 값을 쓴다
	var pod := zone_click_rect if zone_click_rect.size != Vector2.ZERO else WorldView.delivery_zone()
	last_request.enter(pod, player.feet_position())
	if player.has_method("set_dash_disabled"):
		player.set_dash_disabled(true)
	player.locked = false
	_hide_hud_for_last_request()
	_hide_delivery_art_for_last_request()
	_build_last_request_layer()
	return last_request


## 마지막 요청 모드를 끈다 (5-3 의 정산 · 화면 전환 뒤 호출). 숨겼던 HUD 를 되돌린다.
func exit_last_request() -> void:
	if last_request != null:
		last_request.exit()
	if player != null and player.has_method("set_dash_disabled"):
		player.set_dash_disabled(false)
	for rec in _last_request_hidden:
		var node: Node = rec["node"]
		if is_instance_valid(node):
			node.set("visible", bool(rec["visible"]))
	_last_request_hidden.clear()
	if _last_request_layer != null:
		_last_request_layer.queue_free()
		_last_request_layer = null


## HUD 숨김 (HUD 차단과 시스템 메뉴 차단을 구분한다).
## - 숨김: 창고 HUD (스킬 바 · 가방 · 보자기 창 · 알림 줄 등), 던전 UI (진행 · 요청 · 타이머 · 수면 · 가드).
## - 유지: 일시정지 메뉴 (ESC), 설정 · 도감 (일시정지 안에서 열림), 증강 창, 디버그 메뉴, 저장 오류 안내 (message 라벨).
func _hide_hud_for_last_request() -> void:
	_last_request_hidden.clear()
	var keep_message_layer: Node = message.get_parent() if message != null else null
	for child in get_children():
		if child is PauseMenu or child is GrowthUi or child is DebugMenu:
			continue
		if child == _last_request_layer or child == last_request:
			continue
		if not (child is CanvasLayer):
			continue
		if child == keep_message_layer:
			# 같은 레이어 안의 저장 오류 안내 (message) 는 남기고, 나머지 HUD 자식만 숨긴다
			for part in child.get_children():
				if part == message or not (part is CanvasItem) or not part.visible:
					continue
				_last_request_hidden.append({"node": part, "visible": true})
				part.set("visible", false)
			continue
		if child.visible:
			_last_request_hidden.append({"node": child, "visible": true})
			child.set("visible", false)
		if child == _skill_layer:
			# 스킬 칸 레이어 안의 칸도 따로 숨겨 기록한다 (복원은 같은 기록으로)
			for part in child.get_children():
				if part is CanvasItem and part.visible:
					_last_request_hidden.append({"node": part, "visible": true})
					part.set("visible", false)


func _last_request_tick() -> void:
	# 완료 신호는 LastRequestMode.completion_requested 로 한 번 나간다 (5-3 이 연결)
	last_request.check_feet(player.feet_position())


## P07 (PLAY-FIX-04): 황금 포탈 둘레에 일반 전달 영역 그림 (보라 러그 · 소용돌이, 판정보다 크게 퍼진다) 이 남지 않게
## 마지막 요청 동안만 숨긴다. 그림만 숨기고 영역 · 판정은 그대로이며, 모드를 끄면 HUD 와 같은 기록으로 되돌린다
func _hide_delivery_art_for_last_request() -> void:
	for n in ["delivery-floor", "delivery-glow"]:
		var art := world.get_node_or_null(n) as CanvasItem
		if art != null and art.visible:
			_last_request_hidden.append({"node": art, "visible": true})
			art.visible = false


func _build_last_request_layer() -> void:
	if _last_request_layer != null:
		_last_request_layer.queue_free()
	_last_request_layer = CanvasLayer.new()
	add_child(_last_request_layer)
	var tx: Dictionary = EndingCodex.texts().get("true_ending", {})
	var panel := PanelContainer.new()
	panel.position = Vector2(440, 24)
	panel.custom_minimum_size = Vector2(400, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_last_request_layer.add_child(panel)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(box)
	for pair in [
		[str(tx.get("request_title", "용사의 마지막 요청")), 22, Color(1.0, 0.86, 0.45)],
		[str(tx.get("request_msg", "이번에는 네가 필요해.")), 18, Color(0.95, 0.92, 1.0)],
		[str(tx.get("request_target", "아공간 관리인 × 1")), 16, Color(0.85, 0.8, 0.95)],
		["제한 시간 없음", 15, Color(0.7, 0.7, 0.8)],
	]:
		var lab := Label.new()
		lab.text = pair[0]
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lab.add_theme_font_size_override("font_size", pair[1])
		if pair[1] < 22:
			FontService.use_light(lab)
		lab.add_theme_color_override("font_color", pair[2])
		box.add_child(lab)


func _build_room() -> void:
	# 바닥 레이어 (창고 전체 영역). 텍스처 반복 + 외곽 검은 페이드 (셰이더는 이 노드에만 붙는다)
	world.add_child(StorageFloor.build(WorldView.floor_area()))
	# 충돌 벽: 투명 경계 (그림 없음). 두께 t 는 기존 충돌 값 유지
	var t := WorldView.wall_t()
	var r := WorldView.room()
	# 상단 벽은 머리가 화면 안에 머무는 한계 (WorldView.wall_bottom_y) 에 맞춘다 (MAP-LAYOUT-01-R04-R01)
	var wb := WorldView.wall_bottom_y()
	_wall(Rect2(r.position.x - t, wb - t, r.size.x + t * 2, t))
	_wall(Rect2(r.position.x - t, r.end.y, r.size.x + t * 2, t))
	_wall(Rect2(r.position.x - t, wb, t, r.end.y - wb))
	_wall(Rect2(r.end.x, wb, t, r.end.y - wb))
	# 초기 선반: 본 게임 3개 (선반당 3칸 x 6개). 튜토리얼은 1개 (_initial_shelf_count 재정의)
	for i in _initial_shelf_count():
		add_shelf()
	shelf = shelves[0]
	player = preload("res://scenes/storage/player.tscn").instantiate()
	player.position = WorldView.player_start()
	player.z_index = 1
	world.add_child(player)


## A03 마법 자석: 콤보 중 실제 줍기 범위 (옅은 원) 와 남은 시간 (위에서부터 줄어드는 테두리). 입력을 받지 않는다
const A03_COLOR := Color(0.72, 0.5, 1.0)
var _a03_ring: Node2D


func _build_a03_ring() -> void:
	_a03_ring = Node2D.new()
	_a03_ring.visible = false
	_a03_ring.draw.connect(func() -> void:
		var r := StorageService.pickup_range()
		_a03_ring.draw_circle(Vector2.ZERO, r, Color(A03_COLOR, 0.14))
		_a03_ring.draw_arc(Vector2.ZERO, r, 0.0, TAU, 72, Color(A03_COLOR, 0.3), 1.5, true)
		_a03_ring.draw_arc(Vector2.ZERO, r, -PI / 2.0, -PI / 2.0 + TAU * EconomyManager.v22_a03_frac(), 72, Color(A03_COLOR, 0.95), 3.0, true))
	add_child(_a03_ring)


## 야간 덮개에 묻히면 안 되는 표시 (A03 원 · R05 고리) 의 층. 덮개가 켜진 동안만 바로 위로 올리고, 낮에는 원래 층 그대로 둔다
func night_mark_z() -> int:
	return NIGHT_Z + 1 if night.current_dark() > 0.0 else 0


func _update_a03_ring() -> void:
	if _a03_ring == null:
		return
	_a03_ring.visible = EconomyManager.v22_a03_frac() > 0.0
	if _a03_ring.visible:
		_a03_ring.z_index = night_mark_z()
		_a03_ring.position = player.position
		_a03_ring.queue_redraw()


## A06 마법 도서관: 원격 줍기 중 관리인을 감싸는 작은 마법진과 남은 시간 (범위 표시가 아니다). 입력을 받지 않는다
const A06_COLOR := Color(0.8, 0.45, 1.0)
const A06_RADIUS := 44.0
const A06_CENTER := Vector2(0, -27)  # 관리인 몸 가운데 (원점은 발)
var _a06_ring: Node2D


func _build_a06_ring() -> void:
	_a06_ring = Node2D.new()
	_a06_ring.visible = false
	_a06_ring.draw.connect(func() -> void:
		_draw_magic_circle(_a06_ring, A06_RADIUS - 6.0, Color(A06_COLOR, 0.6), EconomyManager.v22_a06_frac() * TAU)
		_a06_ring.draw_arc(Vector2.ZERO, A06_RADIUS, 0.0, TAU, 48, Color(A06_COLOR, 0.3), 1.5, true)
		_a06_ring.draw_arc(Vector2.ZERO, A06_RADIUS, -PI / 2.0, -PI / 2.0 + TAU * EconomyManager.v22_a06_frac(), 48, Color(A06_COLOR, 0.95), 3.0, true))
	add_child(_a06_ring)


func _update_a06_ring() -> void:
	if _a06_ring == null:
		return
	_a06_ring.visible = EconomyManager.v22_a06_frac() > 0.0
	if _a06_ring.visible:
		_a06_ring.position = player.position + A06_CENTER
		_a06_ring.queue_redraw()


## 마법진 그림 (A05 · A06 · A07): 옅은 원판 + 이중 원 + 육각별
func _draw_magic_circle(n: Node2D, radius: float, c: Color, turn := 0.0) -> void:
	n.draw_circle(Vector2.ZERO, radius, Color(c, c.a * 0.25))
	n.draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, c, 2.0, true)
	n.draw_arc(Vector2.ZERO, radius * 0.82, 0.0, TAU, 48, c, 1.0, true)
	for k in 2:
		var pts := PackedVector2Array()
		for i in 4:
			pts.append(Vector2.from_angle(turn - PI / 2.0 + k * PI + i * TAU / 3.0) * radius * 0.82)
		n.draw_polyline(pts, c, 1.5, true)


func _initial_shelf_count() -> int:
	return START_SHELVES + skill_shelves()


## 스킬 보너스 (튜토리얼은 0으로 재정의): 시작 선반 수, 선반당 시작 칸 수
func skill_shelves() -> int:
	return MetaService.level("shelf_skill")


func skill_slots() -> int:
	return MetaService.level("slot_skill")


## 저장용 선반 목록 (SaveService 가 호출)
func _capture_shelves() -> Array:
	var out := []
	for s in shelves:
		out.append({
			"pos": [s.position.x, s.position.y],  # R3 QA-01: 선반 위치 (옛 저장에는 없음)
			"facility_id": s.state.facility_id,
			"slot_count": s.state.slot_count,
			"slot_items": s.state.slot_items.duplicate(true),
		})
	return out


## 이어하기: 저장된 선반 배치와 모든 아이템 표시를 다시 만든다. JSON 숫자는 float 이므로 int 로 바꾼다
func restore_layout(rows: Array) -> void:
	for v in views.values():
		v.queue_free()
	views.clear()
	for s in shelves:
		s.queue_free()
	shelves.clear()
	ItemManager.floor_blocked = extra_blocked.duplicate()
	for row: Dictionary in rows:
		add_shelf()
		var st: FacilityState = shelves[-1].state
		shelves[-1].facility_id = row["facility_id"]
		if row.has("pos"):
			shelves[-1].position = Vector2(float(row["pos"][0]), float(row["pos"][1]))
		st.facility_id = row["facility_id"]
		while st.slot_count < int(row["slot_count"]):
			st.add_slot()
		for i in st.slot_count:
			st.slot_items[i] = []
			# 옛 저장의 slot_weights 는 무시한다 (무게 제거, INV-30). 옛 저장에서 6개를 넘는 칸은 그대로 두고 더 넣지만 못한다
			for id in row["slot_items"][i]:
				st.slot_items[i].append(int(id))
	for item: ItemInstance in ItemManager.items.values():
		if item.state != ItemInstance.State.SOLD:
			attach_item(item)
	_rebuild_shelf_lights()
	# 새로 만든 선반을 가리키도록 다시 잡는다 (해제된 옛 선반을 들고 있으면 E 에서 오류가 난다)
	shelf = shelves[0] if not shelves.is_empty() else null
	refresh()


## 증강 HUD 가 보이는 동안만 그 아래로 아이템이 떨어지지 않게 한다. 숨으면 영역을 뺀다
func _set_augment_guard(rect: Rect2) -> void:
	if _augment_guard.has_area():
		extra_blocked.erase(_augment_guard)
		ItemManager.floor_blocked.erase(_augment_guard)
	_augment_guard = rect
	if rect.has_area():
		extra_blocked.append(rect)
		ItemManager.floor_blocked.append(rect)


func add_shelf() -> void:
	EconomyManager.shelves_full = shelves.size() + 1 >= 6
	var s: StorageFacility = preload("res://scenes/storage/storage_facility.tscn").instantiate()
	s.data = load("res://data/facilities/shelf_basic.tres")
	s.facility_id = "shelf_%d" % (shelves.size() + 1)
	s.position = WorldView.shelf_positions()[shelves.size()]
	world.add_child(s)
	_add_shelf_light(s)
	# 칸 스킬: 선반당 시작 칸을 늘린다 (최대 6칸)
	for k in mini(skill_slots(), 6 - s.state.slot_count):
		s.state.add_slot()
	shelves.append(s)
	ItemManager.floor_blocked.append(s.bounds())


## 선반 추가 증강: 새 선반 자리에 있던 아이템과 플레이어는 선반 앞으로 옮긴다 (최대 6개)
func grant_shelf() -> bool:
	if shelves.size() >= 6:
		return false
	add_shelf()
	var area := shelves[-1].bounds().grow(12)
	var front := Vector2(area.get_center().x, area.end.y + WorldView.portal_front())
	for v: ItemView in views.values():
		if v.item.state == ItemInstance.State.INCOMING and area.has_point(v.item.world_position):
			v.item.world_position = ItemManager.auto_drop_position(front)
			v.sync()
	if area.has_point(player.position):
		player.position = front
	return true


## 선반 칸 추가 증강: 모든 선반에 칸 1개 (선반당 최대 6칸)
## 칸 증강: 1번 선반부터 차례로 칸을 하나 늘린다 (선반당 최대 6칸). 늘렸으면 true
func add_slot_next() -> bool:
	for s in shelves:
		if s.state.slot_count < 6:
			s.state.add_slot()
			_refresh()
			return true
	return false


func refresh() -> void:
	_refresh()


func shelf_of(item: ItemInstance) -> FacilityState:
	for s in shelves:
		if s.state.facility_id == item.facility_id:
			return s.state
	return shelf.state if shelf != null else null


## 벽: 충돌 사각형만 둔다 (벽 그림 없음, 바닥은 StorageFloor 셰이더)
func _wall(r: Rect2) -> void:
	var body := StaticBody2D.new()
	body.position = r.get_center()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = r.size
	shape.shape = box
	body.add_child(shape)
	world.add_child(body)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	# 지속 주문서 효과: 시계 아이콘 (바늘이 돌고, 남은 시간이 줄면 회색으로 바랜다) + 이름과 남은 초 (SCR-15)
	magic_box = VBoxContainer.new()
	magic_box.position = Vector2(40, 84)  # 맵 안 왼쪽 위 (오른쪽 위는 긴급 요청 · 판매 오버레이)
	magic_box.add_theme_constant_override("separation", 4)
	magic_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(magic_box)
	# 액티브 스킬 칸: 오른쪽 아래, 아이콘 + 단축키 + 쿨타임, 마우스로 눌러 쓸 수 있다
	skill_bar = ActiveSkillBar.new()
	skill_bar.name = "ActiveSkillBar"
	skill_bar.has_skill = Callable(self, "_has_active_skill")
	skill_bar.cooldown_of = Callable(self, "_active_cooldown")
	skill_bar.use_skill = Callable(self, "use_active_skill")
	# 던전 진행 바 (DungeonUi, CanvasLayer 2) 의 장식 위에 그린다. 좌표는 그대로, 그리는 층만 올린다 (R04)
	var skill_layer := CanvasLayer.new()
	skill_layer.name = "ActiveSkillLayer"
	skill_layer.layer = 3
	add_child(skill_layer)
	_skill_layer = skill_layer
	skill_layer.add_child(skill_bar)
	# UI-AUGMENT-HUD-01: 같은 레이어라 마지막 요청 숨김 · 증강 선택 · 일시정지 계층이 스킬 칸과 같다
	augment_hud = AugmentHud.new()
	augment_hud.name = "AugmentHud"
	augment_hud.covered_rect = func() -> Rect2: return inventory.bag_rect() if inventory != null else Rect2()
	augment_hud.hide_check = func() -> bool: return last_request != null and last_request.active
	augment_hud.keeper_rect = func() -> Rect2: return player.screen_rect() if player != null else Rect2()
	augment_hud.right_clicked.connect(_right_click_bag)
	augment_hud.guard_changed.connect(_set_augment_guard)
	skill_layer.add_child(augment_hud)
	# P04: 왼쪽 아래 보자기 아이콘은 제거했다. 열기는 E 키 · 마우스 우클릭 (P05), 닫기는 창의 닫기 버튼 · E · 우클릭
	sp_fx = SpGainFx.new()
	sp_fx.name = "SpGainFx"
	add_child(sp_fx)
	keeper = KeeperBubble.new()  # STEP-03: 뚱냥이 말풍선 (SP 연출 위 레이어)
	keeper.name = "KeeperBubble"
	# UI-FEEDBACK-02-R01: 보자기 · 선반 창 위에서도 보이게 창보다 위 층에 둔다 (일시정지 · 증강 선택 창보다는 아래)
	var keeper_layer := CanvasLayer.new()
	keeper_layer.name = "KeeperLayer"
	keeper_layer.layer = KEEPER_LAYER
	add_child(keeper_layer)
	keeper_layer.add_child(keeper)
	inventory = InventoryWindow.new()
	inventory.name = "InventoryWindow"
	inventory.accept_check = Callable(self, "_inventory_accepts")
	inventory.drop_handler = Callable(self, "_inventory_drop")
	inventory.message_handler = Callable(self, "_on_inventory_reason")
	inventory.blocked_handler = Callable(self, "_on_drop_blocked")
	inventory.land_handler = Callable(self, "_on_spit_landed")
	inventory.close_requested.connect(close_inventory)  # 보자기 아래 닫기 버튼 (마우스)
	inventory.right_clicked.connect(_right_click_bag)  # 창 위 우클릭도 창 밖과 같은 닫기 (UI-09)
	layer.add_child(inventory)
	message = Label.new()
	message.position = Vector2(560, 64)  # 상단 HUD (20pt) 와 겹치지 않도록 한 줄 아래
	message.mouse_filter = Control.MOUSE_FILTER_IGNORE
	message.add_theme_font_size_override("font_size", 20)
	layer.add_child(message)
	var dungeon := DungeonUi.new()
	dungeon.name = "DungeonUi"
	dungeon.room = self
	add_child(dungeon)
	_build_a06_ring()
	_build_a03_ring()  # 전달 영역 깔개 다음에 넣어야 가려지지 않는다. 바닥 물건은 이 뒤에 들어와 원 위에 그려진다
	SaveService.shelves_provider = Callable(self, "_capture_shelves")
	var pause := PauseMenu.new()
	pause.name = "PauseMenu"
	add_child(pause)
	growth = GrowthUi.new()
	growth.name = "GrowthUi"
	growth.room = self
	add_child(growth)
	# 증강 제안이 열리면 주문서 아이콘 툴팁을 끈다 (화면 위에 남지 않게, PLAY-FIX-01-P01-R01)
	growth.opened.connect(_set_magic_tips.bind(false))
	growth.closed.connect(_set_magic_tips.bind(true))
	# F1 디버그 메뉴는 전역 DebugHub (autoload) 가 맡는다 (장면별 생성 없음)


## 들고 있거나 선반에 있는 아이템을 플레이어 발 아래 바닥에 떨어뜨린다
func drop_to_floor(id: int) -> void:
	if not ItemManager.drop_carried_at(id, player.feet_position()):
		ItemManager.drop_stored(ItemManager.items[id], shelf_of(ItemManager.items[id]), player.feet_position())


## auto: 자동 낙하 (입고 · 상점 구매품 등) 는 자동 낙하 전용 영역에 맞춘다. 고정 좌표 (튜토리얼) 는 기본값 false 로 그대로 둔다
func add_item(data: ItemData, pos: Vector2, drop_in := false, auto := false) -> ItemInstance:
	var item: ItemInstance = ItemManager.create_item(data, 0)
	item.world_position = ItemManager.auto_drop_position(pos) if auto else ItemManager.floor_position(pos)
	# drop_in: 맵 위 가운데에서 떨어져 내려온다 (입고 연출)
	attach_item(item, Vector2(WorldView.room().get_center().x, WorldView.room().position.y - WorldView.drop_above()) if drop_in else Vector2.INF)
	return item


## 이미 만들어진 아이템에 맵 표시 (상점 구매품, 출력공간에서 나온 아이템)
## from_world 가 INF 가 아니면 그 위치에서 떨어져 내려오는 연출을 한다
func attach_item(item: ItemInstance, from_world := Vector2.INF) -> void:
	var view: ItemView = preload("res://scenes/storage/item.tscn").instantiate()
	world.add_child(view)
	view.setup(item)
	if from_world != Vector2.INF:
		view.play_drop(from_world)
	views[item.instance_id] = view


var _message_tween: Tween


func show_message(text: String) -> void:
	_show_message_at(text, Vector2(560, message_y()))


## 뚱냥이 말풍선 (STEP-03): 조작 안내 10종을 말풍선으로 출력한다. 실제 플레이어 (player) 머리 위 기준.
## 보자기 개방 중에는 조작 안내를 출력하지 않고 (보관 거절 · 바닥 한계 경고는 예외), 같은 대사가 떠 있으면 중복 생성하지 않는다. SP 연출보다 위 레이어 (KeeperBubble.BUBBLE_Z).
const KEEPER_TEXT := {
	"cooldown": "아직 준비 중이다냥!",
	"pick_limit": "더는 못 들겠다냥!",
	"too_far": "너무 멀다냥!",
	"nothing_to_pick": "주울 게 없다냥!",
	"nothing_pickable": "지금은 주울 수 있는\n물건이 없다냥!",
	"nothing_to_sort": "정리할 게 없다냥!",
	"no_room": "넣을 곳이 없다냥!",
	"empty_hand": "빈손이다냥!",
	"scroll_effect": "뭔가 달라졌다냥!",
	"hero_down": "앗! 용사가 쓰러졌다냥!",
	# UI-FEEDBACK-02-R01: 바닥 물건 한계 경고 (대표 승인 문구) · 보관 거절 사유
	"floor_overflow": "이러다 아공간이 터지겠다냥!",
	"slot_full": "더 들어갈 자리가 없다냥!",
	"bag_full": "보자기가 꽉 찼다냥!",
	"cant_place": "바닥에 못 내려놨다냥!",
	"zone_closed": "전달구역이 닫혀 있다냥!",
}
const KEEPER_LAYER := 3  # DungeonUi (2) 위, 증강 선택 (4) · 일시정지 (7) 아래
const KEEPER_WARN_SEC := 2.5  # 바닥 한계 경고 표시 시간 (일반 대사는 KeeperBubble.LIFE_SEC)
var keeper: KeeperBubble


## in_window: 창이 열려 있어도 출력한다 (보관 거절 · 바닥 한계 경고)
func keeper_say(key: String, in_window := false) -> void:
	if keeper == null or player == null or (inventory_open() and not in_window):
		return
	var a := _keeper_anchor()
	keeper.say(KEEPER_TEXT[key], a[0], a[1])


## 바닥 물건 한계 경고: 다른 대사에 밀려 사라지지 않는다 (우선순위 1)
func keeper_warn() -> void:
	if keeper == null or player == null:
		return
	var a := _keeper_anchor()
	keeper.say(KEEPER_TEXT["floor_overflow"], a[0], a[1], 1, KEEPER_WARN_SEC)


func keeper_clear() -> void:
	if keeper != null:
		keeper.clear()


## 뚱냥이 (player) 의 화면 위치. [머리 최상단 기준점, 발밑 y]
func _keeper_anchor() -> Array:
	var screen := player.get_global_transform_with_canvas().origin
	return [Vector2(screen.x, screen.y - 58.0), screen.y + 3.0]  # 말풍선 층은 화면 좌표 그대로다


func _keeper_tick() -> void:
	if keeper == null or not keeper.visible or player == null:
		return
	var a := _keeper_anchor()
	keeper.follow(a[0], a[1])


func _exit_tree() -> void:
	T00Music.release(self, true)  # 진엔딩 중간 음악이 이 씬에서 시작됐다면 여기서 정리
	keeper_clear()


## 큰 알림 (DungeonUi._announce, 화면 위 y 44 ~ 94) 이 떠 있는 동안에는 알림 줄을 그 아래로 내린다 (겹침 방지)
const MESSAGE_Y := 64.0
const MESSAGE_Y_UNDER_BANNER := 104.0
var _banner_until := 0


func message_y() -> float:
	return MESSAGE_Y_UNDER_BANNER if Time.get_ticks_msec() < _banner_until else MESSAGE_Y


## 큰 알림이 뜰 때 부른다: sec 초 동안 알림 줄을 아래로 내리고, 이미 떠 있는 알림도 내린다
func banner_shown(sec: float) -> void:
	_banner_until = Time.get_ticks_msec() + int(sec * 1000.0)
	if message != null and message.text != "" and message.position.y < MESSAGE_Y_UNDER_BANNER:
		message.position.y = MESSAGE_Y_UNDER_BANNER


## 말 · 안내 한 줄 (왼쪽 정렬, 2초 뒤 지움). 가운데 정렬은 호출하는 곳이 없어 제거했다 (CLEAN-01 P02)
func _show_message_at(text: String, pos: Vector2) -> void:
	message.text = text
	message.position = pos
	message.size = Vector2.ZERO
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	if _message_tween != null and _message_tween.is_valid():
		_message_tween.kill()
	_message_tween = create_tween()
	_message_tween.tween_interval(2.0)
	_message_tween.tween_callback(func() -> void:
		message.text = ""
		message.position = Vector2(560, MESSAGE_Y)
		message.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		message.size = Vector2.ZERO)


## 화면 흔들기 (용사 쓰러짐 등): 남은 시간 · 전체 시간 · 세기 (픽셀). 방 (월드) 만 흔들고 HUD (CanvasLayer) 는 그대로 둔다
var _shake_left := 0.0
var _shake_total := 0.0
var _shake_power := 0.0


## 방 그림을 잠깐 흔든다. 세기는 시간에 따라 줄어들고 끝나면 제자리 (0, 0) 로 돌아온다
func shake(power := 12.0, duration := 0.5) -> void:
	_shake_power = maxf(_shake_power if _shake_left > 0.0 else 0.0, power)
	_shake_total = maxf(duration, 0.01)
	_shake_left = _shake_total


func _update_shake(d: float) -> void:
	if _shake_left <= 0.0:
		return
	_shake_left = maxf(0.0, _shake_left - d)
	if _shake_left <= 0.0:
		position = Vector2.ZERO
		return
	var k := _shake_left / _shake_total
	position = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake_power * k * k


func _process(_d: float) -> void:
	if ItemManager.bag_trim_pending and player != null:
		ItemManager.apply_pending_bag_trim(player.global_position)  # 불러오기 후 정상 용량 초과분 (R01-P01)
	_follow_lights()
	_keeper_tick()
	_update_a03_ring()
	_update_a06_ring()
	if last_request != null and last_request.active:
		# 용사의 마지막 요청 (5-2): 일반 창고 조작 · 타이머 · 자동 효과를 모두 멈추고 이동 · 포탈만 본다
		_last_request_tick()
		return
	_update_shake(_d)
	for v: ItemView in views.values():
		if v.item.state == ItemInstance.State.CARRIED:
			v.position = player.position + Vector2(0, -18 - 8 * ItemManager.carried_ids.find(v.item.instance_id))
	_magic_text_left = maxf(0.0, _magic_text_left - _d)
	_update_magic_label()
	_update_inventory()
	for s in shelves:
		s.set_m07_mark(EconomyManager.v22_m07_ready(s.state.facility_id))  # M07 원격 이용 가능 선반 표시
		s.set_ext_mark(not StorageService.near_rect(player.global_position, s.bounds(), _shelf_mul(s, "gate", "")) and (_ext_store_ok(s) or _ext_take_ok(s) or _r03_take_ok(s) or _o06_remote_ok(s)))  # P06 · P07 · P12 확장 이용 가능 표시
	# Space: 가까운 아이템 줍기. 선반 · 전달 모드 (이동 잠금) 에서는 줍지 않는다 (KEY-11)
	# BUG-OFFER-INPUT-01: 증강 제안이 이 프레임에 Space 를 받았으면 (확정 · 넘김) 같은 누름으로 줍지 않는다
	var offer_took_space := GrowthUi.space_frame == Engine.get_process_frames()
	if Input.is_action_just_pressed("interact") and not offer_took_space and not (inventory_open() and InventoryMode.locks_player(inventory.mode)):
		var carried_before := ItemManager.carried_ids.size()
		_shipped = false
		interact()
		# 줍지 못한 누름만 잠깐 기다린다 (달리는 중에 범위에 들어올 때까지). 한 번 누름에 한 개만 줍는다 (C06 직송도 1개)
		_pick_buffer = PICK_BUFFER_SEC if ItemManager.carried_ids.size() == carried_before and not _shipped else 0.0
	elif _pick_buffer > 0.0:
		_pick_buffer = maxf(0.0, _pick_buffer - _d)
		if not (inventory_open() and InventoryMode.locks_player(inventory.mode)) and _pick_nearest():
			_pick_buffer = 0.0
	if Input.is_action_just_pressed("open_shelf"):
		toggle_shelf()
	# 선반 · 전달 모드 창이 열려 있는 동안에는 캐릭터가 움직이지 않는다 (INV-14)
	player.locked = inventory_open() and InventoryMode.locks_player(inventory.mode)
	if Input.is_action_just_pressed("dash"):
		use_active_skill("dash")
	if not DungeonManager.player_cooldown_frozen():  # 시간 정지 스킬 중에만 다른 스킬 쿨타임이 멈춘다
		_find_cd = maxf(0.0, _find_cd - _d)
	_v22_a01_apply()
	if Input.is_action_just_pressed("find_same"):
		use_active_skill("find_same")
	if not DungeonManager.player_cooldown_frozen():
		_auto_cd = maxf(0.0, _auto_cd - _d)
	if Input.is_action_just_pressed("auto_pick"):
		use_active_skill("auto_pick")
	if not DungeonManager.player_cooldown_frozen():
		_sort_cd = maxf(0.0, _sort_cd - _d)
	if Input.is_action_just_pressed("auto_sort"):
		use_active_skill("auto_sort")
	if Input.is_action_just_pressed("time_stop"):
		use_active_skill("time_stop")
	_update_find_highlight(_d)


## 액티브 스킬 쓰기: 단축키 (Shift · 1) 와 오른쪽 아래 스킬 칸 마우스 클릭이 같이 쓴다
func use_active_skill(id: String) -> void:
	if not _cast_active_skill(id):
		return
	if player != null and id != "dash":
		player.show_cast_pose(id)  # 성공한 시전만 정면 포즈 (대시는 자체 점프 포즈)
	EconomyManager.v22_a02_arm()
	_v22_a04_on_use(id)
	if id != "dash" and EconomyManager.v22_a07_on_cast():
		if _v22_a07_resonate() == 0:
			EconomyManager.v22_a07_refund()


func _cast_active_skill(id: String) -> bool:
	if not _has_active_skill(id):
		return false
	match id:
		"dash":
			if player.try_dash():
				return true
			if player.dash_wait() > 0.0:
				keeper_say("cooldown")
		"find_same":
			if _find_cd > 0.0:
				keeper_say("cooldown")
			elif ItemManager.carried_ids.is_empty():
				# P22: 빈손이면 발동하지 않는다 (쿨타임 · 시전 포즈 · 효과 없음). 기존 빈손 안내만 유지
				keeper_say("empty_hand")
			else:
				find_same()
				_find_cd = MetaService.find_same_cooldown()
				return true
		"auto_pick":
			if _auto_cd > 0.0:
				keeper_say("cooldown")
			elif auto_pick() > 0:
				_auto_cd = MetaService.auto_pick_cooldown()
				return true
		"auto_sort":
			if _sort_cd > 0.0:
				keeper_say("cooldown")
			elif auto_sort() > 0:
				_sort_cd = MetaService.auto_sort_cooldown()
				return true
		"time_stop":
			if DungeonManager.use_time_stop():
				# R08: 시간 정지 성공 안내 제거 (효과는 use_time_stop 이 그대로 적용)
				return true
			keeper_say("cooldown")
	return false


func _has_active_skill(id: String) -> bool:
	match id:
		"dash":
			return MetaService.has_dash()
		"auto_pick":
			return MetaService.has_auto_pick()
		"auto_sort":
			return MetaService.has_auto_sort()
		"time_stop":
			return MetaService.has_time_stop()
	return MetaService.has_find_same()


## [남은 쿨타임, 전체 쿨타임] (초)
## V2.2 A01 마력 회수: 보너스마다 남은 시간이 가장 긴 수동 스킬의 쿨타임을 2초 줄인다 (대상 없으면 이월 없음). 대시는 제외
func _v22_a01_apply() -> void:
	while EconomyManager.v22_a01_bonus > 0:
		EconomyManager.v22_a01_bonus -= 1
		var best := ""
		var best_rem := 0.0
		for id in ["find_same", "auto_pick", "auto_sort", "time_stop"]:
			var rem: float = _active_cooldown(id)[0]
			if rem > best_rem:
				best_rem = rem
				best = id
		if best == "":
			EconomyManager.v22_a01_bonus = 0
			return
		_v22_cut_cd(best, 2.0)


func _active_cooldown(id: String) -> Array:
	if id == "dash":
		return [player.dash_wait(), MetaService.dash_cooldown()]
	if id == "auto_pick":
		return [_auto_cd, MetaService.auto_pick_cooldown()]
	if id == "auto_sort":
		return [_sort_cd, MetaService.auto_sort_cooldown()]
	if id == "time_stop":
		return [DungeonManager.stop_cd, DungeonManager.time_stop_cooldown()]
	return [_find_cd, MetaService.find_same_cooldown()]


## 자동 줍기 쿨타임 남은 시간 (초)
var _auto_cd := 0.0


## 자동 줍기 (키 2): 플레이어에게 가까운 바닥 아이템부터 거리와 상관없이 보자기로 끌어온다.
## 개수는 MetaService.auto_pick_count(), 보자기 빈 칸만큼만. 주문서는 줍지 않는다 (발동은 직접 줍기로). 주운 개수를 돌려준다
func auto_pick() -> int:
	# V2.2: 자동 줍기는 직접 행동으로 세지 않는다
	var prev := ItemManager.action_source
	ItemManager.action_source = "auto"
	var n := _auto_pick_impl()
	ItemManager.action_source = prev
	return n


func _auto_pick_impl() -> int:
	var cands: Array = []
	for v: ItemView in views.values():
		var it := v.item
		if it.state == ItemInstance.State.INCOMING and it.data.item_id != ScrollEffects.SCROLL_ITEM_ID and not DungeonManager.is_protected(it):
			cands.append(it)
	if cands.is_empty():
		# 바닥에 물건은 있지만 요청 보호 · 주문서라 자동으로 줍지 않을 때는 비었다는 말로 오해하지 않게 한다 (DEC-19)
		var on_floor := views.values().any(func(v: ItemView) -> bool: return v.item.state == ItemInstance.State.INCOMING)
		keeper_say("nothing_pickable" if on_floor else "nothing_to_pick")
		return 0
	if not ItemManager.has_room():
		keeper_say("pick_limit")
		return 0
	cands.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.world_position.distance_to(player.position) < b.world_position.distance_to(player.position))
	var got := 0
	for it: ItemInstance in cands:
		if got >= MetaService.auto_pick_count() or not ItemManager.has_room():
			break
		var from_world := it.world_position
		if ItemManager.try_pick_up(it, it.world_position):  # 거리 판정 없이 (아이템 자리에서 줍는 것으로)
			_fly_icon(it, from_world, player.bag_world_position())
			got += 1
	# R06: 자동 줍기 성공 안내 제거
	return got


## 자동 정리 쿨타임 남은 시간 (초)
var _sort_cd := 0.0


## 자동 정리 (키 3): 보자기 아이템을 거리와 상관없이 같은 종류 칸 → 같은 카테고리 칸 → 같은 카테고리 칸에 인접한 빈칸 → 빈칸 순서로 넣는다 (ItemManager.bag_to_shelves).
## 전달 선반에는 넣지 않고, 긴급 요청에 필요한 아이템은 보자기에 남긴다. 넣은 개수를 돌려준다
func auto_sort() -> int:
	# V2.2: 자동 정리는 직접 행동으로 세지 않는다
	var prev := ItemManager.action_source
	ItemManager.action_source = "auto"
	var n := _auto_sort_impl()
	ItemManager.action_source = prev
	return n


func _auto_sort_impl() -> int:
	if ItemManager.carried_ids.is_empty():
		keeper_say("nothing_to_sort")
		return 0
	var states: Array = []
	for s in shelves:
		states.append(s.state)
	var from_world := player.bag_world_position()
	var moved: Array = ItemManager.bag_to_shelves(states, keep_for_quest)
	for it: ItemInstance in moved:
		for s in shelves:
			if s.state.facility_id == it.facility_id:
				_fly_icon(it, from_world, s.bounds().get_center())
	_refresh()
	# R07: 자동 정리 성공 안내 제거. 자리가 없을 때 실패 안내는 유지
	if moved.is_empty():
		keeper_say("no_room")
	return moved.size()


## 같은 아이템 찾기 (숫자 1, KEY-12): 들고 있는 아이템과 같은 종류를 바닥에서 잠깐 밝게 보여 준다
const FIND_SECONDS := 4.0
var _find_left := 0.0
var _find_views: Array = []


## 같은 아이템 찾기 쿨타임 남은 시간 (초)
var _find_cd := 0.0


func find_same() -> void:
	if ItemManager.carried_ids.is_empty():
		keeper_say("empty_hand")
		return
	var kind: String = ItemManager.items[ItemManager.carried_ids[0]].data.item_id
	_clear_find_highlight()
	var on_floor := 0
	for v: ItemView in views.values():
		if v.item.data.item_id != kind or ItemManager.carried_ids.has(v.item.instance_id):
			continue
		if v.item.state == ItemInstance.State.INCOMING:
			on_floor += 1
			v.set_find_outline(true)
			_find_views.append(v)
	# 선반 안 같은 종류도 칸 아이템 둘레에 외곽선 (보자기 · 전달 중인 것은 제외)
	for sh in shelves:
		var ids: Array = []
		for slot in sh.state.slot_count:
			for id in sh.state.slot_items[slot]:
				var it: ItemInstance = ItemManager.items.get(id)
				if it != null and it.data.item_id == kind and not ItemManager.carried_ids.has(id):
					ids.append(id)
		sh.set_find_ids(ids)
	_find_left = FIND_SECONDS
	# R05: 같은 아이템 찾기 성공 안내 제거 (초록색 강조는 그대로)


func _update_find_highlight(delta: float) -> void:
	if _find_left <= 0.0:
		return
	_find_left -= delta
	if _find_left <= 0.0:
		_clear_find_highlight()


func _clear_find_highlight() -> void:
	for sh in shelves:
		sh.set_find_ids([])
	for v in _find_views:
		if is_instance_valid(v):
			v.set_find_outline(false)
	_find_views.clear()
	_find_left = 0.0


## 아이템 그림이 한 점에서 다른 점으로 곡선을 그리며 날아간다 (가방 · 선반 사이). 로직 판정과 무관한 연출이다
func _fly_icon(item: ItemInstance, from_world: Vector2, to_world: Vector2) -> void:
	var tex := item.data.icon()
	if tex == null:
		return
	var sprite := Sprite2D.new()
	sprite.texture = tex
	sprite.texture_filter = ItemData.FILTER
	sprite.scale = ItemData.WORLD_SCALE
	sprite.z_index = 20
	var from := to_local(from_world)
	var to := to_local(to_world)
	var mid := (from + to) / 2.0 + Vector2(0, -36)
	sprite.position = from
	add_child(sprite)
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		sprite.position = from.lerp(mid, t).lerp(mid.lerp(to, t), t)
	, 0.0, 1.0, FLY_SECONDS).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(sprite, "scale", ItemData.WORLD_SCALE * 0.32, FLY_SECONDS)
	tween.parallel().tween_property(sprite, "modulate:a", 0.0, FLY_SECONDS).set_delay(FLY_SECONDS * 0.6)
	tween.tween_callback(sprite.queue_free)


## 선반에서 꺼낸 뒤 호출 (튜토리얼이 확인에 쓴다)
func on_take_out_done() -> void:
	pass


## 바로 앞에 선반이 있으면 그 선반을 현재 선반으로 고른다 (선반 모드 창이 열려 있으면 바꾸지 않는다)
func near_shelf() -> bool:
	if not (inventory_open() and inventory.mode == InventoryMode.Mode.SHELF):
		# P06: 기본 범위 선반이 먼저, 그다음 확장 거리 선반
		for s in shelves:
			if StorageService.near_rect(player.global_position, s.bounds(), _shelf_mul(s, "gate", "")):
				shelf = s
				return true
		for s in shelves:
			if _near_inventory_shelf(s):
				shelf = s
				return true
	return shelf != null and _near_inventory_shelf(shelf)


## 창을 열 수 있는 거리인지 (기본 거리, 또는 확장 거리에서 실제 조작이 가능할 때)
func _near_inventory_shelf(target: StorageFacility) -> bool:
	if StorageService.near_rect(player.global_position, target.bounds(), _shelf_mul(target, "gate", "")):
		return true
	# P06 · P07 · P12: 확장 거리 (C03·O01·O04 보관, O05·R03 꺼내기) 는 실제 조작이 가능할 때만
	return _ext_store_ok(target) or _ext_take_ok(target) or _r03_take_ok(target)


## P12 R03: 두 배 거리에서 요청 물건을 실제로 꺼낼 수 있는지
func _r03_take_ok(s: StorageFacility) -> bool:
	return StorageService.near_rect(player.global_position, s.bounds(), 2.0) and _r03_holds(s)


## P12-R01: 이 물건을 꺼낼 자리가 있는지. 보자기가 가득 차도 D06 이 바로 전달할 요청 물건이면 된다
func _can_receive(item: ItemInstance) -> bool:
	return ItemManager.has_room() or _v22_can_express(item)


func _can_receive_any(s: StorageFacility) -> bool:
	if ItemManager.has_room():
		return true
	for slot in s.state.slot_items:
		for id in slot:
			if _v22_can_express(ItemManager.items[id]):
				return true
	return false


## R03 거리가 적용되고 지금 꺼낼 수 있는 요청 물건이 이 선반에 있는지
func _r03_holds(s: StorageFacility) -> bool:
	if not EconomyManager.v22_mode or not EconomyManager.augments.has("R03"):
		return false
	for slot in s.state.slot_items:
		for id in slot:
			if EconomyManager.v22_r03_mul(ItemManager.items[id]) > 1.0 and _can_receive(ItemManager.items[id]):
				return true
	return false


## 선반 거리 배율 (V2.2). 행동별로 따로 판정한다 (배율은 최대값만 쓴다)
## action: "store" (가방 → 선반), "take" (선반 → 가방), "gate" (창을 열 때: 가능한 가장 큰 값)
func _shelf_mul(s: StorageFacility, action: String, kind: String) -> float:
	if not EconomyManager.v22_mode:
		return 1.0
	if EconomyManager.v22_m07_session(s.state.facility_id):
		return 1000.0  # M07 공간 도약: 원격 창을 연 동안 거리 무시 (꺼내기 · 보관 모두)
	var held := EconomyManager.held_ids()
	var kinds := _shelf_kinds(s.state)
	var carried := ItemManager.carried_ids.size()
	var c03 := AugmentV22Effects.store_range_mul(held, {"carried_count": carried})
	if action == "store":
		return c03 + AugmentV22Effects.store_mul(held, kinds, kind) - 1.0  # 보관 거리 기여분 합산 (DEC-03)
	if action == "take":
		return AugmentV22Effects.take_mul(held, kinds)
	# 창 열기 기본 범위는 1배. 확장 보관 · 꺼내기 · 원격은 실제 가능 조건으로 따로 판정한다 (_ext_store_ok · _ext_take_ok · _o06_remote_ok)
	return 1.0


var _clicked_shelf: StorageFacility = null  # P06: 마우스로 고른 선반 (여는 동안만)
## P06-R01: 선반창을 열 때 적용된 허용 거리 (선반 ID 와 배율). 유지 판정에만 쓰고 창을 닫으면 비운다
var _window_shelf_id := ""
var _window_limit := 1.0


## P06-R01: 지금 이 선반의 창을 열 때 허용되는 최대 거리 배율 (합산 · 곱 없음)
func _window_limit_mul_for(s: StorageFacility) -> float:
	if _o06_remote_ok(s):
		return INF  # P07 O06: 원격 보관은 거리 제한이 없다
	var mul := maxf(1.0, _shelf_mul(s, "gate", ""))
	# 꺼내기 거리는 O05 기여분과 R03 기여분을 합산한 값 하나로 본다 (가산 · DEC-03)
	var take_m := _shelf_mul(s, "take", "") if _can_receive_any(s) else 1.0
	if _r03_holds(s):
		take_m += 1.0
	mul = maxf(mul, take_m)
	if _has_free_slot(s.state):
		for id in ItemManager.carried_ids:
			mul = maxf(mul, _shelf_mul(s, "store", str(ItemManager.items[id].data.item_id)))
	return mul


## P06-R01: 열린 선반창을 저장한 한도 안에서 유지한다 (보관 · 꺼내기 판정과는 별개)
func _within_window_limit() -> bool:
	if shelf == null:
		return false
	if _window_shelf_id != shelf.state.facility_id:  # 다른 선반에는 이전 한도를 쓰지 않는다
		_remember_window_limit()
	return StorageService.near_rect(player.global_position, shelf.bounds(), _window_limit)


func _remember_window_limit() -> void:
	_window_shelf_id = shelf.state.facility_id
	_window_limit = _window_limit_mul_for(shelf)


func _clear_window_limit() -> void:
	_window_shelf_id = ""
	_window_limit = 1.0


## P06: 보자기 속 물건 중 하나를 이 선반에 확장 거리 (C03·O01·O04) 안에서 실제 보관할 수 있는지
func _ext_store_ok(s: StorageFacility) -> bool:
	if not EconomyManager.v22_mode or not _has_free_slot(s.state):
		return false
	for id in ItemManager.carried_ids:
		var it: ItemInstance = ItemManager.items[id]
		var mul := _shelf_mul(s, "store", str(it.data.item_id))
		if mul > 1.0 and StorageService.near_rect(player.global_position, s.bounds(), mul):
			return true
	return false


## P07 O05: 확장 거리에서 실제로 꺼낼 수 있는지 (보자기 여유 또는 D06 전달 + 한 종류만 2개 이상)
func _ext_take_ok(s: StorageFacility) -> bool:
	if not EconomyManager.v22_mode:
		return false
	var mul := _shelf_mul(s, "take", "")
	return mul > 1.0 and StorageService.near_rect(player.global_position, s.bounds(), mul) and _can_receive_any(s)


## P07-R01: 지금 원격 보관이 가능한 선반 중 플레이어와 가장 가까운 곳 (같은 거리면 선반 순서)
func _nearest_o06_shelf() -> StorageFacility:
	var best: StorageFacility = null
	var best_d := INF
	var at := player.global_position
	for s: StorageFacility in shelves:
		if _o06_remote_ok(s):
			var b := s.bounds()
			var d := at.distance_to(at.clamp(b.position, b.end))
			if d < best_d:
				best_d = d
				best = s
	return best


## P07 O06: 거리와 관계없이 지금 원격 보관이 가능한지 (해당 종류 물건 + 빈 공간)
func _o06_remote_ok(s: StorageFacility) -> bool:
	if not _has_free_slot(s.state):
		return false
	for id in ItemManager.carried_ids:
		if EconomyManager.v22_o06_ok(s.state, str(ItemManager.items[id].data.item_id)):
			return true
	return false


func _has_free_slot(state: FacilityState) -> bool:
	for slot in state.slot_items:
		if slot.size() < state.slot_limit:
			return true
	return false


func _shelf_kinds(state: FacilityState) -> Array:
	var out: Array = []
	for slot in state.slot_items:
		for id in slot:
			out.append(str(ItemManager.items[id].data.item_id))
	return out


## 이 품목을 이 선반에 넣을 수 있는 거리인지 (행동별 배율)
func _store_ok(item: ItemInstance, s: StorageFacility) -> bool:
	if EconomyManager.v22_o06_ok(s.state, str(item.data.item_id)):
		return true  # O06 완벽한 진열: 거리 무관
	return StorageService.near_rect(player.global_position, s.bounds(), _shelf_mul(s, "store", str(item.data.item_id)))


## 이 품목을 이 선반에서 꺼낼 수 있는 거리인지
func _take_ok(s: StorageFacility, item: ItemInstance = null) -> bool:
	var mul := _shelf_mul(s, "take", "")
	if item != null:
		mul += EconomyManager.v22_r03_mul(item) - 1.0  # R03 구조 신호 (가산)
	return StorageService.near_rect(player.global_position, s.bounds(), mul)


## Space: 가까운 아이템 줍기 (창 열고 닫기는 E 만 쓴다)
## 바닥 줍기 다음으로 시도하는 훅 (던전 UI 가 전달 영역에서 꺼내기를 맡는다). true 면 처리됨
var pickup_override: Callable
## Space 를 누른 뒤 줍기 범위에 들어오면 줍는 시간 (초). 이동 중 누르면 몇 걸음 안에 들어올 때 줍는다
const PICK_BUFFER_SEC := 0.25
var _pick_buffer := 0.0
var _shipped := false  # 이번 Space 누름이 C06 직송을 했는지 (보자기 수가 그대로라 따로 알린다)


## 마우스 클릭: 바닥 아이템 줍기 · 선반 / 전달 영역 클릭으로 창 열기 (player 이동 · 키 조작과 같은 규칙)
## 던전 UI 의 GUI 버튼이 먼저 처리한 클릭은 여기까지 오지 않는다 (_unhandled_input)
var zone_click_rect := Rect2()


func _unhandled_input(event: InputEvent) -> void:
	if last_request != null and last_request.active:
		return  # 마지막 요청 모드: 마우스 줍기 · 선반 · 전달 클릭 없음
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		_right_click_bag()
		get_viewport().set_input_as_handled()
		return
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if inventory_open() and InventoryMode.locks_player(inventory.mode):
		return
	var world := get_global_mouse_position()
	# 1) 바닥 아이템: 범위 안이면 줍고, 멀면 안내만 한다
	for v: ItemView in views.values():
		if v.item.state == ItemInstance.State.INCOMING and v.hit(to_local(world)):
			_click_pick(v.item)
			get_viewport().set_input_as_handled()
			return
	# 2) 선반: 선반 앞에 서서 클릭하면 보자기 선반 창 (E 와 같다)
	for s in shelves:
		if s.bounds().has_point(world) and (_near_inventory_shelf(s) or EconomyManager.v22_m07_ready(s.state.facility_id) or _o06_remote_ok(s)):  # M07 · O06: 원격 이용 가능 선반 클릭
			shelf = s
			_clicked_shelf = s  # P06: 겹치는 범위에서도 클릭한 선반을 연다
			toggle_shelf()
			_clicked_shelf = null
			get_viewport().set_input_as_handled()
			return
	# 3) 전달 영역: 위에 서서 클릭하면 전달 창
	if zone_click_rect.has_point(world) and _on_zone():
		toggle_shelf()
		get_viewport().set_input_as_handled()


## P05 · P05-R01: 우클릭으로 보자기를 연다 · 닫는다. 창이 열려 있으면 (선반 · 전달구역 연동 포함) 한 번에 모두 닫는다.
## 드래그 중이거나 다른 모달 (일시정지 · 증강 선택) 이 떠 있으면 무시한다
func _right_click_bag() -> void:
	if last_request != null and last_request.active:
		return  # 마지막 요청 모드 (창 위 우클릭은 _unhandled_input 을 거치지 않는다)
	if get_viewport().gui_is_dragging() or get_tree().paused:
		return
	if inventory_open():
		close_inventory()
		shelf_closed_by_key = true
	else:
		open_inventory(false)  # P07-R01: 우클릭은 O06 원격 선반창을 열지 않는다


func _click_pick(item: ItemInstance) -> void:
	if item.data.item_id == ScrollEffects.SCROLL_ITEM_ID:
		_use_scroll(item)
		return
	if EconomyManager.v22_a06_frac() > 0.0 and _v22_remote_pick(item):
		_after_direct_pick(item, item.incident_id)
		return
	if not ItemManager.has_room() and _v22_direct_ship(item):
		return
	if StorageService.can_pick_up(item, player.position, ItemManager.has_room()):
		var from_world := item.world_position
		var tag := item.incident_id
		if ItemManager.try_pick_up(item, player.position):
			_fly_icon(item, from_world, player.bag_world_position())
			_after_direct_pick(item, tag)
			return
	if not ItemManager.has_room():
		keeper_say("pick_limit")
	else:
		keeper_say("too_far")


func interact() -> void:
	if _pick_nearest():
		return
	if pickup_override.is_valid() and pickup_override.call():
		return
	if not ItemManager.has_room() and _has_pickable_nearby():
		keeper_say("pick_limit")


## E 로 닫았는지 기록 (튜토리얼의 선반 닫기 단계가 본다. 멀어져서 닫힌 것과 구분)
var shelf_closed_by_key := false


## E: 창을 열고 닫는다. 서 있는 자리에 따라 보자기 · 선반 · 전달 모드로 연다 (INV-10, 11)
func toggle_shelf() -> void:
	if inventory_open():
		close_inventory()
		shelf_closed_by_key = true
	else:
		open_inventory()


## SP 획득 연출 (실제 지급 직후 호출). 보자기가 열려 있으면 표시하지 않는다 (지급은 이미 끝난 상태)
## SP 획득 연출 기준 높이 (원점 기준). 숫자 하단 = 기준 + 3px, 머리 최상단 = 원점 -58px
const SP_ANCHOR_Y := -57.0


func sp_grant(n: int) -> void:
	if n <= 0 or sp_fx == null or player == null or inventory_open():
		return
	# STEP-05-R01: 뚱냥이 머리 최상단 (원점 -58) 에 숫자 하단이 약 7px 겹치도록 기준점 조정 (기존 -62)
	# STEP-05-R02: 뚱냥이(player)를 매 프레임 추적 (A안 고정 폐기)
	sp_fx.grant(n, player.position + Vector2(0, SP_ANCHOR_Y), player)


func inventory_open() -> bool:
	return inventory != null and inventory.visible


## allow_o06: E · 선반 클릭은 O06 원격 대상을 연다. 우클릭 (보자기) 은 열지 않는다
func open_inventory(allow_o06 := true) -> void:
	sp_fx.clear()  # 보자기 개방 즉시: 재생 중인 SP 연출 · 대기 합산 · Tween 을 모두 정리한다 (개방 중 연출 없음)
	if keeper != null and keeper.current_priority == 0:
		keeper_clear()  # STEP-03: 개방 즉시 말풍선도 제거. 바닥 한계 경고는 남긴다 (UI-FEEDBACK-02-R01)
	# P04: 모드는 창을 보이게 하기 전에 고른다. 보인 뒤에 고르면 이전 선반창의 모드가 남아 한 프레임 보자기로 잘못 열린다
	var mode := _pick_open_mode(allow_o06)
	inventory.visible = true
	_clear_window_limit()
	_set_magic_tips(false)  # R02: 창이 열리면 주문서 아이콘 툴팁을 끈다 (가려진 아이콘의 툴팁 잔류 방지)
	_refresh_inventory()
	_apply_inventory_mode(mode)


func close_inventory() -> void:
	_clear_window_limit()
	EconomyManager.v22_a06_hold = false  # A06: 창을 닫는 때부터 시간이 줄어든다
	if inventory != null:
		inventory.clear_selection()  # PLAY-FIX-12: 닫으면 다중 선택 (데이터 · 표시) 을 비운다. 재열기 때 이전 선택이 남지 않게
		inventory.visible = false
	if EconomyManager.v22_m07_remote:
		EconomyManager.v22_m07_done()  # M07: 원격으로 연 선반창을 닫으면 효과 소모


## 전달 모드 오른쪽 포탈: 넣어 둔 아이템과 열림 / 닫힘 (INV-22)
func _refresh_inventory_zone() -> void:
	if inventory_open() and inventory.mode == InventoryMode.Mode.ZONE:
		inventory.show_zone(DungeonManager.delivery.items.duplicate(), zone_open_check.is_valid() and zone_open_check.call())


func _show_inventory_shelf() -> void:
	if shelf != null and inventory != null:
		inventory.show_shelf(shelf.state, ItemManager.items, "선반 %d" % (shelves.find(shelf) + 1))


func _on_zone() -> bool:
	return zone_check.is_valid() and zone_check.call()


func _pick_open_mode(allow_o06 := true) -> InventoryMode.Mode:
	var on_zone := _on_zone()
	if not on_zone and _clicked_shelf != null:
		# P07: 마우스로 고른 선반이 열려야 한다 (근접 · M07 · O06)
		var m07: bool = EconomyManager.v22_m07_ready(_clicked_shelf.state.facility_id)
		if _near_inventory_shelf(_clicked_shelf) or m07 or _o06_remote_ok(_clicked_shelf):
			shelf = _clicked_shelf
			if m07 and not _near_inventory_shelf(_clicked_shelf):
				EconomyManager.v22_m07_remote = true
			return InventoryMode.Mode.SHELF
	if not on_zone and not _near_any_shelf():
		var m := _m07_target()
		if m != null:
			shelf = m
			EconomyManager.v22_m07_remote = true  # M07: 멀리서 대상 선반을 연다
			return InventoryMode.Mode.SHELF
		var remote := _nearest_o06_shelf() if allow_o06 else null  # P07-R01: M07 다음, 가장 가까운 선반
		if remote != null:
			shelf = remote
			return InventoryMode.Mode.SHELF
	return _pick_inventory_mode()


func _near_any_shelf() -> bool:
	for s in shelves:
		if _near_inventory_shelf(s):
			return true
	return false


## M07: 원격 이용 가능한 선반 (보자기 가득 참 또는 원격 창 사용 중)
func _m07_target() -> StorageFacility:
	for s in shelves:
		if EconomyManager.v22_m07_ready(s.state.facility_id):
			return s
	return null


func _pick_inventory_mode() -> InventoryMode.Mode:
	var on_zone := _on_zone()
	return InventoryMode.pick(not on_zone and near_shelf(), on_zone)


func _apply_inventory_mode(m: InventoryMode.Mode) -> void:
	inventory.set_mode(m, zone_open_check.is_valid() and zone_open_check.call())
	if m == InventoryMode.Mode.ZONE:
		_refresh_inventory_zone()
	if m != InventoryMode.Mode.SHELF:
		_clear_window_limit()
	elif shelf != null:
		_remember_window_limit()
	if m == InventoryMode.Mode.SHELF:
		_show_inventory_shelf()  # 오른쪽은 선반 그림 (6칸, 거미줄)


## 창이 열려 있는 동안 매 프레임: 보자기 모드에서 선반 앞 · 전달구역 위에 서면 그 모드로 바꾼다 (INV-13).
## 선반 모드에서 선반에서 멀어지면 (밀려나는 등) 창을 닫는다
func _update_inventory() -> void:
	if not inventory_open():
		return
	match inventory.mode:
		InventoryMode.Mode.BAG:
			var m := _pick_inventory_mode()
			if m != InventoryMode.Mode.BAG:
				_apply_inventory_mode(m)
		InventoryMode.Mode.SHELF:
			if not EconomyManager.v22_m07_remote and not _within_window_limit():
				close_inventory()
		InventoryMode.Mode.ZONE:
			if not _on_zone():
				close_inventory()
			elif zone_open_check.is_valid() and inventory.zone_is_open() != zone_open_check.call():
				_refresh_inventory_zone()  # 요청이 끝나는 등 포탈이 열리고 닫힘


## E 창 끌어 놓기 규칙. 3단계: 보자기 → 맵. 4단계: 보자기 ↔ 선반 칸, 선반 칸 → 다른 칸. 포탈 (5단계) 은 여기에 더한다
func _inventory_accepts(target: String, data: Dictionary) -> bool:
	var from := str(data["from"]).get_slice(":", 0)
	if target == "map":
		return from == "bag" and inventory.mode == InventoryMode.Mode.BAG
	if target.begins_with("shelf:"):
		if inventory.mode != InventoryMode.Mode.SHELF or shelf == null:
			return false
		var k := int(target.get_slice(":", 1))
		if k >= shelf.state.slot_count:
			return false
		var full: bool = shelf.state.slot_items[k].size() >= shelf.state.slot_limit
		if from == "shelf":
			return not full and data["ids"].any(func(id: int) -> bool: return ItemManager.items[id].slot_index != k)
		# 가득 찬 칸은 O07 연결 선반이 있을 때만 받는다
		return from == "bag" and data["ids"].any(func(id: int) -> bool: return _store_ok(ItemManager.items[id], shelf) and (not full or not _v22_o07_alt(ItemManager.items[id], shelf).is_empty()))
	if target == "zone":
		# 보자기 → 포탈: 전달구역이 열려 있을 때만 (INV-22). 선반 → 포탈은 없다 (INV-26)
		return from == "bag" and inventory.mode == InventoryMode.Mode.ZONE and zone_open_check.is_valid() and zone_open_check.call()
	if target == "bag":
		if from == "zone":
			return inventory.mode == InventoryMode.Mode.ZONE and ItemManager.has_room()
		return from == "shelf" and inventory.mode == InventoryMode.Mode.SHELF and data["ids"].any(func(id: int) -> bool: return _take_ok(shelf, ItemManager.items[id]) and (ItemManager.has_room() or _v22_can_express(ItemManager.items[id])))
	return false


## 들어갈 수 있는 만큼만 옮긴다. {"moved": 옮긴 개수, "reason": 못 옮긴 이유 (다 옮겼으면 "")}
func _inventory_drop(target: String, data: Dictionary) -> Dictionary:
	_transfer_counts.clear()
	_delivered_count = 0
	_drop_far = false
	var ids: Array = data["ids"]
	var moved := 0
	var reason := "내려놓지 못한 아이템이 있어요"
	var from := str(data["from"]).get_slice(":", 0)
	if target == "map":
		# 보자기 → 맵: 플레이어 발 아래에 내려놓는다 (INV-23, Q3-2)
		for id in ids:
			if id in ItemManager.carried_ids and ItemManager.drop_carried_at(id, player.feet_position()):
				moved += 1
	elif target.begins_with("shelf:"):
		var k := int(target.get_slice(":", 1))
		reason = "칸이 가득 찼어요"
		var a06_was_on := EconomyManager.v22_a06_frac() > 0.0
		var bag_was_full := not ItemManager.has_room()
		var bag_before: Array = ItemManager.carried_ids.duplicate()
		var c05_seen := {}
		var stored: Array = []  # 직접 보관에 성공한 물건: [선반, 칸, 종류, C05 발동, A05 발동]
		for id in ids:
			var item: ItemInstance = ItemManager.items[id]
			if from == "bag":
				if not _store_ok(item, shelf):
					_drop_far = true
					continue
				var dest := shelf
				var dest_k := k
				var placed := false
				if shelf.state.slot_items[k].size() < shelf.state.slot_limit:
					placed = ItemManager.place_carried(id, shelf.state, k).get("ok", false)  # 보자기 → 선반 (INV-20)
				if not placed:
					var alt := _v22_o07_alt(item, shelf)
					if not alt.is_empty():
						var alt_state: FacilityState = alt[0].state
						if ItemManager.place_carried(id, alt_state, alt[1]).get("ok", false):
							placed = true
							dest = alt[0]
							dest_k = alt[1]
							_fly_icon(item, shelf.bounds().get_center(), dest.bounds().get_center())  # P07 O07: 시도 선반 → 실제 목적지
							_v22_arrive(dest)
							_note_transfer(dest)
				if placed:
					if player != null:
						player.note_direct_placement()
					moved += 1
					item.incident_id = 0
					stored.append([dest, dest_k, str(item.data.item_id), _v22_c05_fires(id, dest.state, dest_k, bag_before, c05_seen), EconomyManager.v22_a05_fire])
			elif item.slot_index == k:
				moved += 1  # 이미 그 칸에 있다
			elif not _take_ok(shelf, item):
				_drop_far = true
				continue
			elif ItemManager.move_stored(item, shelf.state, k).get("ok", false):  # 칸 → 칸 (INV-21)
				moved += 1
		# V2.2: 고른 물건을 모두 직접 보관한 뒤 자동 보관을 처리한다 (C05 → A05 → C07). O02 는 ItemManager 가 보관마다 본다
		for e: Array in stored:
			if e[3]:
				_v22_c05_extra(e[0].state, e[1], e[2])
			EconomyManager.v22_a05_fire = e[4]
			_v22_a05_extra(e[0])
		if not stored.is_empty():
			_v22_store_extras(stored[0][0], bag_was_full)
		if not a06_was_on and EconomyManager.v22_a06_frac() > 0.0:
			EconomyManager.v22_a06_hold = inventory_open()
	elif target == "zone":
		# 포탈에 넣기: 전달할 것은 빨려 들어가고, 아닌 것은 맵으로 튀어 나간다 (INV-22)
		var r: Dictionary = zone_deliver.call(ids) if zone_deliver.is_valid() else {}
		var sucked: Array = r.get("sucked", [])
		var spat: Array = r.get("spat", [])
		for e: Dictionary in spat:
			if views.has(e["id"]):
				views[e["id"]].visible = false  # 튀어 나가는 그림이 땅에 닿으면 보인다
		_refresh()
		_flush_transfer_notice()
		var left := ids.size() - sucked.size() - spat.size()
		var why: String = r.get("reason", "")
		return {"moved": sucked.size() + spat.size(), "reason": "전달구역이 닫혀 있어요" if left > 0 else why, "sucked": sucked, "spat": spat}
	elif target == "bag" and from == "zone":
		# 포탈 → 보자기 (되찾기, INV-22). 보자기가 차면 멈춘다
		reason = "보자기가 가득 찼어요"
		moved = zone_take_back.call(ids) if zone_take_back.is_valid() else 0
	elif target == "bag":
		# 선반 → 보자기 (INV-20). 보자기가 차면 멈춘다
		reason = "보자기가 가득 찼어요"
		for id in ids:
			var item: ItemInstance = ItemManager.items[id]
			_drop_far = _drop_far or (item.state == ItemInstance.State.STORED and not _take_ok(shelf, item))
			if item.state == ItemInstance.State.STORED and _take_ok(shelf, item) and (_v22_express(item, shelf) or ItemManager.take_out(item, shelf.state)):  # D06 이 먼저, 아니면 보자기로
				moved += 1
		if moved > 0:
			on_take_out_done()
	_refresh()
	_flush_transfer_notice()
	return {"moved": moved, "reason": "" if moved == ids.size() else reason}


## 포탈이 뱉은 아이템이 맵에 닿았다: 바닥 아이템을 다시 보인다
func _on_spit_landed(id: int) -> void:
	if views.has(id) and is_instance_valid(views[id]):
		views[id].visible = true


func _refresh_inventory() -> void:
	if inventory != null:
		inventory.refresh(ItemManager.carried_items(), ItemManager.capacity())


func _has_pickable_nearby() -> bool:
	for v: ItemView in views.values():
		if StorageService.can_pick_up(v.item, player.position, true):
			return true
	return false


func _pick_nearest() -> bool:
	# 주문서는 가방이 가득 차도 줍는 즉시 발동한다 (SCR-02)
	for v: ItemView in views.values():
		if v.item.data.item_id == ScrollEffects.SCROLL_ITEM_ID and v.item.state == ItemInstance.State.INCOMING and player.position.distance_to(v.item.world_position) <= StorageService.pickup_range():
			_use_scroll(v.item)
			return true
	var best: ItemInstance = null
	for v: ItemView in views.values():
		if StorageService.can_pick_up(v.item, player.position, ItemManager.has_room()):
			if best == null or v.item.world_position.distance_to(player.position) < best.world_position.distance_to(player.position):
				best = v.item
	if best == null:
		return not ItemManager.has_room() and _direct_ship_nearest()
	var from_world := best.world_position
	var tag := best.incident_id
	if not ItemManager.try_pick_up(best, player.position):
		return false
	_fly_icon(best, from_world, player.bag_world_position())
	_after_direct_pick(best, tag)
	return true


func _after_direct_pick(item: ItemInstance, tag: int) -> void:
	if ItemManager.action_source != "direct":
		return
	# D03 이 먼저 보자기를 채운다. 뒤의 일회성 추가 줍기 (O02 · A02) 는 실제로 주웠을 때만 소모하므로 칸이 없으면 그대로 남는다
	if EconomyManager.v22_d03_ready and _v22_fill_bag_from_floor() > 0:
		EconomyManager.v22_d03_ready = false
	_v22_o02_extra()
	_v22_a02_extra()
	_v22_c01_extra(str(item.data.item_id))
	_v22_after_pick(item, tag)


## V2.2 C01 끼워 담기: 직접 줍기 뒤 주변의 같은 품목을 1개 더 줍는다 (보조 처리, 직접 집계 제외).
## 긴급 요청 물건도 더 줍는다 (DEC-17). 다른 추가 줍기 증강과 달리 일부러 보호 판정 (is_protected) 을 보지 않는다
func _v22_c01_extra(kind_id: String) -> void:
	if not EconomyManager.v22_mode or not EconomyManager.augments.has("C01") or not ItemManager.has_room():
		return
	var best: ItemInstance = null
	for v: ItemView in views.values():
		var it := v.item
		if str(it.data.item_id) == kind_id and StorageService.can_pick_up(it, player.position, true):
			if best == null or it.world_position.distance_to(player.position) < best.world_position.distance_to(player.position):
				best = it
	if best == null:
		return
	var source := _v22_aux_begin()
	if ItemManager.try_pick_up(best, best.world_position):
		_fly_icon(best, best.world_position, player.bag_world_position())
	_v22_aux_end(source)


## V2.2 O02 진열 완료: 충전이 있으면 다음 직접 줍기 뒤 근처 물건을 최대 2개 더 줍는다 (보조 처리, 직접 집계 제외)
func _v22_o02_extra() -> void:
	var n := EconomyManager.v22_o02_pending()
	if n <= 0:
		return
	if _v22_pick_extra(n) > 0:
		EconomyManager.v22_o02_done()


## A02 잔류 마력: 수동 액티브 사용 뒤 다음 줍기에서 추가로 3개
func _v22_a02_extra() -> void:
	var n := EconomyManager.v22_a02_pending()
	if n <= 0:
		return
	if _v22_pick_extra(n) > 0:
		EconomyManager.v22_a02_done()


## 가까운 아이템을 최대 n개 추가로 줍는다. 주운 개수를 돌려준다
func _v22_pick_extra(n: int, pred: Callable = Callable()) -> int:
	var cands: Array = []
	for v: ItemView in views.values():
		if v.item.data.item_id != ScrollEffects.SCROLL_ITEM_ID and not DungeonManager.is_protected(v.item) and StorageService.can_pick_up(v.item, player.position, ItemManager.has_room()) and (not pred.is_valid() or pred.call(v.item)):
			cands.append(v.item)
	cands.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.world_position.distance_to(player.position) < b.world_position.distance_to(player.position))
	var got := 0
	var source := _v22_aux_begin()
	for it: ItemInstance in cands:
		if got >= n or not ItemManager.has_room():
			break
		if ItemManager.try_pick_up(it, it.world_position):
			got += 1
	_v22_aux_end(source)
	return got


## C05 발동 횟수 유지: 여러 개를 골라 보관할 때, 앞선 발동의 추가 보관 몫 (최대 4개) 에 드는 고른 물건은 C05 를 다시 발동시키지 않는다.
## 물건을 하나씩 처리하던 때와 발동 횟수가 같아 추가 보관 수량이 늘지 않는다. bag_ids = 보관 시작 때의 보자기, seen = 한 번의 보관 동안 쓰는 기록
func _v22_c05_fires(id: int, facility: FacilityState, slot: int, bag_ids: Array, seen: Dictionary) -> bool:
	var key := "%s:%d" % [facility.facility_id, slot]
	if not seen.has(key):
		seen[key] = facility.slot_limit - facility.slot_items[slot].size() + 1  # 이 물건을 넣기 전의 남은 자리
	if seen.has(id) or seen[key] <= 0:
		return false
	seen[id] = true
	var share := mini(AugmentV22Effects.C05_EXTRA, facility.max_items() - facility.total_items())
	var n := 0
	for other: int in bag_ids:
		if n >= share:
			break
		if not seen.has(other) and ItemManager.items[other].data.item_id == ItemManager.items[id].data.item_id:
			seen[other] = true
			n += 1
	seen[key] -= 1 + n
	return true


## V2.2 C05 일괄 하역: 방금 적재한 품목과 같은 가방 물건을 같은 선반에 최대 4개 더 넣는다 (보조 처리, 직접 집계 제외)
func _v22_c05_extra(facility: FacilityState, slot: int, kind_id: String) -> void:
	if not EconomyManager.v22_mode or not EconomyManager.augments.has("C05"):
		return
	var n := 0
	var source := _v22_aux_begin()
	for id in ItemManager.carried_ids.duplicate():
		if n >= 4:
			break
		var it: ItemInstance = ItemManager.items[id]
		if str(it.data.item_id) != kind_id:
			continue
		var order: Array = [slot]
		for s in facility.slot_count:
			if s != slot:
				order.append(s)
		for s in order:
			if ItemManager.place_carried(id, facility, s).get("ok", false):
				n += 1
				break
	_v22_aux_end(source)


## 지속 효과 아이콘 갱신: 목록이 바뀔 때만 행을 새로 만들고, 매 프레임 남은 시간을 반영한다
## ---- V2.2 후속 카드 (보조 처리: 집계 제외, 신규 아님) ----

## 보조 처리 동안은 action_source 를 augment 로 둔다 (직접 집계 · 충전 제외)
func _v22_aux_begin() -> String:
	var prev := ItemManager.action_source
	ItemManager.action_source = "augment"
	return prev


func _v22_aux_end(prev: String) -> void:
	ItemManager.action_source = prev


func _v22_states(list: Array) -> Array:
	var out: Array = []
	for s in list:
		out.append(s.state)
	return out


## 선반 · 칸 한 곳에 아이템 하나를 넣는다 (바닥 물건이면 바닥 배치, 가방 물건이면 보조 적재)
func _v22_try_place(id: int, fac: FacilityState, slot: int) -> bool:
	var item: ItemInstance = ItemManager.items[id]
	if item.state == ItemInstance.State.INCOMING:
		return ItemManager.floor_into(item, fac, slot)
	return ItemManager.place_carried(id, fac, slot).get("ok", false)


## 같은 종류가 있는 대상 선반에 아이템 하나를 넣는다: 같은 종류만 든 칸 → 빈칸 순. 다른 종류가 든 칸에는 넣지 않는다
var _v22_last_fac: FacilityState = null  # P05: 마지막으로 배치에 성공한 선반 (연출 목적지)


func _v22_place_in_targets(id: int, targets: Array) -> bool:
	var kind := str(ItemManager.items[id].data.item_id)
	for pass_same in [true, false]:
		for fac: FacilityState in targets:
			var slot := _sort_slot(fac, kind)
			if slot < 0 or (pass_same and fac.slot_items[slot].is_empty()):
				continue
			if _v22_try_place(id, fac, slot):
				_v22_last_fac = fac
				return true
	return false


## 가방 → 대상 칸들로 최대 n개 적재. 넣은 아이템 id 목록을 돌려준다
func _v22_fill_from_bag(targets: Array, n: int, pred: Callable = Callable(), origin := Vector2.INF) -> Array:
	var placed: Array = []
	var prev := _v22_aux_begin()
	for id in ItemManager.carried_ids.duplicate():
		if placed.size() >= n:
			break
		if pred.is_valid() and not pred.call(ItemManager.items[id]):
			continue
		if _v22_place_in_targets(id, targets):
			placed.append(id)
			if origin != Vector2.INF:
				_v22_show_arrival(id, origin, _v22_last_fac)  # P05 C07: 분배 연출 (실제 배치 대상 선반으로)
	_v22_aux_end(prev)
	return placed


## 조건에 맞는 선반 가까운 순 (자기 제외) 최대 count 곳
func _v22_nearest_shelves(from_shelf: StorageFacility, count: int, pred: Callable) -> Array:
	var others: Array = []
	for s in shelves:
		if s != from_shelf and pred.call(s):
			others.append(s)
	var c := from_shelf.bounds().get_center()
	others.sort_custom(func(a: StorageFacility, b: StorageFacility) -> bool: return a.bounds().get_center().distance_to(c) < b.bounds().get_center().distance_to(c))
	return others.slice(0, count)


## O07 연결된 선반: 대상이 가득 찼을 때 같은 품목을 가진 가장 가까운 다른 선반 (한 번만). [선반, 칸] 또는 []
func _v22_o07_alt(item: ItemInstance, from_shelf: StorageFacility) -> Array:
	if not (EconomyManager.v22_mode and EconomyManager.augments.has("O07")) or shelves.size() < 2:
		return []
	var kind := str(item.data.item_id)
	var best: Array = []
	var best_d := INF
	var c := from_shelf.bounds().get_center()
	for s: StorageFacility in shelves:
		if s == from_shelf or not _shelf_kinds(s.state).has(kind):
			continue
		for slot in s.state.slot_count:
			if s.state.slot_items[slot].size() < s.state.slot_limit:
				var d := c.distance_to(s.bounds().get_center())
				if d < best_d:
					best_d = d
					best = [s, slot]
				break
	return best


## P05 연출: 도착 선반 외곽선을 0.3초 강조한다. 같은 선반은 기존 강조를 대체해 중복 누적하지 않는다 (판정과 무관)
## magic: 외곽선 대신 보라색 마법진이 두 번 깜빡인다 (A05 · A07). shield: 선반 전체를 덮는 보라색 막을 함께 그린다 (R07)
var _arrive_flash := {}


func _v22_arrive(s: StorageFacility, magic := false, shield := false) -> void:
	var id := s.state.facility_id + ("_magic" if magic else "")
	if _arrive_flash.has(id) and is_instance_valid(_arrive_flash[id]):
		_arrive_flash[id].queue_free()
	var n := Node2D.new()
	n.z_index = 19
	var b := s.bounds()
	var r := Rect2(to_local(b.position), b.size)
	if magic:
		n.position = r.get_center()
		if shield:
			var dome := StyleBoxFlat.new()
			dome.bg_color = Color(A06_COLOR, 0.35)
			dome.border_color = Color(A06_COLOR, 0.95)
			dome.set_border_width_all(3)
			dome.set_corner_radius_all(18)
			n.draw.connect(func() -> void: n.draw_style_box(dome, Rect2(-r.size / 2.0, r.size).grow(8.0)))
		n.draw.connect(func() -> void: _draw_magic_circle(n, r.size.y * 0.55, Color(A06_COLOR, 0.95)))
	else:
		n.draw.connect(func() -> void: n.draw_rect(r.grow(2.0), Color(1.0, 0.87, 0.53, 0.9), false, 2.0))
	add_child(n)
	_arrive_flash[id] = n
	var tw := n.create_tween()
	if magic:
		tw.tween_property(n, "modulate:a", 0.2, 0.25)
		tw.tween_property(n, "modulate:a", 1.0, 0.15)
	tw.tween_property(n, "modulate:a", 0.0, 0.3)
	tw.tween_callback(func() -> void:
		if _arrive_flash.get(id) == n:
			_arrive_flash.erase(id)
		n.queue_free())


## 창이 연출을 가리므로 한 번에 일어난 자동 전달 (D02 · D06 · D07) 과 자동 보관 (C07 · O07 · D04 · A05 · A07) 을 창 안에 함께 알린다
var _transfer_counts := {}  # 선반 번호 -> 수량
var _delivered_count := 0


func note_delivery() -> void:
	_delivered_count += 1


func _note_transfer(s: StorageFacility) -> void:
	var n := shelves.find(s) + 1
	_transfer_counts[n] = int(_transfer_counts.get(n, 0)) + 1


func _flush_transfer_notice() -> void:
	if inventory_open() and (_delivered_count > 0 or not _transfer_counts.is_empty()):
		var lines := PackedStringArray()
		if _delivered_count > 0:
			lines.append("자동 전달 +%d" % _delivered_count)
		var numbers := _transfer_counts.keys()
		numbers.sort()
		for n: int in numbers:
			lines.append("선반 %d%s 전송 +%d" % [n, "으로" if n % 10 in [3, 6] else "로", _transfer_counts[n]])
		inventory.show_notice("\n".join(lines))
	_transfer_counts.clear()
	_delivered_count = 0


## P05 C07: 분배된 물건을 직접 보관한 선반 위치에서 실제 배치 선반으로 보낸다
func _v22_show_arrival(id: int, origin: Vector2, fac: FacilityState, magic := false) -> void:
	for s: StorageFacility in shelves:
		if s.state == fac:
			_fly_icon(ItemManager.items[id], origin, s.bounds().get_center())
			_v22_arrive(s, magic)
			_note_transfer(s)
			return


## from (기본: 플레이어) 과 가까운 순서의 선반 (선반 외곽까지 거리, 같으면 선반 순서)
func shelves_by_distance(from := player.global_position) -> Array:
	var rows: Array = []
	for i in shelves.size():
		rows.append([_distance_to_shelf(from, shelves[i].bounds()), i])
	rows.sort()
	return rows.map(func(r: Array) -> StorageFacility: return shelves[r[1]])


## D04 정시 배송: 보자기 물건을 같은 종류가 이미 있는 선반에만 가까운 순서로 넣는다 (거리 · 개수 제한 없음). 넣을 곳이 없으면 보자기에 남는다
func v22_sort_bag() -> void:
	var near := shelves_by_distance()
	var origin := player.bag_world_position()
	var prev := _v22_aux_begin()
	for id: int in ItemManager.carried_ids.duplicate():
		var item: ItemInstance = ItemManager.items[id]
		if keep_for_quest.is_valid() and keep_for_quest.call(item):
			continue
		for s: StorageFacility in near:
			var slot := _sort_slot(s.state, str(item.data.item_id))
			if slot >= 0 and ItemManager.place_carried(id, s.state, slot).get("ok", false):
				_v22_show_arrival(id, origin, s.state)
				break
	_v22_aux_end(prev)
	_refresh()


## D04 · A05 · A07 · C07: 같은 종류가 있는 선반에서 넣을 칸. 같은 종류만 든 칸 → 빈칸. 다른 종류가 든 칸에는 섞어 넣지 않는다. 없으면 -1
func _sort_slot(state: FacilityState, kind: String) -> int:
	if not _shelf_kinds(state).has(kind):
		return -1
	var empty := -1
	for slot in state.slot_count:
		var held: Array = state.slot_items[slot]
		if held.is_empty():
			if empty < 0:
				empty = slot
		elif held.size() < state.slot_limit and held.all(func(id: int) -> bool: return str(ItemManager.items[id].data.item_id) == kind):
			return slot
	return empty


## 적재 직후 보조 처리: C07 (하역장). 지금 요청에 필요한 물건은 보자기에 남긴다.
## 나눌 물건과 같은 종류가 이미 있고 넣을 칸도 있는 선반만 대상이다 (빈 선반 · 다른 종류만 있는 선반 · 자리 없는 선반 제외)
func _v22_store_extras(dest: StorageFacility, bag_was_full: bool) -> void:
	if EconomyManager.v22_mode and EconomyManager.augments.has("C07") and bag_was_full:
		var free := func(it: ItemInstance) -> bool: return not (keep_for_quest.is_valid() and keep_for_quest.call(it))
		var fits := func(s: StorageFacility) -> bool: return ItemManager.carried_items().any(func(it: ItemInstance) -> bool: return free.call(it) and _sort_slot(s.state, str(it.data.item_id)) >= 0)
		_v22_fill_from_bag(_v22_states(_v22_nearest_shelves(dest, 2, fits)), 8, free, dest.bounds().get_center())

## R04 긴급 복구: 방금 쓰러져 떨어지는 물건을 관리인과 가까운 것부터 최대 5개 보자기로 바로 담는다 (거리 제한 없음, 보조 처리).
## fallen = [[물건, 선반 위치], ...]. 담지 못한 물건은 바닥에 그대로 남는다
func v22_r04_rescue(fallen: Array) -> void:
	if not (EconomyManager.v22_mode and EconomyManager.augments.has("R04")):
		return
	var cands := fallen.duplicate()
	cands.sort_custom(func(a: Array, b: Array) -> bool: return a[0].world_position.distance_to(player.position) < b[0].world_position.distance_to(player.position))
	var n := 0
	var prev := _v22_aux_begin()
	for c: Array in cands:
		if n >= 5 or not ItemManager.has_room():
			break
		var it: ItemInstance = c[0]
		if DungeonManager.is_protected(it):
			continue
		if ItemManager.try_pick_up(it, it.world_position):
			_fly_icon(it, c[1], player.bag_world_position())
			n += 1
	_v22_aux_end(prev)


## R07 재난 복구 매뉴얼: 쓰러짐을 막은 순간, 물건이 있는 선반마다 보라색 보호막이 한 번 번쩍인다
func v22_r07_shield() -> void:
	for s: StorageFacility in shelves:
		if s.state.total_items() > 0:
			_v22_arrive(s, true, true)



## A05 · A07 이 자동으로 보관할 수 있는 바닥 물건 (주문서 · 요청에 필요한 물건 제외)
func _v22_storable_floor_items() -> Array:
	var out: Array = []
	for v: ItemView in views.values():
		var it: ItemInstance = v.item
		if it.state != ItemInstance.State.INCOMING or it.data.item_id == ScrollEffects.SCROLL_ITEM_ID:
			continue
		if DungeonManager.is_protected(it) or (keep_for_quest.is_valid() and keep_for_quest.call(it)):
			continue
		out.append(it)
	return out


## 바닥 물건을 targets 순서로 보아 같은 종류가 있는 첫 선반에 바로 보관한다. 못 넣으면 바닥에 그대로 둔다
func _v22_floor_to_shelf(item: ItemInstance, targets: Array) -> bool:
	var from := item.world_position
	var prev := _v22_aux_begin()
	var ok := false
	for s: StorageFacility in targets:
		var slot := _sort_slot(s.state, str(item.data.item_id))
		if slot >= 0 and ItemManager.floor_into(item, s.state, slot):
			item.incident_id = 0
			_v22_show_arrival(item.instance_id, from, s.state, true)
			ok = true
			break
	_v22_aux_end(prev)
	return ok


## A05 마법진 각인: 8번째 신규 적재 직후, 그 선반에 있는 종류의 바닥 물건을 선반과 가까운 것부터 들어갈 만큼 보관한다 (거리 제한 없음)
func _v22_a05_extra(dest: StorageFacility) -> void:
	if not EconomyManager.v22_a05_fire:
		return
	EconomyManager.v22_a05_fire = false
	var bounds := dest.bounds()
	var cands := _v22_storable_floor_items()
	cands.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return _distance_to_shelf(a.world_position, bounds) < _distance_to_shelf(b.world_position, bounds))
	var n := 0
	for it: ItemInstance in cands:
		if _v22_floor_to_shelf(it, [dest]):
			n += 1
	if n == 0:
		EconomyManager.v22_a05_refund()


## A07 아공간 공명: 먼저 생긴 바닥 물건부터 최대 10개를 같은 종류가 있는 선반 (물건과 가까운 순) 에 보관한다. 보자기는 건드리지 않는다. 보관한 개수를 돌려준다
func _v22_a07_resonate() -> int:
	var cands := _v22_storable_floor_items()
	cands.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.instance_id < b.instance_id)
	var n := 0
	for it: ItemInstance in cands:
		if n >= 10:
			break
		if _v22_floor_to_shelf(it, shelves_by_distance(it.world_position)):
			n += 1
	_flush_transfer_notice()
	return n


func _distance_to_shelf(point: Vector2, bounds: Rect2) -> float:
	return point.distance_to(point.clamp(bounds.position, bounds.end))


## D06 아공간 택배망: 꺼내는 물건이 지금 요청에 필요하면 보자기를 거치지 않고 전달한다 (보스 · 중간보스 요청 포함)
func _v22_can_express(item: ItemInstance) -> bool:
	return EconomyManager.v22_mode and EconomyManager.augments.has("D06") and express_deliver.is_valid() and keep_for_quest.is_valid() and bool(keep_for_quest.call(item))


func _v22_express(item: ItemInstance, from: StorageFacility) -> bool:
	return _v22_can_express(item) and bool(express_deliver.call(item, from))


## C06 직송 계약 (Space): 가까운 바닥 물건부터 보아 처음으로 보낼 수 있는 1개를 보낸다.
## 요청 보호 물건은 자동으로 고르지 않는다 (DEC-18). 플레이어가 직접 클릭한 물건은 _click_pick 이 그대로 보낸다
func _direct_ship_nearest() -> bool:
	if not (EconomyManager.v22_mode and EconomyManager.augments.has("C06")):
		return false
	var cands: Array = []
	for v: ItemView in views.values():
		if v.item.state == ItemInstance.State.INCOMING and v.item.data.item_id != ScrollEffects.SCROLL_ITEM_ID and not DungeonManager.is_protected(v.item):
			cands.append(v.item)
	cands.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.world_position.distance_to(player.position) < b.world_position.distance_to(player.position))
	for it: ItemInstance in cands:
		if _v22_direct_ship(it):
			_shipped = true
			return true
	return false


## C06 직송 계약: 만차에서 바닥 물건을 직접 클릭하거나 Space 를 누르면 같은 품목을 가진 선반 빈칸으로 (정상 줍기 거리)
func _v22_direct_ship(item: ItemInstance) -> bool:
	if not (EconomyManager.v22_mode and EconomyManager.augments.has("C06")) or item.state != ItemInstance.State.INCOMING:
		return false
	if item.world_position.distance_to(player.position) > StorageService.pickup_range():
		return false
	var kind := str(item.data.item_id)
	var from := item.world_position  # P05 C06: 연출 출발점 (바닥 위치)
	for s: StorageFacility in shelves:
		for slot in s.state.slot_count:
			if s.state.slot_items[slot].size() < s.state.slot_limit and ItemManager._slot_has_item_kind(s.state, slot, kind):
				if ItemManager.floor_into(item, s.state, slot):
					_fly_icon(item, from, s.bounds().get_center())  # P05 C06: 실제 목적지로 이동
					_v22_arrive(s)
					return true
	return false


## A06 마법 도서관: 활성 중 클릭한 바닥 물건 1개를 거리와 관계없이 줍는다 (요청 물건 포함. 빈칸 조건은 그대로)
func _v22_remote_pick(item: ItemInstance) -> bool:
	if item.state != ItemInstance.State.INCOMING:
		return false
	var from := item.world_position
	if not ItemManager.try_pick_up(item, from):
		return false
	_fly_icon(item, from, player.bag_world_position())
	return true


## M06 질풍가도: 최근 3초 경로의 기본 반경 안 물건을 최근 위치 우선으로 최대 5개 (보조)
func _v22_m06_extra() -> void:
	var pts := EconomyManager.v22_path_points()
	if pts.is_empty():
		return
	var cands: Array = []
	# 조건부 줍기 배율 (C04) 은 이 M06 을 일으킨 줍기가 직접 줍기일 때만 적용한다. 선정과 실제 줍기가 같은 배율을 쓴다 (R02-P02)
	var trigger_direct := ItemManager.action_source == "direct"
	for v: ItemView in views.values():
		var it: ItemInstance = v.item
		if it.state != ItemInstance.State.INCOMING or it.data.item_id == ScrollEffects.SCROLL_ITEM_ID or DungeonManager.is_protected(it):
			continue
		var kind_mul := EconomyManager.v22_item_pick_mul(it) if trigger_direct else 1.0
		var reach := StorageService.pickup_range(kind_mul)  # DEC-08: 현재 적용 중인 줍기 범위
		for i in pts.size():
			if it.world_position.distance_to(pts[i]) <= reach:
				cands.append([i, it, kind_mul])
				break
	cands.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var n := 0
	var prev := _v22_aux_begin()
	for c in cands:
		if n >= 5 or not ItemManager.has_room():
			break
		if ItemManager.try_pick_up(c[1], pts[c[0]], c[2]):
			n += 1
	_v22_aux_end(prev)


## 직접 줍기 뒤 보조 처리: M04 (걸으며 줍기), M06, R02 (같은 사고 물건)
func _v22_after_pick(item: ItemInstance, tag: int) -> void:
	var E := EconomyManager
	if not E.v22_mode:
		return
	if E.augments.has("M04") and E.v22_walking():
		_v22_pick_extra(2)
	if E.augments.has("M06"):
		_v22_m06_extra()
	if E.augments.has("R02") and tag > 0:
		_v22_pick_extra(3, func(x: ItemInstance) -> bool: return x.incident_id == tag)


## D03 업무 복귀: 거리와 관계없이 가까운 바닥 물건부터 보자기가 찰 때까지 줍는다 (주문서 · 요청 보호 물건 제외). 주운 개수
func _v22_fill_bag_from_floor() -> int:
	var cands: Array = []
	for v: ItemView in views.values():
		if v.item.state == ItemInstance.State.INCOMING and v.item.data.item_id != ScrollEffects.SCROLL_ITEM_ID and not DungeonManager.is_protected(v.item):
			cands.append(v.item)
	cands.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.world_position.distance_to(player.position) < b.world_position.distance_to(player.position))
	var got := 0
	var source := _v22_aux_begin()
	for it: ItemInstance in cands:
		if not ItemManager.has_room():
			break
		var from := it.world_position
		if ItemManager.try_pick_up(it, from):
			_fly_icon(it, from, player.bag_world_position())
			got += 1
	_v22_aux_end(source)
	return got


## 줍기 범위 배율 판정용 (C04 · M07 · D05 · R03 · O06 · A03) 은 각 함수가 맡는다

## 쿨타임 단축 (A01 · A04 공용). 누적 상한 없음 (DEC-04), 남은 시간은 0 아래로 내려가지 않는다. 실제 줄인 초를 돌려준다
func _v22_cut_cd(id: String, amount: float) -> float:
	var rem := float(_active_cooldown(id)[0])
	var cut := minf(amount, rem)
	if cut <= 0.0:
		return 0.0
	match id:
		"find_same":
			_find_cd = maxf(0.0, _find_cd - cut)
		"auto_pick":
			_auto_cd = maxf(0.0, _auto_cd - cut)
		"auto_sort":
			_sort_cd = maxf(0.0, _sort_cd - cut)
		"time_stop":
			DungeonManager.stop_cd = maxf(0.0, DungeonManager.stop_cd - cut)
	return cut


## A04 마력 순환: 서로 다른 수동 스킬(대시 제외)을 쓰면 직전 스킬의 최초 쿨타임의 20%만큼 줄인다 (시전 1회당 1번, DEC-07)
func _v22_a04_on_use(id: String) -> void:
	if not (EconomyManager.v22_mode and EconomyManager.augments.has("A04")) or id == "dash":
		return
	var prev := EconomyManager.v22_a04_last
	EconomyManager.v22_a04_last = id
	if prev != "" and prev != id:
		var info := _active_cooldown(prev)
		if float(info[0]) > 0.0:
			_v22_cut_cd(prev, float(info[1]) * 0.2)


## 가벼운 짐 만료 (DEC-06): 정상 용량 초과분을 플레이어 발 아래에 떨어뜨린다 (마지막 획득 순서부터 최대 3개)
func _on_magic_expired(effect: Dictionary) -> void:
	if str(effect.get("group", "")) != "bag" or player == null:
		return
	ItemManager.drop_bag_overflow(player.global_position)


func _update_magic_label() -> void:
	if magic_box == null:
		return
	var rows: Array = MagicService.active_list()
	var ids: Array = rows.map(func(r: Dictionary) -> String: return r["id"])
	if ids != _magic_ids:
		_magic_ids = ids
		for child in magic_box.get_children():
			child.queue_free()
		for r in rows:
			var line := HBoxContainer.new()
			line.add_theme_constant_override("separation", 6)
			line.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var icon := MagicIcon.new()
			icon.name = "Icon"
			line.add_child(icon)
			var label := Label.new()
			label.name = "Text"
			label.add_theme_font_size_override("font_size", 15)
			FontService.use_light(label)
			label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			line.add_child(label)
			magic_box.add_child(line)
	for i in rows.size():
		var r: Dictionary = rows[i]
		var line: HBoxContainer = magic_box.get_child(i)
		var icon: MagicIcon = line.get_node("Icon")
		var label: Label = line.get_node("Text")
		icon.set_state(float(r["frac"]), bool(r["good"]), String(r["id"]))
		icon.set_tip_enabled(not GrowthUi.any_open and not inventory_open())  # R02: 보자기 창이 열린 동안에는 툴팁 끔
		label.text = "%s %d초" % [r["name"], ceili(float(r["left"]))]
		label.visible = _magic_text_left > 0.0  # 글은 2초만, 아이콘은 계속 보인다
		label.add_theme_color_override("font_color", MagicIcon.GOOD_COLOR if r["good"] else MagicIcon.BAD_COLOR)


## 주문서 지속 효과 아이콘의 마우스 툴팁을 켜고 끈다 (증강 제안 화면 동안 끔)
func _set_magic_tips(on: bool) -> void:
	if magic_box == null:
		return
	for line in magic_box.get_children():
		var icon := line.get_node_or_null("Icon") as MagicIcon
		if icon != null:
			icon.set_tip_enabled(on)


## 주문서 발동 (SCR-02, SCR-03): 지속 효과는 MagicService 가, 즉시 효과는 여기서 처리한다
## 주문서 효과 추첨용
var _magic_rng := RandomNumberGenerator.new()


func _use_scroll(item: ItemInstance) -> void:
	ItemManager.consume_scroll(item)
	EconomyManager.stat_add("scroll")  # 크레딧: 주문서 먹은 횟수
	_apply_scroll(MagicService.cast(_magic_rng))


## F1 디버그: 지정한 주문서 효과를 실제 발동 경로 (지속 · 즉시 처리) 로 적용한다. 주문서 아이템은 쓰지 않는다
func debug_apply_scroll(id: String) -> void:
	_apply_scroll(MagicService.cast(_magic_rng, id))


func _apply_scroll(e: Dictionary) -> void:
	_magic_text_left = MAGIC_TEXT_SECONDS  # 먹은 직후 2초 동안 이름과 남은 초를 보인다
	_refresh()  # 가벼운 짐이면 가방 칸 표시가 바로 바뀐다 (QA M-2)
	if not e["good"]:
		var bgm := get_node_or_null("/root/BgmService")
		if bgm != null:
			bgm.play_warning()  # 나쁜 효과 경고음 (SCR-16)
	match e["id"]:
		"floor_clear":
			var states: Array = []
			for s in shelves:
				states.append(s.state)
			# 주문서 정리는 자동 적재로 집계한다 (멀티 엔딩 H04). 동작은 그대로
			EconomyManager.ending_source_override = "auto"
			var moved := ItemManager.floor_to_shelves(states)
			EconomyManager.ending_source_override = ""
			_refresh()
			# R10: 정리 주문서 성공 안내 제거. 대상 없음 안내만 유지
			if moved <= 0:
				keeper_say("nothing_to_sort")
		"sp_gain":
			EconomyManager.add_run_sp(int(e["sp"]))
			sp_grant(int(e["sp"]))  # STEP-04: 지혜는 SP 연출만 (별도 문구 없음)
		"sp_random":
			var n := _magic_rng.randi_range(int(e["sp_min"]), int(e["sp_max"]))
			EconomyManager.add_run_sp(n)
			sp_grant(n)  # STEP-04: 영감 공통 연출 (기존 팝업 대체, 문구 제거)
		_:
			keeper_say("scroll_effect")  # STEP-03: 긍정 · 부정 지속형 주문서 대사 통일 (이름 · 초 표시 제거)


## R01: 칸이 가득 찼어요 안내 제거. 적재 실패 판정 (place_carried 의 slot_full) 은 그대로 둔다
func _on_store_rejected(_facility_id: String, _text: String) -> void:
	pass


## 보자기 · 선반 · 전달구역에서 놓기가 못 끝났을 때의 사유 → 뚱냥이 대사 (UI-FEEDBACK-02-R01)
## R01 칸 가득 참 · R02 보자기 가득 참 · R03 내려놓지 못함 · R04 전달구역 닫힘
const DROP_REASON_KEYS := {"칸이 가득 찼어요": "slot_full", "보자기가 가득 찼어요": "bag_full", "내려놓지 못한 아이템이 있어요": "cant_place", "전달구역이 닫혀 있어요": "zone_closed"}
var _drop_far := false  # 이번 놓기에서 거리가 모자라 건너뛴 물건이 있었는지


func _on_inventory_reason(text: String) -> void:
	if not DROP_REASON_KEYS.has(text):
		show_message(text)
		return
	keeper_say("too_far" if _drop_far else str(DROP_REASON_KEYS[text]), true)
	_drop_far = false


## 놓을 수 없는 자리에 놓으려 한 경우 (빨간 칸 등): 판정은 _inventory_accepts 그대로, 이유만 말한다
func _on_drop_blocked(target: String, data: Dictionary) -> void:
	var key := _drop_blocked_key(target, data)
	if key != "":
		keeper_say(key, true)


func _drop_blocked_key(target: String, data: Dictionary) -> String:
	var from := str(data.get("from", "")).get_slice(":", 0)
	var ids: Array = data.get("ids", [])
	if ids.is_empty() or _inventory_accepts(target, data):
		return ""
	if target.begins_with("shelf:") and inventory.mode == InventoryMode.Mode.SHELF and shelf != null:
		var k := int(target.get_slice(":", 1))
		if k >= shelf.state.slot_count:
			return ""
		var full: bool = shelf.state.slot_items[k].size() >= shelf.state.slot_limit
		if from == "bag":
			if not ids.any(func(id: int) -> bool: return _store_ok(ItemManager.items[id], shelf)):
				return "too_far"
			return "slot_full" if full else ""
		if from == "shelf" and full and ids.any(func(id: int) -> bool: return ItemManager.items[id].slot_index != k):
			return "slot_full"
	elif target == "zone" and from == "bag" and inventory.mode == InventoryMode.Mode.ZONE:
		if zone_open_check.is_valid() and not zone_open_check.call():
			return "zone_closed"
	elif target == "bag" and from == "zone" and inventory.mode == InventoryMode.Mode.ZONE:
		return "" if ItemManager.has_room() else "bag_full"
	elif target == "bag" and from == "shelf" and inventory.mode == InventoryMode.Mode.SHELF:
		if not ids.any(func(id: int) -> bool: return _take_ok(shelf, ItemManager.items[id])):
			return "too_far"
		return "" if ItemManager.has_room() else "bag_full"
	return ""


func _on_state_changed(id: int, _state: int) -> void:
	if views.has(id):
		views[id].sync()
		_drop_find_highlight(views[id])
	EconomyManager.v22_a06_check_full()
	_refresh()


## P01 (PLAY-FIX-04): 찾기 강조는 바닥에 있는 동안만이다. 주워 간 (바닥을 떠난) 아이템의 초록 외곽선은 남은 시간과 상관없이 바로 끈다
func _drop_find_highlight(v: ItemView) -> void:
	if v.find_outline and v.item.state != ItemInstance.State.INCOMING:
		v.set_find_outline(false)
		_find_views.erase(v)


func _refresh() -> void:
	ItemManager.floor_blocked = extra_blocked.duplicate()
	for i in shelves.size():
		shelves[i].shelf_index = i
		shelves[i].refresh_look()
		ItemManager.floor_blocked.append(shelves[i].bounds())
	EconomyManager.slots_full = not shelves.is_empty() and shelves.all(func(s: StorageFacility) -> bool: return s.state.slot_count >= 6)  # D2: 칸 증강 후보 판단용
	_refresh_inventory()
	if inventory_open() and inventory.mode == InventoryMode.Mode.SHELF:
		_show_inventory_shelf()


func _on_capacity_changed(_capacity: int) -> void:
	_refresh()




## 야간 밝기 (CAMP-ATMOSPHERE-01 STEP03): 휴식 진행률 0~1 을 야간 덮개 세기에 건다. 0 이면 덮개를 끈다
func set_night_progress(progress: float) -> void:
	night.set_progress(progress)
	night.refresh_mask()


## 관리인 조명을 관리인 위치에 붙인다 (이동 · 대시 중에도 매 프레임)
func _follow_lights() -> void:
	if _player_light == null:
		return
	# 관리인 조명 반경 (영구 스킬 레벨 · 비교 인자): 바뀔 때만 크기를 고친다. 선반 조명은 영향 없음
	var radius := NightDim.player_radius_px()
	if not is_equal_approx(radius, _player_radius_px):
		_player_radius_px = radius
		NightLights.set_circle(_player_light, radius / WorldView.zoom())
		night.refresh_mask()
	if player != null and _player_light.position != player.position:
		_player_light.position = player.position
		night.refresh_mask()


## 선반 고정 조명 (활성 선반마다 하나). 선반 몸통 범위 + 외곽 추가 범위
func _add_shelf_light(s: StorageFacility) -> void:
	_shelf_lights.append(night.add_rect(s.bounds(), NightDim.SHELF_MARGIN_PX))


## 저장을 불러와 선반을 다시 만든 뒤: 이전 선반의 조명을 지우고 현재 선반 위치로 다시 놓는다 (조명이 겹쳐 밝아지지 않게)
func _rebuild_shelf_lights() -> void:
	for l in _shelf_lights:
		l.free()
	_shelf_lights.clear()
	for s in shelves:
		_add_shelf_light(s)
	night.refresh_mask()


## D안 카메라. 월드 논리 크기는 맵 영역 ÷ 배율 (WorldView.room) 이고, 카메라 배율로 화면 맵 영역 (24,24 · 1232 x 488) 에 맞춘다.
## top_level 이라 방 흔들림 (position 변경) 은 카메라에 전달되지 않는다. HUD 는 CanvasLayer 라 카메라 영향을 받지 않는다.
func _setup_trial_camera() -> void:
	var z := WorldView.zoom()
	if z == 1.0:
		return
	var cam := Camera2D.new()
	cam.top_level = true
	cam.zoom = Vector2(z, z)
	# 화면 중심 (640,360) 이 월드 (cx,cy) 가 되도록 해서 월드 (0,0) 이 화면 (24,24) 에 온다
	cam.position = (Vector2(640, 360) - WorldView.MAP_SCREEN.position) / z
	add_child(cam)
	cam.make_current()
