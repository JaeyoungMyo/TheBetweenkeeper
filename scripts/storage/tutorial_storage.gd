# 튜토리얼 (7단계): 메인 메뉴의 "튜토리얼" 에서만 실행. 끝나면 완료 표시 후 메인 메뉴로 돌아간다
extends StorageRoom

const TUTORIAL_IDS := ["potion_hp", "bread", "sword", "dagger", "helmet"]
const ITEM_SPOT_Y := 280.0
const TUTORIAL_BAG := 10
const MENU_SCENE := "res://scenes/main_menu.tscn"
## 튜토리얼의 긴급 요청 · 마을 판매 시간: 99초에 고정 (줄어들지 않아 시간 초과 이벤트가 없다)
const TUTORIAL_TIME := 99.0

## 실행 중에는 true. 테스트에서는 false 로 두어 씬 전환을 막는다
var auto_return := true
var tutorial_items: Array[ItemInstance] = []
var completed := false
var take_out_count := 0

var _ui: DungeonUi
var _guide: CanvasLayer
var _guide_label: RichTextLabel
var _guide_button: Button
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
var _sell_ok := false
var _floor_item: ItemInstance = null


func _initial_shelf_count() -> int:
	return 1


## 튜토리얼은 스킬 보너스를 쓰지 않는다 (처음 배우는 판과 같은 조건)
func skill_shelves() -> int:
	return 0


func skill_slots() -> int:
	return 0


func _ready() -> void:
	super()
	var menu_timer := Timer.new()
	menu_timer.process_mode = Node.PROCESS_MODE_ALWAYS
	menu_timer.wait_time = 0.1
	menu_timer.timeout.connect(_menu_watch)
	add_child(menu_timer)
	menu_timer.start()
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
	_create_tutorial_items()
	_start_guide()


func _create_tutorial_items() -> void:
	tutorial_items.clear()
	for i in TUTORIAL_IDS.size():
		var pos := Vector2(440 + i * 40, ITEM_SPOT_Y)  # 첫 선반(가운데) 왼쪽 아래, 시작 위치와 겹치지 않게
		tutorial_items.append(add_item(load("res://data/items/%s.tres" % TUTORIAL_IDS[i]), pos))
	# 주문서 한 장은 튜토리얼에서 반드시 나온다 (SCR-17). 5개 적재 수업에는 넣지 않고, 주우면 바로 발동한다
	add_item(load("res://data/items/scroll.tres"), Vector2(440 + TUTORIAL_IDS.size() * 40, ITEM_SPOT_Y))


## 튜토리얼 마을 판매 고정 세트: 물약 3 · 무기 2 · 방어구 2 (보관 최소치 물약 2 · 무기 1 · 방어구 1 → 판매 목록 각 1개)
const VILLAGE_SET := ["potion_hp", "potion_hp", "potion_hp", "sword", "dagger", "helmet", "helmet"]


## 마을 판매가 열리기 직전 (DungeonUi 가 부른다): 아이템을 모두 지우고 고정 세트를 선반에 넣는다
func prepare_village() -> void:
	for id in ItemManager.items.keys():
		var it: ItemInstance = ItemManager.items[id]
		var shelf := shelf_of(it)
		if shelf != null:
			shelf.remove(it)
		if views.has(id):
			views[id].queue_free()
			views.erase(id)
	ItemManager.items.clear()
	ItemManager.carried_ids.clear()
	DungeonManager.delivery.items.clear()
	for kind in VILLAGE_SET:
		_store_new(kind)
	_refresh()


## 튜토리얼 마을 판매 시간 (DungeonUi 가 마을 방문을 시작할 때 사용)
func sell_override() -> Dictionary:
	return {"time_limit": TUTORIAL_TIME}


func on_take_out_done() -> void:
	take_out_count += 1


# ---------- 단계 ----------

