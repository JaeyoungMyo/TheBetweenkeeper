# 아공간 방: 벽, 선반, 플레이어, UI 연결 (U1)
class_name StorageRoom
extends Node2D

const ITEM_IDS := ["potion_hp", "scroll", "sword", "dagger", "axe", "helmet", "shield", "boots", "armor", "ore_box",
	"raw_meat", "chicken_leg", "meat_chunk", "sausage", "jerky", "egg", "bread", "mushroom", "carrot", "potato", "jam", "arrow", "bow", "long_sword", "pickaxe", "staff", "sickle", "short_blade", "medal", "necklace"]
const ROOM := Rect2(232, 80, 816, 480)  # 맵: 가운데, 왼쪽 목록 · 오른쪽 선반 창 사이 (겹치지 않음)
const START_SHELVES := 3
## 선반 최대 6개 (기본 3개 + 선반 추가 증강 최대 3회)
## 선반 그림은 최대 96 x 85 (6칸). 위치는 선반 바닥선 중심보다 42 위. 줄 사이에 서서 지나갈 공간을 둔다
const FLY_SECONDS := 0.3  # 줍기 · 넣기 · 꺼내기 날아가는 시간
const SHELF_POSITIONS := [Vector2(640, 180), Vector2(380, 180), Vector2(900, 180), Vector2(380, 340), Vector2(640, 340), Vector2(900, 340)]

var player: PlayerController
var growth: GrowthUi
## 마지막으로 다가간 선반
var shelf: StorageFacility
var shelves: Array[StorageFacility] = []
var views: Dictionary = {}
var list_panel: ItemListPanel
var shelf_panel: ShelfPanel
## E 창 (보자기 창, INV-03). 열려 있는 동안 inventory_mode 를 따른다
var inventory: InventoryWindow
## 플레이어가 전달구역 위에 서 있는지 · 전달구역이 열렸는지 (던전 UI 가 채운다)
var zone_check: Callable
var zone_open_check: Callable
## 전달 모드 끌어 놓기 (던전 UI 가 채운다): zone_deliver(ids) -> 넣은 개수, zone_take_back(ids) -> 되찾은 개수
var zone_deliver: Callable
var zone_take_back: Callable
var message: Label
## 지속 주문서 효과 아이콘 목록
var magic_box: VBoxContainer
var _magic_ids: Array = []
## 이름과 남은 초를 보여 줄 남은 시간 (주문서를 먹은 뒤 2초). 아이콘은 항상 보인다
const MAGIC_TEXT_SECONDS := 2.0
var _magic_text_left := 0.0
## 선반 말고도 아이템이 떨어지면 안 되는 영역 (전달 영역). 던전 UI 가 채운다
var extra_blocked: Array = []


func _ready() -> void:
	_magic_rng.randomize()
	MagicService.changed.connect(_refresh)
	ItemManager.floor_blocked = extra_blocked.duplicate()
	_build_room()
	ItemManager.floor_bounds = ROOM
	_build_ui()
	ItemManager.item_state_changed.connect(_on_state_changed)
	ItemManager.store_rejected.connect(_on_store_rejected)
	ItemManager.capacity_changed.connect(_on_capacity_changed)
	DungeonManager.delivery_changed.connect(_refresh_inventory_zone)
	_refresh()


