# 튜토리얼 (7단계): 메인 메뉴의 "튜토리얼" 에서만 실행. 끝나면 완료 표시 후 메인 메뉴로 돌아간다
extends StorageRoom

const TUTORIAL_IDS := ["potion_hp", "scroll", "sword", "dagger", "helmet"]
const ITEM_SPOT_Y := 280.0
const TUTORIAL_BAG := 10
const MENU_SCENE := "res://scenes/main_menu.tscn"

## 실행 중에는 true. 테스트에서는 false 로 두어 씬 전환을 막는다
var auto_return := true
var tutorial_items: Array[ItemInstance] = []
var completed := false
var take_out_count := 0

var _ui: DungeonUi
var _guide: CanvasLayer
var _guide_label: RichTextLabel
var _guide_button: Button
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


## 튜토리얼 마을 퀘스트의 판매 목록: 검 1개 (DungeonUi 가 마을 방문을 시작할 때 사용)
func sell_override() -> Dictionary:
	return {"time_limit": 120.0}


func on_take_out_done() -> void:
	take_out_count += 1


# ---------- 단계 ----------

func _build_guide() -> void:
	_guide = CanvasLayer.new()
	_guide.layer = 6
	add_child(_guide)
	var panel := PanelContainer.new()
	panel.position = Vector2(290, 596)  # 방 테두리(y 590) 아래로 내려서 겹치지 않게
	panel.custom_minimum_size = Vector2(700, 0)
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
	# 꼬리는 말풍선 오른쪽 윗부분에 붙어 캐릭터 쪽(오른쪽)을 가리킨다. 말풍선 크기가 바뀌면 따라 옮긴다
	var tail := Polygon2D.new()
	tail.name = "guide-bubble-tail"
	tail.color = Color(0.45, 0.32, 0.55)
	panel.add_child(tail)
	var tail_fill := Polygon2D.new()
	tail_fill.color = Color(1.0, 0.98, 0.93)
	panel.add_child(tail_fill)
	var place_tail := func() -> void:
		var w := panel.size.x
		tail.polygon = PackedVector2Array([Vector2(w, 12), Vector2(w + 20, 20), Vector2(w, 28)])
		tail_fill.polygon = PackedVector2Array([Vector2(w - 2, 15), Vector2(w + 14, 20), Vector2(w - 2, 25)])
	panel.resized.connect(place_tail)
	place_tail.call()
	_guide.add_child(panel)
	# 안내 캐릭터: 대화창 왼쪽에서 설명해 주는 느낌 (화면 밖으로 나가지 않도록 아래쪽에 맞춘다)
	var guide_img := TextureRect.new()
	guide_img.name = "guide-character"
	guide_img.texture = load("res://art/guide/guide_character.png")
	guide_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	guide_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	guide_img.position = Vector2(1010, 500)
	guide_img.size = Vector2(220, 221)
	guide_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_guide.add_child(guide_img)
	var box := VBoxContainer.new()
	panel.add_child(box)
	_guide_label = RichTextLabel.new()
	_guide_label.bbcode_enabled = true
	_guide_label.fit_content = true
	_guide_label.custom_minimum_size = Vector2(680, 0)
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
	# 1. 아이템 적재
	s.append({"text": "[b]1. 아이템 적재[/b] 반짝이는 아이템 쪽으로 살금살금 다가가 볼까요? [b]방향키[/b] 로 움직여 볼까요~", "check": func() -> bool: return _near_any_item()})
	s.append({"text": "[b]1. 아이템 적재[/b] 좋아요! [b]X[/b] 키를 눌러서 아이템을 주워 볼까요?", "check": func() -> bool: return not ItemManager.carried_ids.is_empty()})
	s.append({"text": "[b]1. 아이템 적재[/b] 잘했어요! 이제 저기 선반 [b]앞[/b] 으로 가 볼까요?", "check": func() -> bool: return _near_shelf0()})
	s.append({"text": "[b]1. 아이템 적재[/b] 선반 앞에 도착했어요~ [b]E[/b] 키를 누르면 선반이 열려요!", "check": func() -> bool: return _ui != null and room_panel_visible()})
	# 1-b. 선반이 열린 채로 1 키로 넣기
	s.append({"text": "[b]1. 아이템 적재[/b] 선반이 열렸어요! [b]1[/b] 키를 누르면 들고 있는 아이템이 1번 칸에 쏙 들어가요~", "check": func() -> bool: return _stored_count() >= 1})
	# 1-c. 선반 닫기: E 로 닫아야 이동이 풀린다
	s.append({"text": "[b]1. 아이템 적재[/b] 잘 넣었어요! 이제 [b]E[/b] 를 눌러 선반을 닫아 주세요. 선반이 열려 있는 동안에는 이동이 잠겨요.", "enter": func() -> void:
		_was_open = room_panel_visible()
		shelf_closed_by_key = false, "check": func() -> bool:
		if room_panel_visible():
			_was_open = true
			return false
		return _was_open and shelf_closed_by_key})
	s.append({"text": "[b]1. 아이템 적재[/b] 나머지도 같은 방법으로 넣어 봐요~ (집고 → 선반 앞 → E → 1·2·3 키) 손에는 [b]2개[/b] 까지 들 수 있고, 칸이 가득 차면 다른 칸 번호를 눌러 보세요!", "check": func() -> bool: return _all_stored()})
	# 1-d. 여러 개 한 번에 꺼내기: Space 로 표시하고 X 로 꺼낸다
	s.append({"text": "[b]1. 여러 개 꺼내기[/b] 선반을 [b]E[/b] 로 열고, 꺼낼 아이템에 [b]Space[/b] 를 눌러 [b]✔[/b] 표시를 해 보세요. 두 개 이상 표시한 뒤 [b]X[/b] 를 누르면 한 번에 꺼내져요!", "check": func() -> bool: return ItemManager.carried_ids.size() >= 2})
	s.append({"text": "[b]1. 여러 개 꺼내기[/b] 잘했어요! 이제 손에 든 아이템을 [b]1[/b] · [b]2[/b] 키로 다시 넣어 주세요. 선반이 닫혔다면 [b]E[/b] 로 다시 열어 주세요.", "check": func() -> bool: return ItemManager.carried_ids.is_empty()})
	# 2. 아이템 드랍
	s.append({"text": "[b]2. 아이템 드랍[/b] 바닥에 떨어진 아이템 쪽으로 가서 [b]X[/b] 로 주워 볼까요? 그다음 선반에서 조금 떨어진 곳에서 [b]Z[/b] 를 누르면 내려놓을 수 있어요~", "enter": func() -> void: _spawn_floor_item(), "check": func() -> bool: return _dropped_on_floor()})
	# 3. 긴급 퀘스트 (아이템 꺼내서 전달)
	s.append({"text": "[b]3. 긴급 퀘스트[/b] 큰일이에요! 왼쪽 아래에 [b]긴급 요청 (회복약 1개)[/b] 이 떴어요. 선반을 열고 [b]회복약[/b] 이 든 칸을 ↑↓ 로, 아이템을 ←→ 로 고른 뒤 [b]X[/b] 로 꺼내 주세요!", "enter": func() -> void: _ensure_on_shelf("potion_hp"); _spawn_potion_quest(), "check": func() -> bool: return _carrying("potion_hp")})
	s.append({"text": "[b]3. 긴급 퀘스트[/b] 회복약을 들고 [b]전달 영역[/b] (오른쪽 아래 파란 칸) 앞에서 [b]Z[/b] 를 눌러 주세요.", "check": func() -> bool: return _quest_done()})
	# 4. 증강 선택
	s.append({"text": "[b]4. 증강 상점[/b] 포인트(SP)가 모였어요! [b]B[/b] 키로 증강 상점을 열고, [b]←→[/b] 로 카드를 고른 뒤 [b]Enter[/b] 로 증강을 하나 사 보세요. 구매하면 상점이 닫혀요. [b]R[/b] 은 후보를 다시 뽑는 리롤이에요 (SP 3).", "enter": func() -> void: _grant_sp(20), "check": func() -> bool: return EconomyManager.bought_count() >= 1})
	# 5. 수면
	s.append({"text": "[b]5. 수면[/b] 용사님이 잠이 들었어요. 쿨쿨~ (튜토리얼은 잠깐이에요). 수면 중에도 [b]B[/b] 로 증강 상점을 열 수 있어요.", "enter": func() -> void: _start_sleep(), "check": func() -> bool: return _ui != null and _ui._village_active})
	# 6. 마을 퀘스트
	s.append({"text": "[b]6. 마을 판매[/b] 용사가 마을에 도착했어요! 제한 시간 안에 아이템을 [b]전달 영역[/b] 에 [b]Z[/b] 로 넣으면 바로 팔려요. 검이나 투구를 넣어 보세요. 판매한 아이템 5개마다 SP 1을 받아요.\n\n[b]남는 최소 수량 (분류별)[/b]: 물약 2개 · 무기 1개 · 방어구 1개. 긴급 요청에 필요해서 남겨 둬요. 나머지는 모두 팔 수 있어요.", "enter": func() -> void: _ensure_on_shelf("sword"); _ensure_on_shelf("helmet"); _store_new("sword"); _store_new("helmet"), "check": func() -> bool: return _sell_ok or (_ui != null and _ui.village != null and _ui.village.sold >= 1)})
	s.append({"text": "[b]6. 전달 영역[/b] 전달 영역에 넣은 물건은 여기 보여요. 전달 영역 앞에서 [b]X[/b] 를 누르면 다시 집을 수 있어요. 방금 넣은 물건을 다시 집어 보세요!", "enter": func() -> void: _ensure_zone_item(), "check": func() -> bool: return _zone_item != null and ItemManager.carried_ids.has(_zone_item.instance_id)})
	s.append({"text": "[b]쓰러짐[/b] 긴급 요청에 실패하면 용사가 쓰러져요! 선반 아이템 절반이 바닥에 떨어졌어요. 바닥의 아이템을 주워서 다시 선반에 넣어 주세요 (E 로 열고 1~6 키).", "enter": func() -> void: _collapse_demo(), "check": func() -> bool: return _collapse_done()})
	s.append({"info": true, "text": "[b]바닥 게임오버[/b] 위쪽 [b]바닥 N/M[/b] 은 바닥에 정리되지 않은 아이템 수예요. 쓰러져서 떨어진 물건이 쌓여 M개를 넘으면 게임오버예요. 튜토리얼에서는 연습이라 게임오버가 나지 않아요. 증강과 스킬로 M을 늘릴 수 있어요!"})
	s.append({"text": "[b]메뉴[/b] [b]ESC[/b] 를 눌러 메뉴를 열고, 한 번 더 [b]ESC[/b] 로 닫아 보세요. 메뉴에서 게임을 멈추고 조작 안내도 볼 수 있어요.", "enter": func() -> void: _menu_seen = false, "menu_watch": true, "check": func() -> bool: return false})
	s.append({"info": true, "text": "[b]던전 흐름[/b] 던전은 전투 3~5회로 이루어져요. 전투가 끝날 때마다 아이템이 들어오니까, 바닥에 쌓이기 전에 선반에 정리해 주세요! 전투를 끝내면 SP 1, 던전을 끝내면 SP 3 을 받아요. 던전이 끝나면 [b]수면[/b] → [b]마을 방문[/b] 순서로 진행돼요."})
	s.append({"info": true, "text": "[b]쓰러짐과 게임오버[/b] 긴급 요청을 시간 안에 못 채우면 용사가 쓰러지고, 선반 아이템 절반이 바닥에 떨어져요. 쓰러져도 게임오버는 아니에요! 바닥에 정리되지 않은 아이템이 [b]40개[/b] 쌓이면 게임오버예요."})
	s.append({"info": true, "text": "[b]마을 방문과 무게[/b] 마을에서는 용사에게 판 물건 5개마다 SP 1을 받아요. 시간이 끝나면 남은 물건은 맵으로 돌아가요. 증강은 SP 로 상점에서 사요. 선반 칸 하나는 무게 [b]12[/b] 까지만 들어가니까, 넘치면 다른 칸을 써 주세요!"})
	s.append({"info": true, "text": "[b]메뉴[/b] [b]P[/b] 나 [b]ESC[/b] 는 메뉴예요. 메뉴에서 게임을 멈추고, 설정과 조작 안내도 볼 수 있어요~"})
	s.append({"info": true, "text": "[b]스킬과 환생[/b] 판에서 모은 스킬 포인트는 판이 끝나거나 메뉴의 환생에서 쌓여요. 메인 메뉴의 스킬에서 찍으면 계속 남아요. 던전 2 에 도달하면 환생할 수 있어요."})
	s.append({"info": true, "text": "[b]조작 요약[/b] 이동 방향키 · 줍기 X · 선반 열기 E (열면 이동이 잠겨요, 꺼내면 자동으로 닫혀요) · 칸 고르기 ↑↓ · 아이템 고르기 ←→ · 표시 Space · 꺼내기 X (표시한 것 전부) · 칸에 넣기 1~6 · 내려놓기 Z · 증강 상점 B (R 리롤) · 메뉴 P 또는 ESC. 대시 (Shift) 와 같은 아이템 찾기 (Q) 는 메인 메뉴에서 스킬을 찍어야 쓸 수 있어요. 헷갈리면 언제든 다시 봐 주세요!"})
	s.append({"info": true, "text": "[b]튜토리얼 완료![/b] 정말 잘했어요! 이제 메인 메뉴에서 [b]새 게임[/b] 을 눌러 시작해 봐요. 시작 버튼을 누르면 메인 메뉴로 돌아가요~"})
	return s