func _build_guide() -> void:
	_guide = CanvasLayer.new()
	_guide.layer = 6
	add_child(_guide)
	var panel := PanelContainer.new()
	panel.position = Vector2(236, 596)  # 맵 아래쪽, 안내 고양이 (왼쪽 아래) 오른쪽. 오른쪽의 선반 · 포탈 창을 가리지 않게
	panel.custom_minimum_size = Vector2(590, 0)  # 오른쪽 선반 · 포탈 창 (x 840 ~) 앞에서 끝난다
	# 말풍선: 둥근 밝은 상자 + 캐릭터 쪽을 가리키는 꼬리
	var bubble := StyleBoxFlat.new()
	bubble.bg_color = Color(1.0, 0.98, 0.93, 0.96)
	bubble.border_color = Color(0.45, 0.32, 0.55)
	bubble.set_border_width_all(3)
	bubble.set_corner_radius_all(14)
	bubble.content_margin_left = 16
	bubble.content_margin_right = 16
	bubble.content_margin_top = 10
	bubble.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", bubble)
	# 꼬리는 말풍선 왼쪽 윗부분에 붙어 캐릭터 쪽 (왼쪽) 을 가리킨다
	var tail := Polygon2D.new()
	tail.name = "guide-bubble-tail"
	tail.color = Color(0.45, 0.32, 0.55)
	panel.add_child(tail)
	var tail_fill := Polygon2D.new()
	tail_fill.color = Color(1.0, 0.98, 0.93)
	panel.add_child(tail_fill)
	var place_tail := func() -> void:
		tail.polygon = PackedVector2Array([Vector2(0, 12), Vector2(-20, 20), Vector2(0, 28)])
		tail_fill.polygon = PackedVector2Array([Vector2(2, 15), Vector2(-14, 20), Vector2(2, 25)])
	panel.resized.connect(place_tail)
	_guide_panel = panel
	_guide_tails = [tail, tail_fill]
	# 문구가 길어 줄이 늘어나도 아래가 잘리지 않게 화면 아래 (여백 6) 에 맞춰 위로 자란다 (가운데 페이지는 제외)
	panel.resized.connect(func() -> void:
		if not _guide_centered:
			panel.position.y = minf(596.0, 714.0 - panel.size.y))
	place_tail.call()
	_guide.add_child(panel)
	# 안내 캐릭터: 대화창 왼쪽에서 설명해 주는 느낌 (화면 밖으로 나가지 않도록 아래쪽에 맞춘다)
	var guide_img := TextureRect.new()
	guide_img.name = "guide-character"
	guide_img.texture = load("res://art/cat_guide/guide.png")
	guide_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	guide_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	guide_img.position = Vector2(16, 464)
	guide_img.flip_h = true  # 오른쪽 (말풍선) 을 본다
	guide_img.size = Vector2(200, 256)
	guide_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_guide.add_child(guide_img)
	var box := VBoxContainer.new()
	panel.add_child(box)
	_guide_label = RichTextLabel.new()
	_guide_label.bbcode_enabled = true
	_guide_label.fit_content = true
	_guide_label.custom_minimum_size = Vector2(570, 0)
	_guide_label.add_theme_color_override("default_color", Color(0.18, 0.13, 0.22))
	box.add_child(_guide_label)
	_guide_button = Button.new()
	_guide_button.text = "다음"
	_guide_button.visible = false
	_guide_button.pressed.connect(_on_guide_next)
	box.add_child(_guide_button)
	_guide.visible = false


func _start_guide() -> void:
	_steps = _build_steps()
	_step = 0
	_guide_running = true
	_guide.visible = true
	_tlog("START steps=%d" % _steps.size())
	_show_step()