func _build_room() -> void:
	var floor_rect := TextureRect.new()
	floor_rect.texture = load("res://art/floor/room/floor.png")  # 나무 마루 (art/floor/room, 원본 시트에서 잘라 이음매 처리)
	floor_rect.stretch_mode = TextureRect.STRETCH_TILE
	floor_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	floor_rect.position = ROOM.position
	floor_rect.size = ROOM.size
	floor_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(floor_rect)
	var t := 20.0
	var wall_h := load("res://art/floor/room/wall_h.png") as Texture2D
	var wall_v := load("res://art/floor/room/wall_v.png") as Texture2D
	var wall_corner := load("res://art/floor/room/wall_corner.png") as Texture2D
	_wall(Rect2(ROOM.position.x - t, ROOM.position.y - t, ROOM.size.x + t * 2, t), wall_h)
	_wall(Rect2(ROOM.position.x - t, ROOM.end.y, ROOM.size.x + t * 2, t), wall_h)
	_wall(Rect2(ROOM.position.x - t, ROOM.position.y, t, ROOM.size.y), wall_v)
	_wall(Rect2(ROOM.end.x, ROOM.position.y, t, ROOM.size.y), wall_v)
	# 모서리 4개: 좌우 반전으로 방향 맞춤 (충돌은 위·아래 벽이 담당)
	_corner(Vector2(ROOM.position.x - t, ROOM.position.y - t), wall_corner, false, false)
	_corner(Vector2(ROOM.end.x, ROOM.position.y - t), wall_corner, true, false)
	_corner(Vector2(ROOM.position.x - t, ROOM.end.y), wall_corner, false, true)
	_corner(Vector2(ROOM.end.x, ROOM.end.y), wall_corner, true, true)
	# 초기 선반: 본 게임 3개 (선반당 3칸 x 6개). 튜토리얼은 1개 (_initial_shelf_count 재정의)
	for i in _initial_shelf_count():
		add_shelf()
	shelf = shelves[0]
	player = preload("res://scenes/storage/player.tscn").instantiate()
	player.position = ROOM.get_center()
	player.z_index = 1
	add_child(player)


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
	# 새로 만든 선반을 가리키도록 다시 잡는다 (해제된 옛 선반을 들고 있으면 E 에서 오류가 난다)
	shelf = shelves[0] if not shelves.is_empty() else null
	refresh()


func add_shelf() -> void:
	EconomyManager.shelves_full = shelves.size() + 1 >= 6
	var s: StorageFacility = preload("res://scenes/storage/storage_facility.tscn").instantiate()
	s.data = load("res://data/facilities/shelf_basic.tres")
	s.facility_id = "shelf_%d" % (shelves.size() + 1)
	s.position = SHELF_POSITIONS[shelves.size()]
	add_child(s)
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
	var front := Vector2(area.get_center().x, area.end.y + 14)
	for v: ItemView in views.values():
		if v.item.state == ItemInstance.State.INCOMING and area.has_point(v.item.world_position):
			v.item.world_position = ItemManager.floor_position(front)
			v.sync()
	if area.has_point(player.position):
		player.position = front
	return true


func open_panel() -> void:
	var i := shelves.find(shelf)
	shelf_panel.show_for(shelf.state, ItemManager.items, "선반 %d" % (i + 1))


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


## 벽: 충돌 사각형 + 타일 그림 (art/floor/room/wall_*.png, 이음매 없이 반복)
func _wall(r: Rect2, tex: Texture2D) -> void:
	var body := StaticBody2D.new()
	body.position = r.get_center()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = r.size
	shape.shape = box
	body.add_child(shape)
	var art := TextureRect.new()
	art.texture = tex
	art.stretch_mode = TextureRect.STRETCH_TILE
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.position = -r.size / 2
	art.size = r.size
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(art)
	add_child(body)


## 모서리 그림 (충돌 없음). flip_h/flip_v 로 방향을 맞춘다.
func _corner(pos: Vector2, tex: Texture2D, flip_h: bool, flip_v: bool) -> void:
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.position = pos
	s.flip_h = flip_h
	s.flip_v = flip_v
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(s)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	# 지속 주문서 효과: 시계 아이콘 (바늘이 돌고, 남은 시간이 줄면 회색으로 바랜다) + 이름과 남은 초 (SCR-15)
	magic_box = VBoxContainer.new()
	magic_box.position = Vector2(246, 92)  # 맵 안 왼쪽 위 (아이템 목록 패널 오른쪽)
	magic_box.add_theme_constant_override("separation", 4)
	magic_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(magic_box)
	list_panel = preload("res://scenes/ui_storage/item_list_panel.tscn").instantiate()
	# 맵 왼쪽 (아이템 목록) 과 오른쪽 (선반 창) 에 맵 위쪽에 맞춰 놓는다
	list_panel.position = Vector2(16, 80)
	layer.add_child(list_panel)
	shelf_panel = preload("res://scenes/ui_storage/shelf_panel.tscn").instantiate()
	shelf_panel.position = Vector2(1076, 80)
	layer.add_child(shelf_panel)
	inventory = InventoryWindow.new()
	inventory.name = "InventoryWindow"
	inventory.accept_check = Callable(self, "_inventory_accepts")
	inventory.drop_handler = Callable(self, "_inventory_drop")
	inventory.message_handler = Callable(self, "show_message")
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
	SaveService.shelves_provider = Callable(self, "_capture_shelves")
	var pause := PauseMenu.new()
	pause.name = "PauseMenu"
	add_child(pause)
	growth = GrowthUi.new()
	growth.name = "GrowthUi"
	growth.room = self
	add_child(growth)
	if OS.is_debug_build():
		var debug := DebugMenu.new()
		debug.name = "DebugMenu"
		debug.room = self
		add_child(debug)