func room_panel_visible() -> bool:
	return shelf_panel.visible


func room_shelves() -> int:
	return shelves.size()


func _process(delta: float) -> void:
	super(delta)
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
	_guide_button.visible = step.get("info", false)
	if _guide_button.visible:
		_guide_button.call_deferred("grab_focus")
	_guide_button.text = "시작" if _step == _steps.size() - 1 else "다음"


func _on_guide_next() -> void:
	_tlog("NEXT button pressed at step=%d" % _step)
	_step += 1
	_show_step()


# ----- 단계별 동작 -----

## 튜토리얼 긴급 퀘스트: 항상 회복약 1개
func _spawn_potion_quest() -> void:
	_quest_kind = "potion_hp"
	DungeonManager.spawn_quest_now({"quantity": 1, "line_max": 1, "time_limit": 120.0, "sp": 2, "fixed_lines": [{"item_kind": "potion_hp", "required": 1}]})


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


## 튜토리얼: 전달 영역에서 다시 집기 연습용 아이템을 플레이어 앞에 만들어 넣는다
var _zone_item: ItemInstance = null
var _menu_seen := false


func _ensure_zone_item() -> void:
	var it := add_item(load("res://data/items/potion_hp.tres"), player.position)
	if not ItemManager.try_pick_up(it, it.world_position):
		return
	_zone_item = it
	player.position = Vector2(305, 465)  # 전달 영역 안 (방 안)
	_ui._deliver_item(it.instance_id)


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
	if r.get("result") == "done" and int(r.get("sold", 0)) >= 1:
		_sell_ok = true