func _build_steps() -> Array:
	var s := []
	# 안내 문구는 말풍선 2~3줄 안에 들어가게 짧게 쓴다. 모험하면서 알 수 있는 내용은 넣지 않는다
	# 1. 아이템 적재
	s.append({"text": "[b]1. 아이템 적재[/b] 반짝이는 아이템 쪽으로 [b]WASD[/b] 로 걸어가 볼까냥? (튜토리얼에서는 임시로 10개까지 들 수 있다냥)", "check": func() -> bool: return _near_any_item()})
	s.append({"text": "[b]1. 아이템 적재[/b] 아이템 앞에서 [b]Space[/b] 를 누르면 주워서 보자기에 들어간다냥!", "check": func() -> bool: return not ItemManager.carried_ids.is_empty()})
	s.append({"text": "[b]1. 아이템 적재[/b] 잘했다냥! 이제 선반 [b]앞[/b] 으로 가 보자옹.", "check": func() -> bool: return _near_shelf0()})
	s.append({"text": "[b]1. 아이템 적재[/b] 선반 바로 앞에 서서 [b]E[/b] 를 누르면 선반 창이 열린다옹! (왼쪽 위는 보자기, 오른쪽은 선반)", "check": func() -> bool: return _ui != null and room_panel_visible()})
	# 1-b. 선반 창에서 보자기 아이템을 마우스로 끌어 선반 칸에 넣기
	s.append({"text": "[b]1. 아이템 적재[/b] 보자기의 아이템을 [b]마우스로 끌어[/b] 선반의 빈 칸 (단) 에 놓으면 들어간다냥!", "check": func() -> bool: return _stored_count() >= 1})
	# 1-c. 창은 E 로 닫는다. 선반 창이 열린 동안엔 움직일 수 없다
	s.append({"text": "[b]1. 아이템 적재[/b] 잘 넣었다냥! 선반 창이 열려 있는 동안엔 움직일 수 없다옹. [b]E[/b] 를 눌러 창을 닫아 보자냥.", "check": func() -> bool: return _stored_count() >= 1 and not room_panel_visible()})
	s.append({"text": "[b]1. 아이템 적재[/b] 나머지도 같은 방법으로 넣어 보자냥.\n[b]Space[/b] 줍기 → 선반 앞에서 [b]E[/b] → 보자기에서 선반 칸으로 끌어 놓기. 한 칸에 6개까지 들어간다옹.", "check": func() -> bool: return _all_stored()})
	# 1-d. 여러 개 한 번에 꺼내기: Ctrl + 클릭으로 고르고 보자기로 끈다
	s.append({"text": "[b]1. 여러 개 꺼내기[/b] [b]E[/b] 로 선반 창을 열고, [b]Ctrl + 클릭[/b] 으로 꺼낼 아이템을 두 개 이상 고른 뒤\n고른 것 하나를 [b]보자기로 끌어[/b] 오면 한 번에 꺼낸다옹!", "check": func() -> bool: return ItemManager.carried_ids.size() >= 2})
	s.append({"text": "[b]1. 여러 개 꺼내기[/b] 잘했다옹! 보자기의 아이템을 다시 선반 칸으로 끌어 넣어 보자냥. (창이 닫혔다면 선반 앞에서 [b]E[/b])", "check": func() -> bool: return ItemManager.carried_ids.is_empty()})
	# 2. 아이템 드랍
	s.append({"text": "[b]2. 아이템 드랍[/b] 바닥의 [b]도끼[/b] 를 [b]Space[/b] 로 주운 다음, 선반에서 떨어진 곳에서 [b]E[/b] 로 보자기 창을 열고\n도끼를 [b]맵으로 끌어[/b] 놓으면 발 아래에 내려놓는다옹.", "enter": func() -> void: _spawn_floor_item(), "check": func() -> bool: return _dropped_on_floor()})
	# 3. 긴급 퀘스트 (아이템 꺼내서 전달)
	s.append({"text": "[b]3. 긴급 퀘스트[/b] 오른쪽 위에 [b]긴급 요청[/b] 이 떴다냥!\n선반 앞에서 [b]E[/b] 로 선반 창을 열고 [b]회복약[/b] 을 [b]보자기로 끌어[/b] 꺼내 보자옹.", "enter": func() -> void: _ensure_on_shelf("potion_hp"); _spawn_potion_quest(), "check": func() -> bool: return _carrying("potion_hp")})
	s.append({"text": "[b]3. 긴급 퀘스트[/b] 회복약을 든 채로 [b]보라색 포탈[/b] (전달 영역) 위에 서서 [b]E[/b] 를 누르고, 회복약을 [b]포탈로 끌어[/b] 넣으면 전달된다냥.\n요청에 없는 물건은 포탈이 퉤 뱉어낸다옹!", "zone": true, "check": func() -> bool: return _quest_done()})
	# 4. 증강 선택
	s.append({"text": "[b]4. 증강 제안[/b] 던전이 끝나면 증강 제안이 나온다냥! 지금은 연습으로 보여 준다옹. [b]←→[/b] 로 카드를 고르고 [b]Enter[/b] 로 사 보자옹.\n(고르지 않고 [b]Esc[/b] 로 넘기면 그 증강은 다시 못 본다냥. [b]R[/b] 은 카드를 새로 뽑는 키다냥)", "enter": func() -> void: _grant_sp(20); _tut_open_offer(), "check": func() -> bool: return _tut_offer_done})
	# 5. 수면
	s.append({"text": "[b]5. 수면[/b] 용사님이 잠들었다냥. 쿨쿨~ 잠든 동안에도 정리할 수 있다옹! 보자기의 아이템을 [b]E[/b] 창에서 맵으로 끌어 바닥에 놓고, 바닥의 아이템을 선반에 넣어 정리해 보자냥.", "enter": func() -> void: _start_sleep(), "check": func() -> bool: return _ui != null and _ui._village_active})
	# 6. 마을 판매: 고정 세트 (prepare_village) 에서 판매 목록은 물약 1 · 무기 1 · 방어구 1
	s.append({"text": "[b]6. 마을 판매[/b] 용사가 마을에 왔다냥! 오른쪽 위 [b]판매 목록[/b] 에 있는 물건을 선반 창에서 꺼내,\n[b]포탈[/b] 위에서 [b]E[/b] 창을 열고 포탈로 끌어 넣으면 팔린다옹. 목록에 없는 물건은 포탈이 뱉어낸다냥!", "zone": true, "check": func() -> bool: return _sell_ok})
	s.append({"text": "[b]쓰러짐[/b] 긴급 요청에 실패하면 용사가 쓰러져서 선반 물건이 바닥에 떨어진다냥!\n떨어진 물건을 주워서 다시 선반에 넣어 보자옹.", "enter": func() -> void: _end_tutorial_village(); _collapse_demo(), "check": func() -> bool: return _collapse_done()})
	s.append({"info": true, "text": "[b]바닥 게임오버[/b] 정리하지 않은 물건이 바닥에 너무 많이 쌓이면 게임오버다냥.\n틈틈이 선반에 넣어 바닥을 비워 두자옹. (튜토리얼은 연습이라 게임오버가 안 된다옹)"})
	s.append({"text": "[b]메뉴[/b] [b]ESC[/b] 를 누르면 메뉴가 열린다냥. 한 번 더 [b]ESC[/b] 를 눌러 닫아 보자옹.", "enter": func() -> void: _menu_seen = false, "menu_watch": true, "check": func() -> bool: return false})
	s.append({"info": true, "text": "[b]던전 흐름[/b] 전투가 끝날 때마다 물건이 들어온다냥. 바닥에 쌓이기 전에 선반에 정리해 보자옹!"})
	s.append({"info": true, "text": "[b]던전 흐름[/b] 던전이 끝나면 수면 → 마을 판매 순서로 진행된다냥.\n나머지는 모험하면서 알아보자옹."})
	s.append({"info": true, "text": "[b]튜토리얼 완료![/b] 정말 잘했다냥! 메인 메뉴에서 [b]새 게임[/b] 을 눌러 시작해 보자옹."})
	return s