## 들고 있거나 선반에 있는 아이템을 플레이어 발 아래 바닥에 떨어뜨린다
func drop_to_floor(id: int) -> void:
	if not ItemManager.drop_carried_at(id, player.feet_position()):
		ItemManager.drop_stored(ItemManager.items[id], shelf_of(ItemManager.items[id]), player.feet_position())


func add_item(data: ItemData, pos: Vector2, drop_in := false) -> ItemInstance:
	var item: ItemInstance = ItemManager.create_item(data, 0)
	item.world_position = ItemManager.floor_position(pos)
	# drop_in: 맵 위 가운데에서 떨어져 내려온다 (입고 연출)
	attach_item(item, Vector2(ROOM.get_center().x, ROOM.position.y - 40) if drop_in else Vector2.INF)
	return item


## 이미 만들어진 아이템에 맵 표시 (상점 구매품, 출력공간에서 나온 아이템)
## from_world 가 INF 가 아니면 그 위치에서 떨어져 내려오는 연출을 한다
func attach_item(item: ItemInstance, from_world := Vector2.INF) -> void:
	var view: ItemView = preload("res://scenes/storage/item.tscn").instantiate()
	add_child(view)
	view.setup(item)
	if from_world != Vector2.INF:
		view.play_drop(from_world)
	views[item.instance_id] = view


var _message_tween: Tween


func show_message(text: String) -> void:
	_show_message_at(text, Vector2(560, 64), HORIZONTAL_ALIGNMENT_LEFT)


## 공지처럼 화면 가운데 (가로 · 세로) 에 띄운다 (튜토리얼 완료 등)
func show_message_centered(text: String) -> void:
	_show_message_at(text, Vector2(0, 340), HORIZONTAL_ALIGNMENT_CENTER)


func _show_message_at(text: String, pos: Vector2, align: HorizontalAlignment) -> void:
	message.text = text
	message.position = pos
	message.size = Vector2(1280, 0) if align == HORIZONTAL_ALIGNMENT_CENTER else Vector2.ZERO
	message.horizontal_alignment = align
	if _message_tween != null and _message_tween.is_valid():
		_message_tween.kill()
	_message_tween = create_tween()
	_message_tween.tween_interval(2.0)
	_message_tween.tween_callback(func() -> void:
		message.text = ""
		message.position = Vector2(560, 64)
		message.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		message.size = Vector2.ZERO)


func _process(_d: float) -> void:
	for v: ItemView in views.values():
		if v.item.state == ItemInstance.State.CARRIED:
			v.position = player.position + Vector2(0, -18 - 8 * ItemManager.carried_ids.find(v.item.instance_id))
	MagicService.frozen = false  # 창이 열려 있어도 주문서 효과 시간은 흐른다 (INV-15, SCR-12 폐지)
	_magic_text_left = maxf(0.0, _magic_text_left - _d)
	_update_magic_label()
	_update_inventory()
	# X: 선반이 열려 있고 고른 아이템이 있으면 그것을 꺼내고, 아니면 가까운 아이템을 줍는다
	if shelf_panel.visible and Input.is_action_just_pressed("mark_item"):
		shelf_panel.toggle_mark()
	if Input.is_action_just_pressed("interact"):
		if shelf_panel.visible and not shelf_panel.take_targets().is_empty():
			_take_out_targets()
		else:
			interact()
	# ESC: E 창이 열려 있으면 메뉴 대신 창만 닫는다 (손에 든 것·꺼낼 것이 있어도 닫을 수 있다)
	if inventory_open() and Input.is_action_just_pressed("pause"):
		close_inventory()
		shelf_closed_by_key = true
		ShelfPanel.closed_by_esc_frame = Engine.get_process_frames()
	if Input.is_action_just_pressed("open_shelf"):
		toggle_shelf()
	# 선반 패널이 열려 있으면 이동을 잠그고, ←→ 로 고른 뒤 X 로 꺼낸다
	# 선반 패널이나 구매 메뉴가 열려 있는 동안에는 캐릭터가 움직이지 않는다 (↑↓←→ 는 메뉴용)
	player.locked = inventory_open() and InventoryMode.locks_player(inventory.mode)
	if shelf_panel.visible:
		# ←→: 같은 칸 안에서 아이템 고르기 / ↑↓: 다른 선반으로 포커스 이동
		if Input.is_action_just_pressed("shelf_left"):
			shelf_panel.move_selection(-1)
		if Input.is_action_just_pressed("shelf_right"):
			shelf_panel.move_selection(1)
		if Input.is_action_just_pressed("shelf_up"):
			shelf_panel.move_slot(-1)
		if Input.is_action_just_pressed("shelf_down"):
			shelf_panel.move_slot(1)
	if Input.is_action_just_pressed("drop_item"):
		drop_first()
	if Input.is_action_just_pressed("dash") and MetaService.has_dash():
		if player.try_dash() == false and player.dash_wait() > 0.0:
			show_message("대시 준비 중 (%d초)" % ceili(player.dash_wait()))
	_find_cd = maxf(0.0, _find_cd - _d)
	if Input.is_action_just_pressed("find_same") and MetaService.has_find_same():
		if _find_cd > 0.0:
			show_message("같은 아이템 찾기 준비 중 (%d초)" % ceili(_find_cd))
		else:
			find_same()
			_find_cd = MetaService.find_same_cooldown()
	_update_find_highlight(_d)
	for i in 6:
		if Input.is_action_just_pressed("slot_%d" % (i + 1)):
			store_in_slot(i)