## 판매를 못 채우고 마을 방문이 끝나면 잠들지 않고 마을 판매를 다시 연다 (튜토리얼에서는 수면을 한 번만 한다)
func _on_tutorial_village_done() -> void:
	if not _sell_ok and not completed:
		_ui.tutorial_reopen_village()


## B3: 긴급 요청 (회복약) 이 시간 안에 실패하면 같은 요청을 다시 낸다
func _exit_tree() -> void:
	DungeonManager.no_failures = false



func _on_quest_result(r: Dictionary) -> void:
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
		show_message("튜토리얼 완료! 메인 메뉴로 돌아갑니다")
		get_tree().create_timer(2.5, false).timeout.connect(func() -> void: get_tree().change_scene_to_file(MENU_SCENE))


func _near_any_item() -> bool:
	for it in tutorial_items:
		if it.state == ItemInstance.State.INCOMING and player.position.distance_to(it.world_position) <= StorageService.PICKUP_RANGE:
			return true
	return false


func _near_shelf0() -> bool:
	return StorageService.near_rect(player.position, shelves[0].bounds())


## 튜토리얼 쓰러짐 연습: 선반에 아이템이 충분히 있으면 쓰러짐 신호를 보내 절반을 바닥에 떨어뜨린다
var _collapse_fired := false


func _collapse_demo() -> void:
	_ensure_on_shelf("potion_hp")
	_store_new("potion_hp")
	_store_new("scroll")
	_collapse_fired = true
	DungeonManager.hero_collapsed.emit(1)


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


## 지금 게임 상태 (paused, 선반 패널, 던전 상태, 들고 있는 수, 선반 수, 상점 열림)
func _state() -> String:
	var growth = find_child("GrowthUi", true, false)
	var shop_open: bool = growth != null and growth.get("_open") == true
	return "paused=%s panel=%s dungeon_state=%d carried=%d shelves=%d shop=%s village=%s" % [
		str(get_tree().paused), str(shelf_panel.visible if shelf_panel != null else false),
		DungeonManager.flow.state, ItemManager.carried_ids.size(), shelves.size(),
		str(shop_open), str(_ui._village_active if _ui != null else false)]