## 선반 모드 창이 열려 있는지 (튜토리얼 단계 확인용)
func room_panel_visible() -> bool:
	return inventory_open() and inventory.mode == InventoryMode.Mode.SHELF


func room_shelves() -> int:
	return shelves.size()


func _process(delta: float) -> void:
	super(delta)
	_freeze_timers()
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
	var step: Dictionary = _steps[_step]
	_tlog("SHOW step=%d  %s | info=%s has_check=%s has_enter=%s | %s" % [_step, _short(step), str(step.get("info", false)), str(step.has("check")), str(step.has("enter")), _state()])
	if step.has("enter") and not step.get("entered", false):
		step["entered"] = true
		_tlog("ENTER step=%d run" % _step)
		step["enter"].call()
	_guide_label.text = step["text"]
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
		t.visible = not on
	if on:
		_center_guide_panel.call_deferred()
	else:
		_guide_panel.position = Vector2(236, 596)


func _center_guide_panel() -> void:
	if _guide_centered:
		_guide_panel.position = Vector2((1280.0 - _guide_panel.size.x) / 2.0, (720.0 - _guide_panel.size.y) / 2.0)


func _on_guide_next() -> void:
	_tlog("NEXT button pressed at step=%d" % _step)
	_step += 1
	_show_step()


# ----- 단계별 동작 -----

## 튜토리얼 긴급 퀘스트: 항상 회복약 1개
func _spawn_potion_quest() -> void:
	_quest_kind = "potion_hp"
	DungeonManager.spawn_quest_now({"quantity": 1, "line_max": 1, "time_limit": TUTORIAL_TIME, "sp": 2, "fixed_lines": [{"item_kind": "potion_hp", "required": 1}]})