## Z: 목록 맨 위 아이템을 발 아래에 내려놓는다
## 전달 선반 등 다른 곳이 Z 를 가로챌 때 쓴다. true 를 돌려주면 바닥에 내려놓지 않는다
var drop_override: Callable


## 같은 아이템 찾기 (Q): 들고 있는 아이템과 같은 종류를 바닥에서 잠깐 밝게 보여 준다
const FIND_SECONDS := 4.0
var _find_left := 0.0
var _find_views: Array = []


## 같은 아이템 찾기 쿨타임 남은 시간 (초)
var _find_cd := 0.0


func find_same() -> void:
	if ItemManager.carried_ids.is_empty():
		show_message("들고 있는 아이템이 없습니다")
		return
	var kind: String = ItemManager.items[ItemManager.carried_ids[0]].data.item_id
	_clear_find_highlight()
	var on_floor := 0
	var on_shelf := 0
	for v: ItemView in views.values():
		if v.item.data.item_id != kind or ItemManager.carried_ids.has(v.item.instance_id):
			continue
		if v.item.state == ItemInstance.State.INCOMING:
			on_floor += 1
			v.modulate = Color(1, 0.95, 0.35)
			_find_views.append(v)
		elif v.item.state == ItemInstance.State.STORED:
			on_shelf += 1
	_find_left = FIND_SECONDS
	show_message("같은 아이템: 바닥 %d · 선반 %d (잠시 밝게 표시)" % [on_floor, on_shelf])


func _update_find_highlight(delta: float) -> void:
	if _find_left <= 0.0:
		return
	_find_left -= delta
	if _find_left <= 0.0:
		_clear_find_highlight()


func _clear_find_highlight() -> void:
	for v in _find_views:
		if is_instance_valid(v):
			v.modulate = Color.WHITE
	_find_views.clear()
	_find_left = 0.0


func drop_first() -> void:
	if drop_override.is_valid() and drop_override.call():
		return
	if not ItemManager.carried_ids.is_empty():
		drop_to_floor(ItemManager.carried_ids[0])


## 아이템 그림이 한 점에서 다른 점으로 곡선을 그리며 날아간다 (가방 · 선반 사이). 로직 판정과 무관한 연출이다
func _fly_icon(item: ItemInstance, from_world: Vector2, to_world: Vector2) -> void:
	var tex := item.data.icon()
	if tex == null:
		return
	var sprite := Sprite2D.new()
	sprite.texture = tex
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2(1.25, 1.25)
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
	tween.parallel().tween_property(sprite, "scale", Vector2(0.4, 0.4), FLY_SECONDS)
	tween.parallel().tween_property(sprite, "modulate:a", 0.0, FLY_SECONDS).set_delay(FLY_SECONDS * 0.6)
	tween.tween_callback(sprite.queue_free)