## 튜토리얼 지원: 선반에 kind 아이템이 없으면 (이미 꺼냈거나 빠진 경우) 새로 만들어 선반에 넣는다
## 손에 들고 있거나 선반에 있으면 아무것도 하지 않는다. 칸이 없으면 바닥에 둔다
func _ensure_on_shelf(kind: String) -> void:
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
		item = add_item(load("res://data/items/%s.tres" % kind), shelves[0].position + Vector2(0, 60))
	if not ItemManager.try_pick_up(item, item.world_position):
		return
	for s in shelves:
		for slot in s.state.slot_count:
			if ItemManager.place_carried(item.instance_id, s.state, slot)["ok"]:
				_refresh()
				return


## 튜토리얼 마을 판매용: 같은 종류를 하나 더 선반에 넣는다 (보관 최소치 1개를 남기고 나머지를 팔 수 있게)
func _store_new(kind: String) -> void:
	var item := add_item(load("res://data/items/%s.tres" % kind), shelves[0].position + Vector2(0, 60))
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


var _menu_seen := false


## 메뉴가 열리면 게임이 멈추므로 (이 노드의 _process 도 멈춘다) 멈춰도 도는 타이머로 메뉴 단계를 확인한다
func _menu_watch() -> void:
	if not _guide_running or _step >= _steps.size() or not _steps[_step].get("menu_watch", false):
		return
	if _menu_done():
		_step += 1
		_show_step()


## ESC 메뉴를 열었다가 닫았는지
func _menu_done() -> bool:
	var pm = find_child("PauseMenu", true, false)
	if pm == null:
		return true
	var open: bool = pm.get("_overlay") != null and pm.get("_overlay").visible
	if open:
		_menu_seen = true
	return _menu_seen and not open


## 튜토리얼: 긴급 요청 · 마을 판매 시간을 99초에 묶어 둔다
func _freeze_timers() -> void:
	var q = DungeonManager.quests.quest
	if _collapse_quest:
		# 쓰러짐 연습 요청: 던전 흐름이 요청 시간을 돌리지 않는 때라도 여기서 3초를 흘려 실패시킨다
		if DungeonManager.quests.is_active() and not DungeonManager.flow.is_ticking_quests():
			DungeonManager._handle(DungeonManager.quests.tick(get_process_delta_time()))
	elif q != null and DungeonManager.quests.is_active():
		q.remaining = TUTORIAL_TIME
	if _ui != null and _ui.village != null and _ui.village.state == VillageFlow.State.SELL:
		_ui.village.time_left = TUTORIAL_TIME


## 판매 연습이 끝나면 마을 판매를 닫는다 (시간이 줄지 않으므로 직접 끝낸다)
func _end_tutorial_village() -> void:
	if _ui != null and _ui.village != null and _ui.village.state == VillageFlow.State.SELL:
		_ui.village.finish_now()


## 튜토리얼 4단계: 던전 끝 증강 제안을 연다. 고르거나 넘기면 다음 단계로 간다
var _tut_offer_done := false


func _tut_open_offer() -> void:
	var growth = find_child("GrowthUi", true, false)
	if growth == null:
		_tut_offer_done = true
		return
	growth.open_run_end(func() -> void: _tut_offer_done = true)
	# 연습이므로 제안된 카드는 무엇이든 살 수 있게 SP 를 채워 준다 (에픽 가방 확장 44 SP 등에 막히지 않게)
	var need := 0
	for o in EconomyManager.offers:
		need = maxi(need, EconomyManager.price_of(o))
	if EconomyManager.run_sp < need:
		_grant_sp(need - EconomyManager.run_sp)
		growth._rebuild()


func _grant_sp(n: int) -> void:
	EconomyManager.add_run_sp(n)

func _spawn_floor_item() -> void:
	_floor_item = add_item(load("res://data/items/axe.tres"), Vector2(500, 410))


var _floor_carried := false
## 선반 닫기 단계: 패널이 열렸다가 닫혔는지
var _was_open := false