## 숫자 키 1~6: 패널이 열려 있으면 목록 맨 위 아이템을 해당 칸에 적재
## 숫자 키 1~6 (선반 열림 상태): 들고 있는 맨 위 아이템을 그 칸에 넣는다 (꺼내기는 ←→ 고른 뒤 X)
func store_in_slot(slot: int) -> void:
	if not shelf_panel.visible or shelf == null or slot >= shelf.state.slot_count:
		return
	if ItemManager.carried_ids.is_empty():
		return  # 빈 손이면 조용히 무시한다 (메시지 없음)
	var item_id: int = ItemManager.carried_ids[0]
	var from_bag := player.bag_world_position()
	var to_shelf := shelf.bounds().get_center()
	var result := ItemManager.place_carried(item_id, shelf.state, slot)
	if result.get("ok", false):
		_fly_icon(ItemManager.items[item_id], from_bag, to_shelf)
	# 손이 비면 창을 닫는다 (이동 잠금 해제). 빈 손으로 연 선반은 이 줄에 오지 않으므로 열린 채 유지된다
	if ItemManager.carried_ids.is_empty() and shelf_panel.visible:
		close_inventory()


## 선반에서 꺼낸 뒤 호출 (튜토리얼이 확인에 쓴다)
func on_take_out_done() -> void:
	pass


## 앞에 있는 선반을 현재 선반으로 고른다 (패널이 열려 있으면 유지)
## 어느 선반이든 가까이 있는지 (↑↓ 로 먼 선반을 보고 있어도 패널을 유지한다)
func _near_any_shelf() -> bool:
	for s in shelves:
		if StorageService.near_rect(player.global_position, s.bounds()):
			return true
	return false


func near_shelf() -> bool:
	if not shelf_panel.visible:
		for s in shelves:
			if StorageService.near_rect(player.global_position, s.bounds()):
				shelf = s
				return true
	return shelf != null and StorageService.near_rect(player.global_position, shelf.bounds())


## X: 가까운 아이템 줍기 (선반 열고 닫기는 E 만 쓴다)
## 바닥 줍기 다음으로 시도하는 훅 (던전 UI 가 전달 영역에서 꺼내기를 맡는다). true 면 처리됨
var pickup_override: Callable


func interact() -> void:
	if _pick_nearest():
		return
	if pickup_override.is_valid() and pickup_override.call():
		return
	if not ItemManager.has_room() and _has_pickable_nearby():
		show_message("더 들 수 없습니다 (손이 가득 찼습니다)")


## E 로 닫았는지 기록 (튜토리얼의 선반 닫기 단계가 본다. 멀어져서 닫힌 것과 구분)
var shelf_closed_by_key := false


## E: 창을 열고 닫는다. 서 있는 자리에 따라 보자기 · 선반 · 전달 모드로 연다 (INV-10, 11)
func toggle_shelf() -> void:
	if inventory_open():
		close_inventory()
		shelf_closed_by_key = true
	else:
		open_inventory()


func inventory_open() -> bool:
	return inventory != null and inventory.visible


func open_inventory() -> void:
	inventory.visible = true
	KeyboardOnly.inventory_open = true
	list_panel.hide()
	_refresh_inventory()
	_apply_inventory_mode(_pick_inventory_mode())


func close_inventory() -> void:
	if inventory != null:
		inventory.visible = false
	KeyboardOnly.inventory_open = false
	if list_panel != null:
		list_panel.show()
	if shelf_panel != null and shelf_panel.visible:
		shelf_panel.clear_marks()
		shelf_panel.hide()
	if shelf_panel != null:
		shelf_panel.modulate.a = 1.0


## 전달 모드 오른쪽 포탈: 넣어 둔 아이템과 열림 / 닫힘 (INV-22)
func _refresh_inventory_zone() -> void:
	if inventory_open() and inventory.mode == InventoryMode.Mode.ZONE:
		inventory.show_zone(DungeonManager.delivery.items.duplicate(), zone_open_check.is_valid() and zone_open_check.call())


func _show_inventory_shelf() -> void:
	if shelf != null and inventory != null:
		inventory.show_shelf(shelf.state, ItemManager.items, "선반 %d" % (shelves.find(shelf) + 1))


func _on_zone() -> bool:
	return zone_check.is_valid() and zone_check.call()


func _pick_inventory_mode() -> InventoryMode.Mode:
	var on_zone := _on_zone()
	return InventoryMode.pick(not on_zone and near_shelf(), on_zone)