## 바닥 아이템을 들었다가 (Z) 내려놓았는지
func _dropped_on_floor() -> bool:
	if _floor_item == null:
		return false
	if ItemManager.carried_ids.has(_floor_item.instance_id):
		_floor_carried = true
	return _floor_carried and _floor_item.state == ItemInstance.State.INCOMING and ItemManager.carried_ids.is_empty()


func _start_sleep() -> void:
	DungeonManager.flow.begin_sleep()
	DungeonManager.flow.sleep_left = 6.0


func _on_tutorial_sell(r: Dictionary) -> void:
	if r.get("result") == "done" and _ui.village != null and _ui.village.sell_list.is_empty():
		_sell_ok = true


## 판매 목록을 다 비우지 못하고 마을 방문이 끝나면 잠들지 않고 마을 판매를 다시 연다 (튜토리얼에서는 수면을 한 번만 한다)
func _on_tutorial_village_done() -> void:
	if not _sell_ok and not completed:
		_ui.tutorial_reopen_village()


## B3: 긴급 요청 (회복약) 이 시간 안에 실패하면 같은 요청을 다시 낸다
func _exit_tree() -> void:
	DungeonManager.no_failures = false



func _on_quest_result(r: Dictionary) -> void:
	if _collapse_quest:
		# 쓰러짐 연습 요청이 끝났다 (실패하면 DungeonManager 가 이미 쓰러짐을 보냈다). 다시 실패 없는 튜토리얼로
		_collapse_quest = false
		DungeonManager.no_failures = true
		_collapse_fired = true
		if r.get("result") != "failed":
			DungeonManager.hero_collapsed.emit(1)  # 3초 안에 채워 버린 경우에도 연습은 보여 준다
		return
	if r.get("result") == "failed" and _quest_kind == "potion_hp" and not completed and not _quest_done() and DungeonManager.flow.state != DungeonFlow.State.GAME_OVER:
		_spawn_potion_quest.call_deferred()


func _finish_tutorial() -> void:
	if completed:
		return
	_guide_button.visible = false
	_guide_running = false
	completed = true
	SaveService.mark_tutorial_done()
	if auto_return:
		show_message_centered("튜토리얼 완료! 메인 메뉴로 돌아갑니다")
		# 멈춘 트리에서도 시간이 가도록 (process_always) 하고, 메인 메뉴로 가기 전에 멈춤을 푼다
		get_tree().create_timer(2.5, true).timeout.connect(func() -> void:
			get_tree().paused = false
			get_tree().change_scene_to_file(MENU_SCENE))


func _near_any_item() -> bool:
	for it in tutorial_items:
		if it.state == ItemInstance.State.INCOMING and player.position.distance_to(it.world_position) <= StorageService.pickup_range():
			return true
	return false


func _near_shelf0() -> bool:
	return StorageService.near_rect(player.position, shelves[0].bounds())


## 튜토리얼 쓰러짐 연습: 선반에 아이템이 충분히 있으면 쓰러짐 신호를 보내 절반을 바닥에 떨어뜨린다
var _collapse_fired := false


## 쓰러짐 연습용 1초 긴급 요청이 진행 중인지 (이 요청만 시간이 흐르고 실패가 쓰러짐으로 이어진다)
var _collapse_quest := false


## 3초짜리 긴급 요청 (회복약 1개) 을 내서 일부러 실패시킨다 (1초는 너무 짧아 떳다가 바로 사라져 보였다) → 진짜 쓰러짐 처리로 선반 아이템이 날아간다
func _collapse_demo() -> void:
	_ensure_on_shelf("potion_hp")
	_store_new("potion_hp")
	_store_new("bread")
	_quest_kind = "collapse"
	_collapse_quest = true
	DungeonManager.no_failures = false  # 이 요청의 실패만 쓰러짐으로 이어진다 (3초 동안만, 끝나면 다시 true)
	DungeonManager.spawn_quest_now({"quantity": 1, "line_max": 1, "time_limit": 3.0, "sp": 0, "fixed_lines": [{"item_kind": "potion_hp", "required": 1}]})


## 쓰러짐 연습 완료: 연습을 시작했고, 바닥에 떨어진 아이템을 모두 다시 넣었다
func _collapse_done() -> bool:
	return _collapse_fired and DungeonManager.floor_count() == 0


func _stored_count() -> int:
	var n := 0
	for it in tutorial_items:
		if it.state == ItemInstance.State.STORED:
			n += 1
	return n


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