func _apply_inventory_mode(m: InventoryMode.Mode) -> void:
	inventory.set_mode(m, zone_open_check.is_valid() and zone_open_check.call())
	if m == InventoryMode.Mode.ZONE:
		_refresh_inventory_zone()
	if m == InventoryMode.Mode.SHELF:
		# 오른쪽은 새 선반 그림 (6칸, 거미줄). 옛 선반 패널은 키보드 조작 (숫자 키 · Space · X) 이 남아 있는 동안
		# 보이지 않게 열어 둔다 (6단계에서 키보드 선반 조작과 함께 없앤다)
		open_panel()
		shelf_panel.modulate.a = 0.0
		_show_inventory_shelf()
	elif shelf_panel.visible:
		shelf_panel.clear_marks()
		shelf_panel.hide()


## 창이 열려 있는 동안 매 프레임: 보자기 모드에서 선반 앞 · 전달구역 위에 서면 그 모드로 바꾼다 (INV-13).
## 선반 모드에서 선반이 닫혔거나 (손이 비어 자동으로 닫힘) 멀어지면 창을 닫는다
func _update_inventory() -> void:
	if not inventory_open():
		return
	match inventory.mode:
		InventoryMode.Mode.BAG:
			var m := _pick_inventory_mode()
			if m != InventoryMode.Mode.BAG:
				_apply_inventory_mode(m)
		InventoryMode.Mode.SHELF:
			if not shelf_panel.visible or not _near_any_shelf():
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
		if k >= shelf.state.slot_count or shelf.state.slot_items[k].size() >= shelf.state.slot_limit:
			return false  # 거미줄 칸이거나 가득 찬 칸
		if from == "shelf":
			return data["ids"].any(func(id: int) -> bool: return ItemManager.items[id].slot_index != k)
		return from == "bag"
	if target == "zone":
		# 보자기 → 포탈: 전달구역이 열려 있을 때만 (INV-22). 선반 → 포탈은 없다 (INV-26)
		return from == "bag" and inventory.mode == InventoryMode.Mode.ZONE and zone_open_check.is_valid() and zone_open_check.call()
	if target == "bag":
		if from == "zone":
			return inventory.mode == InventoryMode.Mode.ZONE and ItemManager.has_room()
		return from == "shelf" and inventory.mode == InventoryMode.Mode.SHELF and ItemManager.has_room()
	return false


## 들어갈 수 있는 만큼만 옮긴다. {"moved": 옮긴 개수, "reason": 못 옮긴 이유 (다 옮겼으면 "")}
func _inventory_drop(target: String, data: Dictionary) -> Dictionary:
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
		for id in ids:
			var item: ItemInstance = ItemManager.items[id]
			if from == "bag":
				if ItemManager.place_carried(id, shelf.state, k).get("ok", false):  # 보자기 → 선반 (INV-20)
					moved += 1
			elif item.slot_index == k:
				moved += 1  # 이미 그 칸에 있다
			elif ItemManager.move_stored(item, shelf.state, k).get("ok", false):  # 칸 → 칸 (INV-21)
				moved += 1
	elif target == "zone":
		reason = "전달구역이 닫혀 있어요"
		moved = zone_deliver.call(ids) if zone_deliver.is_valid() else 0
	elif target == "bag" and from == "zone":
		# 포탈 → 보자기 (되찾기, INV-22). 보자기가 차면 멈춘다
		reason = "보자기가 가득 찼어요"
		moved = zone_take_back.call(ids) if zone_take_back.is_valid() else 0
	elif target == "bag":
		# 선반 → 보자기 (INV-20). 보자기가 차면 멈춘다
		reason = "보자기가 가득 찼어요"
		for id in ids:
			var item: ItemInstance = ItemManager.items[id]
			if item.state == ItemInstance.State.STORED and ItemManager.take_out(item, shelf.state):
				moved += 1
	_refresh()
	return {"moved": moved, "reason": "" if moved == ids.size() else reason}


func _refresh_inventory() -> void:
	if inventory != null:
		inventory.refresh(ItemManager.carried_items(), ItemManager.capacity())


func _has_pickable_nearby() -> bool:
	for v: ItemView in views.values():
		if v.item.state == ItemInstance.State.INCOMING and player.position.distance_to(v.item.world_position) <= StorageService.pickup_range():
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
		return false
	var from_world := best.world_position
	if not ItemManager.try_pick_up(best, player.position):
		return false
	_fly_icon(best, from_world, player.bag_world_position())
	return true


## 지속 효과 아이콘 갱신: 목록이 바뀔 때만 행을 새로 만들고, 매 프레임 남은 시간을 반영한다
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
			label.add_theme_font_size_override("font_size", 13)
			label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			line.add_child(label)
			magic_box.add_child(line)
	for i in rows.size():
		var r: Dictionary = rows[i]
		var line: HBoxContainer = magic_box.get_child(i)
		var icon: MagicIcon = line.get_node("Icon")
		var label: Label = line.get_node("Text")
		icon.set_state(float(r["frac"]), bool(r["good"]))
		label.text = "%s %d초" % [r["name"], ceili(float(r["left"]))]
		label.visible = _magic_text_left > 0.0  # 글은 2초만, 아이콘은 계속 보인다
		label.add_theme_color_override("font_color", MagicIcon.GOOD_COLOR if r["good"] else MagicIcon.BAD_COLOR)


## 주문서 발동 (SCR-02, SCR-03): 지속 효과는 MagicService 가, 즉시 효과는 여기서 처리한다
## 주문서 효과 추첨용
var _magic_rng := RandomNumberGenerator.new()


func _use_scroll(item: ItemInstance) -> void:
	ItemManager.consume_scroll(item)
	var e := MagicService.cast(_magic_rng)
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
			var moved := ItemManager.floor_to_shelves(states)
			_refresh()
			show_message("정리: 바닥 아이템 %d개를 선반에 넣었어요" % moved if moved > 0 else "정리: 선반에 넣을 바닥 아이템이 없어요")
		"sp_gain":
			EconomyManager.add_run_sp(int(e["sp"]))
			show_message("지혜: SP +%d" % int(e["sp"]))
		_:
			var secs := int(e.get("seconds", 0))
			show_message("%s %d초%s" % [e["name"], secs, "" if e["good"] else " (나쁜 효과)"])


## X: 표시한 아이템 (또는 고른 아이템 하나)을 한 번에 꺼낸다. 손이 차면 들 수 있는 만큼만 꺼내고 패널을 닫는다
func _take_out_targets() -> void:
	var targets := shelf_panel.take_targets()
	var taken := 0
	for id in targets:
		if not ItemManager.items.has(id):
			continue
		var item: ItemInstance = ItemManager.items[id]
		var from_shelf := _shelf_center_of(item)
		if not ItemManager.take_out(item, shelf_of(item)):
			break
		_fly_icon(item, from_shelf, player.bag_world_position())
		taken += 1
	shelf_panel.clear_marks()
	if taken == 0:
		show_message("더 들 수 없습니다")
		return
	if taken < targets.size():
		show_message("손이 가득 차서 %d개만 꺼냈어요" % taken)
	shelf_panel.hide()
	on_take_out_done()


func _on_take_out(id: int) -> void:
	var item: ItemInstance = ItemManager.items[id]
	var from_shelf := _shelf_center_of(item)
	if not ItemManager.take_out(item, shelf_of(item)):
		show_message("더 들 수 없습니다")
	else:
		_fly_icon(item, from_shelf, player.bag_world_position())
		on_take_out_done()


## 아이템이 들어 있는 선반의 중심 (월드 좌표). 연출 시작점/도착점에 쓴다
func _shelf_center_of(item: ItemInstance) -> Vector2:
	for s in shelves:
		if s.state.facility_id == item.facility_id:
			return s.bounds().get_center()
	return player.bag_world_position()


func _on_store_rejected(_facility_id: String, text: String) -> void:
	show_message(text)


func _on_state_changed(id: int, _state: int) -> void:
	if views.has(id):
		views[id].sync()
	_refresh()


func _refresh() -> void:
	ItemManager.floor_blocked = extra_blocked.duplicate()
	for i in shelves.size():
		shelves[i].shelf_index = i
		shelves[i].refresh_look()
		ItemManager.floor_blocked.append(shelves[i].bounds())
	list_panel.refresh(ItemManager.carried_items(), ItemManager.capacity())
	_refresh_inventory()
	if inventory_open() and inventory.mode == InventoryMode.Mode.SHELF:
		_show_inventory_shelf()
	if shelf_panel.visible:
		open_panel()


func _on_capacity_changed(_capacity: int) -> void:
	_refresh()


