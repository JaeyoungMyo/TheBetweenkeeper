# 던전 · 요청 화면 (U3 Step 15~16). 코드로 구성: 퀘스트 목록, 전달 선반, 전투 진행, 수면, 게임오버
class_name DungeonUi
extends CanvasLayer

## 전달 선반: 창고 방 오른쪽 아래 고정 위치 (U3-CG-1 = A). 플레이어가 가까이 가서 아이템을 넣는다
const DELIVERY_SHELF := Rect2(580, 470, 120, 120)  # 전달 영역: 방 안 가운데 아래 (가운데 x 640)
## 입고 아이템이 떨어지는 영역 (선반과 전달 선반을 피한 바닥)
## 긴급 요청 · 판매 오버레이의 왼쪽 x (오른쪽 끝 1248 에 맞춘 폭 184 + 여백 16)
const QUEST_OVERLAY_X := 1048.0
## 입고 · 쓰러짐 · 섞기로 아이템이 떨어지는 바닥 자리: 가운데 아래 전달 영역의 왼쪽과 오른쪽 (넓이 비례로 고른다)
const INTAKE_AREAS := [Rect2(60, 430, 490, 170), Rect2(730, 430, 490, 170)]


## 아이템이 떨어질 바닥 자리 하나 (INTAKE_AREAS 중 넓이 비례로 고른 사각형 안 무작위)
static func intake_spot() -> Vector2:
	var total := 0.0
	for r: Rect2 in INTAKE_AREAS:
		total += r.get_area()
	var pick := randf() * total
	for r: Rect2 in INTAKE_AREAS:
		pick -= r.get_area()
		if pick <= 0.0:
			return Vector2(randf_range(r.position.x, r.end.x), randf_range(r.position.y, r.end.y))
	var last: Rect2 = INTAKE_AREAS[-1]
	return Vector2(randf_range(last.position.x, last.end.x), randf_range(last.position.y, last.end.y))
## 전투 길이와 전투 사이 간격 (초기값, 연출 조정 대상)
const BATTLE_SEC := DungeonFlow.BATTLE_SECONDS
## 이번 전투 길이 (보스전은 더 길다, DungeonFlow.battle_seconds)
var _battle_len := BATTLE_SEC
const BATTLE_GAP_SEC := DungeonFlow.BATTLE_GAP_SECONDS

var room: StorageRoom
## 주문서 추첨용 (입고 때마다 쓴다)
var _magic_rng: RandomNumberGenerator = _make_rng()


static func _make_rng() -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.randomize()
	return r
var _quest_box: PanelContainer
var _quest_text: RichTextLabel
var _plain_box_style: StyleBoxFlat  # 실제 던전 요청 패널 배경 (튜토리얼 긴급 요청도 이것을 쓴다)
var _tut_skin: StyleBoxTexture  # 튜토리얼 요청 패널 skin
var _head_label: Label  # 패널 제목 (마을 판매 · 긴급 요청). 구분선 위
var _head_div: MarginContainer  # 제목 하단 1px 구분선
var _timer_label: Label  # 가운데 정렬 남은 시간 숫자 (안내 문구 없음)
var _village_end_btn: Button
var _progress: DungeonProgressBar
var _zone_glow: Panel
var _zone_glow_tw: Tween
## 튜토리얼이 전달 영역을 알려 줄 때: 영역을 열고 테두리를 깜빡인다
var _zone_guide := false
var _sleep: ColorRect
var _sleep_panel: PanelContainer
var _flash: ColorRect  # 긴급 요청 진행 중 은은한 붉은 깜빡임
var _delivery_success_count := 0  # TUT-PLAY-01-02 T04: 긴급 요청 성공 횟수 (전달로 성공한 경우 보자기 자동 닫힘 판정)
var _sale_complete_count := 0  # TUT-PLAY-01-QA-01-R01: 마을 판매 대상을 전부 판 횟수 (전체 전달 완료 시 보자기 자동 닫힘)
var _flash_t := 0.0
var _sleep_label: Label  # 정리 시간 숫자 (가운데 정렬)
var _sleep_title: Label  # 수면 제목 (구분선 위)
var _head_box: PanelContainer  # 제목 배경 (긴급 요청 적색 · 마을 판매 녹색)
var _sleep_head: PanelContainer  # 수면 제목 배경 (청색)
var _timer_gauge: ProgressBar  # 공통 시간 게이지 (긴급 요청 · 마을 판매), 숫자 아래
var _sleep_gauge: ProgressBar  # 수면 정리 시간 게이지
var _village_total := 1.0  # 마을 판매 시작 시 시간 (게이지 최대)
var _sleep_total := 1.0  # 수면 시작 시 시간 (게이지 최대)
var _sleep_was_visible := false
var _game_over: ColorRect
var _game_over_label: Label
var _battle_timer := 0.0
var _gap_timer := 0.0
var _running := false
var _shown_quest_text := ""
## TUT-UI-03-R01: 튜토리얼 요청 패널 전용 행 (아이콘 · 이름 · 수량 · 긴급 제목/시간/게이지). 튜토리얼 씬에서만 쓴다
var _tut_rows: VBoxContainer
var _tut_head: Label
var _tut_div: MarginContainer  # 긴급 요청 제목 하단 구분선
var _tut_timer: Label
var _tut_gauge: ProgressBar
var _tut_line_box: VBoxContainer
var _tut_sig := ""
var village: VillageFlow = null
## 튜토리얼 모드: 상점은 열리지만 다음 던전을 시작하지 않고 튜토리얼에 알린다
var tutorial_mode := false
const TUTORIAL_TITLE := "0. 첫 출근 (연습 던전)"
signal tutorial_sell_result(r: Dictionary)
signal tutorial_village_done()
var _village_active := false
var _village_close_timer := 0.0
var _village_pending := 0.0
## 전달 영역 가드: 마을 판매나 긴급 요청 중에만 열린다. 닫혀 있으면 들어갈 수 없고 아이템도 넣을 수 없다
var _zone_floor: TextureRect
const ZONE_OPEN_TEX := preload("res://art/floor/delivery_zone/open.png")
const ZONE_CLOSED_TEX := preload("res://art/floor/delivery_zone/closed.png")
var _guard_open := true


func _ready() -> void:
	layer = 2
	_build_flash()
	_build_zone()
	_build_hud()
	_build_sleep()
	_build_game_over()
	DungeonManager.intake_ready.connect(_on_intake)
	DungeonManager.quest_result.connect(_on_quest_result)
	DungeonManager.floor_overflow_reached.connect(_on_floor_overflow)
	DungeonManager.last_chance_started.connect(func(sec: float) -> void: _announce("최후의 야근! %d초 안에 바닥을 정리하고 선반에 넣으세요" % ceili(sec), Color(1, 0.8, 0.3)))
	DungeonManager.hero_collapsed.connect(_on_hero_collapsed)
	SaveService.save_failed.connect(func() -> void: room.show_message("저장에 실패했습니다 (저장 공간을 확인해 주세요)"))
	DungeonManager.village_visit_ready.connect(_on_village_visit)
	DungeonManager.run_cleared.connect(_on_run_cleared)
	DungeonManager.dungeon_completed.connect(_on_dungeon_completed)
	DungeonManager.delivery_changed.connect(_on_delivery_changed)
	DungeonManager.quest_started.connect(func() -> void: _announce("긴급 요청 발생!", Color(1, 0.85, 0.3)))
	DungeonManager.boss_started.connect(func() -> void: _announce("보스 등장!", Color(0.85, 0.35, 0.95)))
	DungeonManager.midboss_started.connect(func() -> void: _announce("중간 보스 등장!", Color(0.95, 0.45, 0.75)))
	DungeonManager.delivery_scattered.connect(_on_delivery_scattered)
	room.pickup_override = Callable(self, "_take_from_zone")
	room.zone_check = Callable(self, "_near_shelf")  # 전달구역 위에 서 있으면 E 창이 전달 모드로 열린다 (INV-11)
	room.zone_open_check = Callable(self, "zone_open")
	room.zone_click_rect = DELIVERY_SHELF  # 전달 영역 클릭 (마우스)
	room.keep_for_quest = Callable(self, "wants_for_quest")
	room.zone_deliver = Callable(self, "deliver_ids")
	room.express_deliver = Callable(self, "_express_deliver")
	room.zone_take_back = Callable(self, "take_back_ids")


## 튜토리얼 완료 후 던전 1 을 시작한다 (U3-CG-2 = A)
func start_run() -> void:
	EconomyManager.reset_run(true)
	_start_dungeon(1)


## 던전 시작: 시작 아이템 (던전 1 = 회복약 · 무기 · 방어구, 회복약 단계가 바뀌면 새 회복약) 을 먼저 던져 두고 첫 전투를 시작한다
func _start_dungeon(no: int) -> void:
	DungeonManager.start_dungeon(no)
	_running = true
	var kit: Array = DungeonFlow.start_drop(no)
	var count := DungeonFlow.start_drop_count(no)
	if count > 0:
		_on_intake(count, kit)  # 고정 아이템 다음 자리는 입고 풀에서 무작위 (던전 1 = 3 + 2)
	_begin_battle()


func _begin_battle() -> void:
	DungeonManager.start_battle()
	_battle_len = DungeonManager.flow.battle_seconds()
	_battle_timer = _battle_len


## 긴급 요청 중 화면 가장자리에서 은은하게 붉게 깜빡인다 (눈이 편하도록 약하게, 약 0.8초 주기)
func _build_flash() -> void:
	_flash = ColorRect.new()
	_flash.color = Color(0.9, 0.1, 0.1, 0.0)
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)


func _update_flash(delta: float) -> void:
	var target := 0.0
	if DungeonManager.quests.is_active():
		_flash_t += delta
		target = 0.035 + 0.035 * (0.5 + 0.5 * sin(_flash_t * TAU * 0.8))
	else:
		_flash_t = 0.0
	_flash.color.a = move_toward(_flash.color.a, target, delta * 0.5)


func _process(delta: float) -> void:
	if LastRequestMode.running:
		return  # 용사의 마지막 요청: 던전 HUD · 요청 · 수면 · 가드 갱신 정지
	_update_flash(delta)
	if _intake_open > 0.0:
		_intake_open = maxf(0.0, _intake_open - delta)
	# 화면 표시 (긴급 요청 패널, 수면, 전달 선반) 은 튜토리얼에서도 항상 갱신한다
	_refresh_hud()
	_update_guard()
	if _village_pending > 0.0:
		_village_pending -= delta
		if _village_pending <= 0.0:
			_village_pending = 0.0
			_open_village()
		return
	if _village_active:
		# Enter: 지금까지 넣은 것만 팔고 마을 판매를 끝낸다
		if Input.is_action_just_pressed("village_skip") and not GrowthUi.any_open:
			village.finish_now()
		_process_village(delta)
		return
	if not _running:
		return
	var flow := DungeonManager.flow
	# 긴급 요청 중에는 전투 · 쉬는 시간 (보스전 시계 포함) 이 멈춘다. 요청이 끝나면 다시 흐른다 (0.9.0)
	if DungeonManager.quests.is_active() or DungeonManager.time_stopped():
		return
	# V2.2 R06 최후의 야근: 8초 동안 전투 · 쉬는 시간 · 전투 종료 입고를 멈춘다 (이동 · 창고 조작은 그대로)
	if EconomyManager.v22_r06_active:
		return
	match flow.state:
		DungeonFlow.State.IN_BATTLE:
			_battle_timer -= delta
			DungeonManager.boss_tick(_battle_len - _battle_timer)
			if _battle_timer <= 0.0:
				DungeonManager.finish_battle()
				_gap_timer = BATTLE_GAP_SEC
		DungeonFlow.State.READY:
			_gap_timer -= delta
			if _gap_timer <= 0.0:
				_begin_battle()


func _refresh_hud() -> void:
	var flow := DungeonManager.flow
	_sleep.visible = flow.state == DungeonFlow.State.SLEEP
	_sleep_panel.visible = _sleep.visible
	if _sleep.visible:
		_sleep_label.text = "%d초" % ceili(flow.sleep_left)
		if not _sleep_was_visible:
			_sleep_total = maxf(flow.sleep_left, 0.001)  # 수면 시작 시간 = 게이지 최대
		_set_gauge(_sleep_gauge, flow.sleep_left, _sleep_total)
	_sleep_was_visible = _sleep.visible
	_refresh_progress(flow)
	_refresh_quest()


## 진행 바 내용: 지금 무슨 단계인지 (전투 / 정비 / 수면 / 마을 / 완료 / 게임 오버)
func set_progress_visible(shown: bool) -> void:
	_progress.visible = shown


func _refresh_progress(flow: DungeonFlow) -> void:
	var no := maxi(1, flow.dungeon_no)  # 판 시작 전 (0) 에는 곧 들어갈 던전 1 을 보인다 (틀도 1번)
	var title := "%d. %s" % [no, DungeonTable.name_for(no)]
	if tutorial_mode:
		title = TUTORIAL_TITLE  # 튜토리얼은 던전 0 (연출 명칭). 내부 던전 번호 (flow.dungeon_no) 는 1 그대로
	var total := flow.battle_total
	var done := 0
	var active := -1
	var fill := 0.0
	var phase := "준비 중"
	var color := Color(0.8, 0.8, 0.8)
	if _village_active or _village_pending > 0.0:
		phase = "마을 방문 중..."
		color = Color(0.5, 1, 0.6)
		done = total
	elif flow.state == DungeonFlow.State.SLEEP:
		phase = "수면 · 정리 %d초" % ceili(flow.sleep_left)
		color = Color(0.86, 0.78, 1)
		done = total
	elif flow.state == DungeonFlow.State.GAME_OVER:
		phase = "게임 오버"
		color = Color(1, 0.4, 0.4)
	elif not _running:
		if flow.state == DungeonFlow.State.DUNGEON_COMPLETE:
			phase = "던전 완료"
			done = total
			color = Color(0.95, 0.78, 0.3)
	elif flow.state == DungeonFlow.State.IN_BATTLE:
		done = flow.battle_index - 1
		active = flow.battle_index - 1
		fill = 1.0 - _battle_timer / maxf(1.0, _battle_len)
		if flow.is_boss_battle():
			phase = "보스전 · %d초" % ceili(_battle_timer)
			color = Color(0.85, 0.35, 0.95)
		elif flow.is_midboss_battle():
			phase = "중간 보스 %d / %d · %d초" % [flow.battle_index, total, ceili(_battle_timer)]
			color = Color(0.95, 0.45, 0.75)
		else:
			phase = "전투 %d / %d · %d초" % [flow.battle_index, total, ceili(_battle_timer)]
			color = Color(1, 0.5, 0.3)
	else:
		done = flow.battle_index
		active = flow.battle_index
		fill = 1.0 - _gap_timer / BATTLE_GAP_SEC
		phase = "정비 · 다음 전투까지 %d초" % ceili(_gap_timer)
		color = Color(0.45, 0.75, 1)
	if _running and DungeonManager.quests.is_active() and (flow.state == DungeonFlow.State.IN_BATTLE or flow.state == DungeonFlow.State.READY):
		phase += " · 요청 중 (멈춤)"
	_progress.set_dungeon(flow.dungeon_no)
	_progress.set_view(title, phase, "", total, done, active, fill, color)  # 쓰러짐 횟수 · 바닥 개수는 보여 주지 않는다 (사용자 요청)


## 전달 영역 위에 서 있을 때만 넣기 · 꺼내기를 할 수 있다 (근처가 아니라 영역 안)
func _near_shelf() -> bool:
	return DELIVERY_SHELF.has_point(room.player.position)


## 아이템 1개를 전달구역에 넣는다 (E 창 전달 모드가 쓴다)
func _deliver_item(id: int) -> void:
	if not ItemManager.carried_ids.has(id) or not _near_shelf():
		return
	var item: ItemInstance = ItemManager.items[id]
	ItemManager.carried_ids.erase(id)
	DungeonManager.put_in_delivery(item)
	_layout_delivery()
	room.refresh()


## E 창 전달 모드: 보자기에서 끌어 온 아이템을 넣는다 (INV-22). _deliver_item 을 거쳐 판매 · 요청 판정이 같다.
## 긴급 요청에 아직 필요한 아이템이면 포탈로 빨려 들어가고 (sucked), 아니면 맵으로 튀어 나간다 (spat).
## 마을 판매 중에는 판매 목록이 판정한다 (목록에 없으면 용사가 맵으로 던진다).
## 결과: {"sucked": [id], "spat": [{"id", "to"}], "reason": 문구}
## V2.2 D06 아공간 택배망: 선반에서 꺼낸 일반 요청 물건을 바로 전달 (정산 경로는 전달 영역과 같다)
func _express_deliver(id: int) -> bool:
	if not ItemManager.carried_ids.has(id) or DungeonManager.flow.state == DungeonFlow.State.GAME_OVER:
		return false
	var item: ItemInstance = ItemManager.items[id]
	if not wants_for_quest(item):
		return false
	ItemManager.carried_ids.erase(id)
	var before := _delivery_success_count
	DungeonManager.put_in_delivery(item)
	# TUT-PLAY-01-02 T04: 직접 전달로 요청이 성공했고 보자기가 열려 있으면 같은 정책으로 닫는다 (소지품은 그대로)
	if _delivery_success_count > before and room.inventory_open():
		room.close_inventory()
	_layout_delivery()
	return true


func deliver_ids(ids: Array) -> Dictionary:
	var out := {"sucked": [], "spat": [], "reason": ""}
	var before := _delivery_success_count
	var sale_before := _sale_complete_count
	if DungeonManager.flow.state == DungeonFlow.State.GAME_OVER or not _near_shelf() or not zone_open():
		return out
	for id in ids:
		if not ItemManager.carried_ids.has(id):
			continue
		var item: ItemInstance = ItemManager.items[id]
		var selling := _village_active and village != null and village.state == VillageFlow.State.SELL
		if not selling and not wants_for_quest(item):
			ItemManager.carried_ids.erase(id)
			item.state = ItemInstance.State.INCOMING
			_place_floor(item)
			ItemManager.item_state_changed.emit(id, item.state)
			out["spat"].append({"id": id, "to": item.world_position})  # 돌려보냈다는 문구는 띄우지 않는다 (그림으로만 보인다)
			continue
		_deliver_item(id)
		if item.state == ItemInstance.State.INCOMING:
			out["spat"].append({"id": id, "to": item.world_position})  # 판매 목록에 없어 용사가 던졌다 (문구 없음)
		else:
			out["sucked"].append(id)
	room.refresh()
	# 보자기가 비었거나, 이번 전달로 긴급 요청이 성공했으면 보자기 · 전달 창을 닫는다 (문구 없음)
	# TUT-PLAY-01-02 T04: 성공은 퀘스트 결과 신호로 센다 (성공 뒤 비활성 상태를 다시 조회하지 않는다). 남은 소지품은 그대로 둔다
	if not out["sucked"].is_empty() or not out["spat"].is_empty():
		if ItemManager.carried_ids.is_empty() or _delivery_success_count > before or _sale_complete_count > sale_before:
			room.close_inventory()
	return out


## 긴급 요청에 아직 모자란 종류인지 (포탈에 이미 넣어 둔 개수까지 센다)
func wants_for_quest(item: ItemInstance) -> bool:
	if not DungeonManager.quests.is_active():
		return false
	var in_zone: Dictionary = DungeonManager.delivery.counts()
	for l: Dictionary in DungeonManager.quests.quest.lines:
		if QuestRules.line_matches(l["item_kind"], item.data) and int(in_zone.get(l["item_kind"], 0)) < int(l["required"]):
			return true
	return false


## E 창 전달 모드: 포탈에 넣어 둔 아이템을 보자기로 되찾는다 (보자기가 차면 멈춘다). 되찾은 개수를 돌려준다
func take_back_ids(ids: Array) -> int:
	if DungeonManager.flow.state == DungeonFlow.State.GAME_OVER or not _near_shelf():
		return 0
	var n := 0
	for id in ids:
		var item: ItemInstance = ItemManager.items.get(id)
		if item == null or not DungeonManager.delivery.items.has(item) or not ItemManager.has_room():
			continue
		DungeonManager.take_from_delivery(item)
		item.state = ItemInstance.State.CARRIED
		ItemManager.carried_ids.append(item.instance_id)
		ItemManager.item_state_changed.emit(item.instance_id, item.state)
		n += 1
	if n > 0:
		_layout_delivery()
		room.refresh()
	return n


## 전달 영역에 놓인 아이템을 격자로 보여 준다. 팔렸거나 요청에 쓰인 아이템은 화면에서 지운다
func _layout_delivery() -> void:
	for id in room.views.keys():
		var item: ItemInstance = ItemManager.items.get(id)
		if item == null or item.state == ItemInstance.State.SOLD or (item.state == ItemInstance.State.DELIVERED and not DungeonManager.delivery.items.has(item)):
			room.views[id].queue_free()
			room.views.erase(id)
	for k in DungeonManager.delivery.items.size():
		var item: ItemInstance = DungeonManager.delivery.items[k]
		if not room.views.has(item.instance_id):
			continue
		var col := k % 3
		var row := mini(k / 3, 2)
		item.world_position = DELIVERY_SHELF.position + Vector2(12 + col * 24, 16 + row * 24)
		room.views[item.instance_id].sync()


## X (전달 영역 근처, 바닥 아이템이 없을 때): 전달 영역에 넣은 마지막 아이템을 다시 든다
func _take_from_zone() -> bool:
	if DungeonManager.flow.state == DungeonFlow.State.GAME_OVER or not _near_shelf() or DungeonManager.delivery.items.is_empty():
		return false
	if not ItemManager.has_room():
		room.show_message("더 들 수 없습니다 (손이 가득 찼습니다)")
		return true
	var item: ItemInstance = DungeonManager.delivery.items.back()
	DungeonManager.take_from_delivery(item)
	item.state = ItemInstance.State.CARRIED
	ItemManager.carried_ids.append(item.instance_id)
	ItemManager.item_state_changed.emit(item.instance_id, item.state)
	_layout_delivery()
	room.refresh()
	room.show_message("전달 영역에서 꺼냈어요")
	return true


func _refresh_quest() -> void:
	if _village_active:
		_show_village()
		return
	_show_quest(DungeonManager.quests, "긴급 요청")
	_mark_quest_items()


## 요청 물건 표시 (요청 물건 표시 스킬): 필요한 바닥 아이템을 노랗게 보여 준다
func _mark_quest_items() -> void:
	var need := {}
	var q = DungeonManager.quests.quest
	if MetaService.quest_mark_on() and DungeonManager.quests.is_active() and q != null:
		for line in q.lines:
			var left: int = int(line["required"]) - int(line["delivered"])
			if left > 0:
				need[line["item_kind"]] = left
	for v in room.views.values():
		var item: ItemInstance = v.item
		var hit := ""
		for k in need.keys():
			if int(need[k]) > 0 and QuestRules.line_matches(k, item.data):
				hit = k
				break
		if item.state == ItemInstance.State.INCOMING and hit != "":
			v.modulate = Color(1, 0.95, 0.35)
			need[hit] -= 1
		elif v.modulate != Color.WHITE and not DungeonManager.quests.is_active():
			v.modulate = Color.WHITE


## 마을 판매 창: 남은 시간과 판매 목록 (한 줄에 분류 하나, 넣을 때마다 줄어든다)
func _on_village_end_pressed() -> void:
	if _village_active and village != null and village.state == VillageFlow.State.SELL:
		village.finish_now()


func _show_village() -> void:
	_use_plain_quest_look(false)  # 튜토리얼 판매 창은 튜토리얼 skin 을 쓴다
	_quest_box.visible = true
	_quest_text.visible = true
	# 마을 판매 문구: 수면 패널과 같은 글꼴 (FontService Bold). 요청 패널은 이 설정을 받지 않는다
	if FontService.bold != null:
		_quest_text.add_theme_font_override("normal_font", FontService.bold)
		_quest_text.add_theme_font_override("bold_font", FontService.bold)
	if _tut_rows != null:
		_tut_rows.visible = false
	_village_end_btn.visible = true
	var lines := village.list_lines()
	var list := "
".join(Array(lines).map(func(l: String) -> String: return "· " + l)) if not lines.is_empty() else "[color=#88ff99]다 팔았어요![/color]"
	# 제목 · 구분선 · 숫자만 있는 시간 (안내 문구 없음) · 판매 목록 · 시간 보내기 버튼
	_show_head("마을 판매", "%d초" % ceili(village.time_left), TITLE_GREEN)
	_set_gauge(_timer_gauge, village.time_left, _village_total)
	if list != _shown_quest_text:
		_shown_quest_text = list
		_quest_text.text = list
		_quest_box.reset_size.call_deferred()  # 목록이 줄면 창도 줄어든다


func _show_quest(ctrl: QuestController, title: String) -> void:
	var active := ctrl.is_active()
	_quest_box.visible = active
	_village_end_btn.visible = false
	_hide_head()  # 긴급 요청 제목 · 구분선 · 시간은 아래에서 필요할 때만 다시 보인다
	# 판매 글꼴 해제: 요청 패널은 기존 글꼴 (튜토리얼 skin 의 bold 는 그대로 둔다)
	_quest_text.remove_theme_font_override("normal_font")
	if not tutorial_mode:
		_quest_text.remove_theme_font_override("bold_font")
	if not active:
		return
	var q := ctrl.quest
	var lines := PackedStringArray()
	for l: Dictionary in q.lines:
		var text := "%s (%d/%d)" % [_name(l["item_kind"]), l["delivered"], l["required"]]
		if l["delivered"] >= l["required"]:
			lines.append("[s][color=#888888]✔ %s[/color][/s]" % text)
		else:
			lines.append("· " + text)
	var urgent := q.alarm and q.time_limit > 0.0
	# 튜토리얼 긴급 요청도 실제 던전 긴급 요청과 같은 모양으로 그린다 (기본 패널 · 같은 자리 · 제목 · 구분선 · 시간 · 품목 줄)
	_use_plain_quest_look(urgent)
	if tutorial_mode and _tut_rows != null and not urgent:
		_show_tut_quest(q, title)
		return
	if _tut_rows != null:
		_tut_rows.visible = false
		_quest_text.visible = true
	if urgent:
		# 긴급 요청: 제목 · 구분선 · 가운데 숫자 시간 · 품목 줄 (안내 문구 없음)
		_show_head(title, "%d초" % ceili(q.remaining), TITLE_RED)
		_set_gauge(_timer_gauge, q.remaining, q.time_limit)
		var rows := "\n".join(lines)
		if rows != _shown_quest_text:
			_shown_quest_text = rows
			_quest_text.text = rows
		return
	var body := "\n".join(lines) + "\n남은 시간 %d초" % ceili(q.remaining)  # 일반 요청: 변경 없음
	if body != _shown_quest_text:
		_shown_quest_text = body
		_quest_text.text = "[b]%s[/b]\n" % title + body


## TUT-UI-03-R01: 튜토리얼 요청 패널 행 표시. 아이템 원본 아이콘 40×40 · 이름 · 현재/필요 수량.
## 긴급 요청은 제목 · 남은 시간 (24px) · 시간 게이지를 추가한다. 일반 요청에는 타이머를 넣지 않는다. 시간 로직은 건드리지 않고 값만 읽는다
func _show_tut_quest(q: Quest, title: String) -> void:
	# 긴급(alarm) 요청만 제목 · 시간 · 게이지를 보인다. 일반 요청은 같은 패널에 아이템 행만 표시
	var urgent := q.alarm and q.time_limit > 0.0
	var head := "긴급 요청" if urgent else "일반 요청"
	var sig := "%s|%s|%d" % [head, str(q.lines), ceili(q.remaining) if urgent else -1]
	_quest_text.visible = false
	_tut_rows.visible = true
	_tut_head.text = ("! 긴급 요청" if urgent else head)
	_tut_head.add_theme_color_override("font_color", Color("#F2A078") if urgent else Color("#F4EBD8"))
	_tut_head.add_theme_color_override("font_outline_color", Color("#F2A078") if urgent else Color("#F4EBD8"))
	_tut_head.add_theme_constant_override("outline_size", 1)  # R04: 굵은 느낌 (테마 굵은 글꼴 없이 외곽선으로 보강)
	_quest_box.custom_minimum_size = Vector2(254, 0 if urgent else 142)
	_tut_div.visible = urgent
	_tut_timer.visible = urgent
	_tut_gauge.visible = urgent
	if urgent:
		_tut_timer.text = "%d초" % ceili(q.remaining)  # 안내 문구 없이 숫자만 (가운데 정렬)
		_tut_gauge.max_value = q.time_limit
		_tut_gauge.value = clampf(q.remaining, 0.0, q.time_limit)
		# R04: 잔여 비율로 색만 바꾼다 (>50% 금색, 20~50% 주황, <20% 적색). 숫자는 20% 미만에서 적색
		var ratio := q.remaining / q.time_limit if q.time_limit > 0.0 else 0.0
		var col := Color("#D9AE65") if ratio > 0.5 else (Color("#E89A50") if ratio >= 0.2 else Color("#EF7770"))
		var fill := StyleBoxFlat.new()
		fill.bg_color = col
		fill.set_corner_radius_all(2)
		_tut_gauge.add_theme_stylebox_override("fill", fill)
		_tut_timer.add_theme_color_override("font_color", Color("#EF7770") if ratio < 0.2 else Color("#F4EBD8"))
	if sig == _tut_sig:
		return
	_tut_sig = sig
	for c in _tut_line_box.get_children():
		c.queue_free()
	for l: Dictionary in q.lines:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(40, 40)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		# 분류 줄 (cat:무기 등) 은 특정 아이템 그림이 없다. 세부 품목 그림으로 오인되지 않도록 아이콘을 비운다
		if QuestRules.kind_label(str(l["item_kind"])) == "":
			var data = load("res://data/items/%s.tres" % str(l["item_kind"]))
			if data != null and data.has_method("icon"):
				icon.texture = data.icon()
		row.add_child(icon)
		var name_label := Label.new()
		name_label.text = _name(l["item_kind"])
		name_label.add_theme_font_size_override("font_size", 20)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_label)
		var qty := Label.new()
		qty.text = "%d/%d" % [l["delivered"], l["required"]]
		qty.add_theme_font_size_override("font_size", 22)
		if l["delivered"] >= l["required"]:
			qty.text = "✔ " + qty.text
			row.modulate = Color(1, 1, 1, 0.5)
		row.add_child(qty)
		_tut_line_box.add_child(row)

func _name(kind: String) -> String:
	var label := QuestRules.kind_label(kind)
	if label != "":
		return label
	for item: ItemInstance in ItemManager.items.values():
		if item.data.item_id == kind and item.data.display_name != "":
			return item.data.display_name
	# 살아 있는 아이템이 없어도 (퀘스트 요청 등) 데이터 파일에서 한글 이름을 읽는다
	var path := "res://data/items/%s.tres" % kind
	if ResourceLoader.exists(path):
		var data := load(path) as ItemData
		if data != null and data.display_name != "":
			return data.display_name
	return kind


func _on_intake(count: int, kinds: Array) -> void:
	if count > 0:
		BgmService.play_sfx("arrival")  # 입고 묶음당 1회
	var pool: Array = DungeonManager.flow.intake_pool()
	var ids: Array = []
	for i in count:
		if i >= kinds.size() and ScrollEffects.is_scroll_roll(_magic_rng):
			# 주문서 (SCR-01): 요청 아이템 자리가 아닌 입고 한 개마다 1.5% (ScrollEffects.SCROLL_CHANCE)
			ids.append(ScrollEffects.SCROLL_ITEM_ID)
		else:
			ids.append(kinds[i] if i < kinds.size() else pool.pick_random())
	# 입고 중 그 던전의 회복약 (소 · 중 · 대) 을 입고 비율 (던전마다 늘어남) 과 다음 입고 전까지 나올 요청 수 중 큰 만큼 넣는다 (0.12.2 · 0.12.5)
	# 입고품은 전달 영역이 잠깐 열리면서 그 안에서 쏟아져 나와 방 안으로 흩어진다
	var from := DELIVERY_SHELF.get_center()
	var new_items: Array = []
	var intake_ids: Array = DungeonRules.ensure_potion(ids, DungeonRules.potion_for(DungeonManager.flow.dungeon_no), DungeonManager.flow.intake_potions(ids.size()))
	EconomyManager.stat_add("intake", intake_ids.size())
	for id in intake_ids:
		var pos := intake_spot()
		new_items.append(room.add_item(load("res://data/items/%s.tres" % id), pos))
	var last_delay := 0.0
	for i in new_items.size():
		var delay := i * INTAKE_STAGGER + randf() * 0.05
		last_delay = maxf(last_delay, delay)
		_fly_item(new_items[i], from, delay, 50.0 + randf() * 30.0)
	if not new_items.is_empty():
		_intake_open = last_delay + INTAKE_FLIGHT + 0.3


func _on_quest_result(r: Dictionary) -> void:
	if r["result"] == "success":
		_delivery_success_count += 1
		room.show_message("퀘스트 성공! SP +%d" % r["sp"])
	elif r.get("short", false):
		room.show_message("요청할 물건이 모자라 용사가 쓰러졌다!")
	else:
		room.show_message("퀘스트 실패 (쓰러짐 %d회)" % DungeonManager.failures.count)


## 용사가 쓰러지면: 선반 아이템의 절반 (쓰러짐 스킬로 줄어든다) 이 바닥 랜덤 위치로 떨어진다
func _on_hero_collapsed(count: int) -> void:
	# 기적의 보호막: 판당 최초 긴급 실패의 낙하만 막는다 (실패 횟수와 보상 손실은 그대로)
	if DungeonManager.try_guard():
		return
	var stored: Array[ItemInstance] = []
	for item: ItemInstance in ItemManager.items.values():
		if item.state == ItemInstance.State.STORED:
			stored.append(item)
	stored.shuffle()
	var n := int(round(stored.size() * MetaService.collapse_drop_ratio()))
	var dropped := 0
	var flying: Array = []
	for i in n:
		var item := stored[i]
		var from := _shelf_center(room.shelf_of(item))
		var spot := intake_spot()
		var origin := room.shelf_of(item)
		var origin_slot := item.slot_index
		if ItemManager.drop_stored(item, origin, spot):
			item.incident_id = DungeonManager.failures.count  # V2.2 R02 · R04 · R07: 사고 태그
			item.origin_facility = origin.facility_id
			item.origin_slot = origin_slot
			dropped += 1
			flying.append([item, from])
	# 바닥의 모든 아이템 위치를 무작위로 섞는다 (정리 순서를 다시 생각하게 한다)
	# 기존 바닥 아이템도 옛 자리에서 새 자리로 낮게 튀어 날아간다 (순간이동하지 않도록)
	for item: ItemInstance in ItemManager.items.values():
		if item.state == ItemInstance.State.INCOMING:
			var old_pos := item.world_position
			var spot := intake_spot()
			item.world_position = ItemManager.floor_position(spot)
			_fly_item(item, old_pos, randf() * 0.2, 14.0 + randf() * 16.0)
	# 떨어진 아이템은 선반에서 튀어 올라 포물선을 그리며 바닥 자리로 날아간다
	for k in flying.size():
		_fly_item(flying[k][0], flying[k][1], k * 0.06)
	_announce("용사가 쓰러졌다! (%d번째)" % count, Color(1, 0.6, 0.4))
	if room.has_method("shake"):
		room.shake(14.0, 0.55)  # 화면 흔들림 (방만 흔들고 HUD 는 그대로)
	room.show_message("선반 아이템 %d개가 바닥에 떨어졌어요" % dropped)


## 선반 (FacilityState) 그림의 가운데. 못 찾으면 방 가운데
func _shelf_center(fs: FacilityState) -> Vector2:
	for s in room.shelves:
		if s.state == fs:
			return s.bounds().get_center()
	return Vector2(640, 300)


## 쓰러짐 연출: 아이템 표시를 from 에서 실제 바닥 위치까지 포물선으로 날린다 (회전하며 떨어진다)
func _fly_item(item: ItemInstance, from: Vector2, delay: float, height := -1.0) -> void:
	if not room.views.has(item.instance_id):
		return
	var view: Node2D = room.views[item.instance_id]
	var to := item.world_position
	if height < 0.0:
		height = 70.0 + randf() * 50.0
	var spin := randf_range(-1.0, 1.0) * TAU
	view.position = from
	view.z_index = 20
	var tw := view.create_tween()
	tw.tween_interval(delay)
	tw.tween_method(func(t: float) -> void:
		view.position = from.lerp(to, t) + Vector2(0, -sin(PI * t) * height)
		view.rotation = spin * t, 0.0, 1.0, 0.55)
	tw.tween_callback(func() -> void:
		view.rotation = 0.0
		view.z_index = 0
		view.sync())


## 바닥에 35개 넘게 쌓이면 게임오버 (요청 실패로는 게임오버가 되지 않는다)
func _on_floor_overflow(count: int) -> void:
	_show_game_over("바닥에 정리되지 않은 아이템이 %d개 쌓였습니다" % count)


## 판을 끝낸다: 저장을 지우고 판의 SP 와 환생 포인트를 영구 포인트로 옮긴다. 옮긴 값 [SP, 환생] 을 돌려준다
## 정산: 기록을 먼저 남기고 메타 저장이 확정된 뒤에만 판 파일을 지운다. 반환: [SP, 환생 포인트, 성공 여부]
## 정산이 끝나야만 성공이다 (지급 · 판 파일 정리 · 정산 기록 삭제까지). 실패하면 판과 SP 는 그대로 두고, 다시 부르면 이어서 정산한다 (P0-02)
## 이 판이 어떻게 끝났는지: "clear" (D10 정상 클리어) · "gameover" (바닥 한도 초과). 그 밖 (포기 · 환생) 은 빈 값 = 엔딩 · 조각 지급 없음
var _run_outcome := ""


## plan 이 비어 있으면 결과 종류 (게임오버 · 클리어) 로 지급을 계산한다. 선택 확정 뒤에는 확정된 plan 을 그대로 넘긴다
func _bank_run(plan: Dictionary = {}) -> Array:
	var earned := EconomyManager.run_sp
	var rebirth_earned := EconomyManager.run_rebirth
	if _settled:
		return [earned, rebirth_earned, true]
	# END-QA-02: 진엔딩 절차 (INTRO · REQUEST · CONFIRMED) 중에는 일반 정산을 하지 않는다. 진엔딩 정산만 허용
	# R5 QA-02: 계획 유무와 관계없이 차단 (_settle_clear 가 넘기는 지급 계획도 막는다)
	if TrueEnding.blocks_settlement(EconomyManager.true_phase) or EconomyManager.true_locked:
		return [earned, rebirth_earned, false]
	var payload := plan if not plan.is_empty() else EndingRules.settle_payload(_run_outcome, DebugPlay.active, EconomyManager.run_stats, EconomyManager.ending.to_dict(), MetaService.codex_endings, MetaService.ending_fragments)
	# 정산 전 판정 결과 (이번 판에서 새로 얻은 엔딩인지 재생 컷 수를 고를 때 쓴다)
	_last_payload = payload
	if not SaveService.settle_complete(earned, EconomyManager.run_id, rebirth_earned, false, payload):
		return [earned, rebirth_earned, false]
	_settled = true
	EconomyManager.stat_add("earned_sp", earned)
	EconomyManager.set_run_sp(0)
	EconomyManager.run_rebirth = 0
	return [earned, rebirth_earned, true]


## 이 판의 정산이 끝났는지 (게임오버 · 클리어 뒤 새 게임은 끝난 뒤에만 허용)
var _settled := false


## 판 완료 후 메인 메뉴로 돌아가기까지 기다리는 시간 (초)
const RUN_CLEAR_RETURN_SEC := 4.0
const MENU_SCENE := "res://scenes/main_menu.tscn"
const ENDING_SCENE := "res://scenes/ending/ending.tscn"
## 테스트에서는 false 로 두어 씬 전환을 막는다
var run_clear_auto_return := true


## 던전이 끝나면 (수면 전) 증강 제안을 연다. 고르거나 넘기면 수면이 이어진다. 제안할 증강이 없으면 아무 일도 없다
func _on_dungeon_completed(_dungeon_no: int) -> void:
	if room != null and room.growth != null:
		room.growth.open_run_end(Callable())


## FR-31: 마지막 던전 클리어. 엔딩 판정 후 (후보 2개 이상이면) 선택 화면으로, 아니면 바로 정산한다. 증강 제안은 없다 (증강은 던전마다 적용)
func _on_run_cleared() -> void:
	_running = false
	_run_outcome = "clear"
	_clear_ev = EndingRules.evaluate(_clear_inputs())
	# 진엔딩 (5-3a): 자격이 있으면 T00 전반부로 간다. 일반 선택 · 정산 · 지연 전환은 하지 않는다 (중복 정산 방지)
	if TrueEnding.route_pinned(EconomyManager.true_eligible, MetaService.codex_endings, "clear", DebugPlay.active, TrueEnding.ENTRY_ENABLED) == "INTRO":
		_begin_true_intro()
		return
	if EndingRules.needs_choice(_clear_ev):
		EconomyManager.ending_choice = {"ev": _clear_ev, "sel": ""}
		_open_ending_choice(true)
		return
	_settle_clear(EndingRules.auto_pick(_clear_ev))


## 엔딩 판정 입력 (정산 전 상태 그대로. 디버그 판은 지급 없음)
func _clear_inputs() -> Dictionary:
	return {"outcome": "clear", "debug": DebugPlay.active, "run_stats": EconomyManager.run_stats, "ending": EconomyManager.ending.to_dict(),
		"owned": MetaService.codex_endings, "fragments": MetaService.ending_fragments}


## 선택 화면 (정산 전). save_first 이면 대기 상태를 먼저 판 저장에 남긴다. 저장 실패 시 화면에 알리고 확정 때 다시 저장한다
## 진엔딩 전반부 시작: INTRO 저장이 성공한 뒤에만 재생한다. 실패하면 재생하지 않고 오류를 보여 준다 (판 보존)
func _begin_true_intro() -> void:
	# 정산 계획을 지금 고정한다 (이후 메타 · 런타임 변화로 다시 계산하지 않는다). 지급 대상은 T00 뿐
	var frags: Array = EndingRules.plan(_clear_ev, "", MetaService.codex_endings, MetaService.ending_fragments)["fragments"]
	EconomyManager.true_plan = TrueEnding.build_plan(EconomyManager.run_id, EconomyManager.run_sp, EconomyManager.run_rebirth, frags)
	EconomyManager.true_locked = true  # R3 QA-02: 저장 시도 전부터 잠금 (실패 · 재시도 동안 유지)
	if not TrueEnding.begin_intro_save():
		EconomyManager.true_plan = {}
		_show_clear_failure("진엔딩 기록을 저장하지 못했습니다\n판은 보존되었습니다. 저장 공간을 확인한 뒤 다시 시도해 주세요")
		_true_retry_btn.visible = true  # 재시도: 같은 판 정보로 INTRO 저장을 다시 한다 (정산 · 지급 없음)
		return
	EconomyManager.true_locked = false
	EndingPlayback.request = {"id": "T00", "source": "true_intro", "special": false, "full": false, "part": "a"}
	get_tree().paused = false
	if scene_transitions_enabled:
		get_tree().change_scene_to_file(ENDING_SCENE)


## 테스트에서는 false 로 두어 씬 전환을 막는다 (진엔딩 흐름의 상태만 확인)
var scene_transitions_enabled := true


## 마지막 요청 모드를 켜고 배달구 완료 신호를 한 번만 잇는다 (5-3b)
func _arm_true_request() -> void:
	if room == null:
		return
	var lr: LastRequestMode = room.enter_last_request()
	if not lr.completion_requested.is_connected(_on_pod_completed):
		lr.completion_requested.connect(_on_pod_completed)


## 배달구 직접 진입 (completion_requested, 한 번): 계획 검증 → CONFIRMED 저장 → 백색 페이드 → 영구 정산
func _on_pod_completed() -> void:
	if EconomyManager.true_phase != TrueEnding.REQUEST:
		return
	if not TrueEnding.plan_valid(EconomyManager.true_plan, EconomyManager.run_id, EconomyManager.run_sp, MetaService.codex_endings):
		_true_notice("진엔딩 정산 정보를 확인하지 못했습니다. 판은 보존되었습니다")
		room.last_request.retry()
		return
	if not TrueEnding.begin_confirm_save():
		_true_notice("진엔딩 확정 기록을 저장하지 못했습니다. 다시 배달구에 들어가 주세요")
		room.last_request.retry()
		return
	var lr: LastRequestMode = room.last_request
	if not lr.fade_finished.is_connected(_on_confirm_faded):
		lr.fade_finished.connect(_on_confirm_faded)
	lr.begin_fade()


func _on_confirm_faded() -> void:
	var lr: LastRequestMode = room.last_request
	if lr.fade_finished.is_connected(_on_confirm_faded):
		lr.fade_finished.disconnect(_on_confirm_faded)
	if not TrueEnding.settle_confirmed():
		# 확정 기록은 남아 있다. 재접속 때 정산을 다시 시도한다 (배달구 재진입 요구 없음)
		_true_notice("진엔딩 정산을 마치지 못했습니다. 판은 보존되었습니다. 저장 공간을 확인한 뒤 다시 시작해 주세요")
		lr.end_fade()
		return
	EconomyManager.set_run_sp(0)
	EconomyManager.run_rebirth = 0
	if not TrueEnding.begin_post_save():
		lr.end_fade()
		_true_notice("진엔딩 정산은 끝났지만 저장하지 못했습니다. 저장 공간을 확인한 뒤 다시 시작해 주세요")
		return
	_play_true_post()


## END-QA-06: 정산 후 후반부 대기 저장에서 이어하기: 정산은 다시 하지 않고 후반부부터 본다
func resume_true_post() -> void:
	_play_true_post()


## 후반부 (CUT05~10, part b) 재생 후 메인 메뉴. 정산이 끝난 뒤에만 호출한다
func _play_true_post() -> void:
	EndingPlayback.request = {"id": "T00", "source": "true_clear", "special": false, "full": false, "part": "b"}
	get_tree().paused = false
	if scene_transitions_enabled:
		get_tree().change_scene_to_file(ENDING_SCENE)


func _true_notice(text: String) -> void:
	if room != null:
		room.show_message(text)


## 이어하기: 확정 저장 상태 → 같은 계획으로 정산을 이어서 하고 후반부로
func resume_true_confirmed() -> void:
	if not TrueEnding.settle_confirmed():
		_true_notice("진엔딩 정산을 마치지 못했습니다. 저장 공간을 확인한 뒤 다시 시작해 주세요")
		return
	EconomyManager.set_run_sp(0)
	EconomyManager.run_rebirth = 0
	if not TrueEnding.begin_post_save():
		_true_notice("진엔딩 정산은 끝났지만 저장하지 못했습니다. 저장 공간을 확인한 뒤 다시 시작해 주세요")
		return
	_play_true_post()


var _true_retry_btn: Button


## 진엔딩 INTRO 저장 재시도 (실패 안내의 버튼). 성공하면 전반부로, 다시 실패하면 같은 안내
func _on_true_retry() -> void:
	_true_retry_btn.visible = false
	_game_over.visible = false
	get_tree().paused = false
	_begin_true_intro()


## 이어하기: 진엔딩 전반부 저장 → CUT01~04 다시 재생
func resume_true_intro() -> void:
	EndingPlayback.request = {"id": "T00", "source": "true_intro", "special": false, "full": false, "part": "a"}
	if scene_transitions_enabled:
		get_tree().change_scene_to_file(ENDING_SCENE)


## 이어하기: 마지막 요청 중 저장 → 창고의 마지막 요청 모드로 직접 복귀 (전반부 재생 생략)
func resume_true_request() -> void:
	_arm_true_request()


func _open_ending_choice(save_first: bool) -> void:
	var saved := true
	if save_first:
		saved = SaveService.save_point("ending_choice")
	if room != null:
		room.close_inventory()
	_choice = EndingChoice.new()
	add_child(_choice)
	_choice.confirmed.connect(_on_choice_confirmed)
	_choice.open(EconomyManager.ending_choice.get("ev", {}).get("candidates", []))
	if not saved:
		_choice.show_error("선택 대기 상태를 저장하지 못했습니다. 저장 공간을 확인한 뒤 엔딩을 선택하면 다시 저장합니다")
	get_tree().paused = true


## 확정 (한 번만 받는다). 확정 결과를 판 저장에 먼저 남긴 뒤 정산한다. 정산 실패 시 같은 확정 결과로 다시 시도한다
func _on_choice_confirmed(id: String) -> void:
	var choice := EconomyManager.ending_choice
	if choice.is_empty():
		return
	var sel := str(choice.get("sel", ""))
	if sel == "":
		var pl := EndingRules.plan(_clear_ev, id, MetaService.codex_endings, MetaService.ending_fragments)
		if not bool(pl["ok"]):
			_choice.show_error("이 엔딩은 이번 판에서 고를 수 없습니다")
			return
		choice["sel"] = id
		EconomyManager.ending_choice = choice
		if not SaveService.save_point("ending_choice"):
			choice["sel"] = ""
			EconomyManager.ending_choice = choice
			_choice.show_error("선택을 저장하지 못했습니다. 저장 공간을 확인한 뒤 다시 눌러 주세요")
			return
		sel = id
	_settle_clear(sel)


## 클리어 정산: sel 로 계획을 만들어 정산한다 (선택 없이 호출하면 자동 지급만)
func _settle_clear(sel: String) -> void:
	var pl := EndingRules.plan(_clear_ev, sel, MetaService.codex_endings, MetaService.ending_fragments)
	if not bool(pl["ok"]):
		_show_clear_failure("선택한 엔딩을 확인하지 못했습니다. 판은 보존되었습니다")
		return
	# 진엔딩 T00: 확정 (CONFIRMED) 상태에서만 지급 (5단계). 일반 경로에서는 phase 가 NONE 이라 비어 있다
	var true_grant := TrueEnding.grant_for(EconomyManager.true_phase, MetaService.codex_endings, DebugPlay.active)
	for t in true_grant:
		if not (t in pl["endings"]):
			pl["endings"].append(t)
	var got := _bank_run(pl)
	if got[2]:
		EconomyManager.final_ending = EndingRules.final_id(_clear_ev, sel)
		EconomyManager.ending_choice = {}
	_finish_clear(got)


## 정산 전 지급 계획 (엔딩 재생 컷 수 판단용)
var _last_payload: Dictionary = {}
var _game_over_full := false
var _ending_btn: Button


func _show_clear_failure(text: String) -> void:
	if _choice != null:
		_choice.show_error(text)
	else:
		_game_over_label.text = text
		_true_retry_btn.visible = false
		_game_over.visible = true
		get_tree().paused = true


func _finish_clear(got: Array) -> void:
	if not got[2]:
		_show_clear_failure("정산을 저장하지 못했습니다\n판은 보존되었습니다. 저장 공간을 확인한 뒤 다시 눌러 주세요")
		return
	if _choice != null:
		_choice.queue_free()
		_choice = null
	# 클리어 뒤 엔딩 재생 요청 (정산이 끝난 뒤에만 연다)
	EndingPlayback.request = {"id": EconomyManager.final_ending, "source": "clear", "full": true}
	_game_over_label.text = "%s 클리어!\n판을 마쳤습니다\n\n이번 판 스킬 포인트 +%d (환생 포인트 %d 포함, 보유 %d)\n잠시 뒤 엔딩으로 넘어갑니다" % [DungeonTable.name_for(DungeonManager.flow.dungeon_no), got[0] + got[1], got[1], MetaService.points]
	_game_over.visible = true
	get_tree().paused = true
	if room != null:
		room.close_inventory()
	if run_clear_auto_return:
		get_tree().create_timer(RUN_CLEAR_RETURN_SEC, true).timeout.connect(func() -> void:
			get_tree().paused = false
			get_tree().change_scene_to_file(ENDING_SCENE))


## 이어하기 (저장 지점 "ending_choice"): 던전 전투 · 입고 · 증강은 다시 돌리지 않고 대기 중인 선택부터 이어간다
func resume_ending_choice() -> void:
	var choice := EconomyManager.ending_choice
	_running = false
	_run_outcome = "clear"
	_clear_ev = choice.get("ev", {}) if choice.get("ev") is Dictionary else {}
	if _clear_ev.is_empty():
		_clear_ev = EndingRules.evaluate(_clear_inputs())
	var sel := str(choice.get("sel", ""))
	if sel != "":
		_settle_clear(sel)
		return
	if not EndingRules.needs_choice(_clear_ev):
		_settle_clear(EndingRules.auto_pick(_clear_ev))
		return
	_open_ending_choice(false)


var _clear_ev: Dictionary = {}
var _choice: EndingChoice


func _show_game_over(reason: String) -> void:
	_running = false
	_run_outcome = "gameover"
	# 게임오버: 판의 스킬 포인트를 영구 포인트로 옮긴다 (증강 제안은 없다)
	var got := _bank_run()
	var earned: int = got[0]
	var rebirth_earned: int = got[1]
	if not got[2]:
		_game_over_label.text = "%s\n게임오버\n\n정산을 저장하지 못했습니다. 판은 보존되었습니다. 저장 공간을 확인해 주세요" % reason
		_game_over.visible = true
		get_tree().paused = true
		return
	_game_over_label.text = "%s\n게임오버\n\n이번 판 스킬 포인트 +%d (환생 포인트 %d 포함, 보유 %d)" % [reason, earned + rebirth_earned, rebirth_earned, MetaService.points]
	# 정상 게임오버 (바닥 한도 · R06 포함) 는 G00. 디버그 판은 재생하지 않는다. 반복 게임오버도 엔딩 보기는 열린다 (재생 컷 수만 다르다)
	EconomyManager.final_ending = "G00"
	_ending_btn.visible = not DebugPlay.active
	_game_over.visible = true
	# 게임오버 뒤에는 이동·줍기·구매가 되지 않도록 트리를 멈춘다 (버튼은 계속 누를 수 있다)
	get_tree().paused = true
	room.close_inventory()
	_focus_first_button(_game_over)


## 튜토리얼: 마을 판매를 잠들지 않고 다시 연다
func tutorial_reopen_village() -> void:
	_village_pending = 1.0


## 수면이 끝나면 먼저 "상점 방문 중" 을 보여 주고, 잠시 뒤 상점 판매 퀘스트를 연다
func _on_village_visit() -> void:
	if EconomyManager.v22_mode and DungeonManager.flow.state == DungeonFlow.State.VILLAGE_HANDOFF:
		SaveService.save_point("dungeon_clear")
	_running = false
	_village_pending = 2.5


## 판매 자동화: 판매 목록에 있는 분류의 아이템을 n개까지 전달 영역에 넣어 자동으로 판다 (판매 SP 는 평소와 같다)
func _auto_sell(n: int) -> void:
	if n <= 0:
		return
	var left := village.sell_list.duplicate()
	for item: ItemInstance in ItemManager.items.values():
		if n <= 0:
			break
		if item.state != ItemInstance.State.INCOMING and item.state != ItemInstance.State.STORED:
			continue
		if DungeonManager.is_protected(item):  # 자동 판매도 요청 대상은 팔지 않는다
			continue
		var cat: String = VillageRules.sell_key(village.config, item)
		if int(left.get(cat, 0)) > 0:
			if not StorageService.prepare_for_sale(item, room.shelf_of(item)):
				continue
			left[cat] -= 1
			n -= 1
			DungeonManager.put_in_delivery(item)
	village.on_output_changed()


func _open_village() -> void:
	if village == null:
		village = VillageFlow.new(DungeonManager.delivery, Callable(self, "_place_floor"))
		village.sell_finished.connect(_on_sell_finished)
		village.rejected.connect(_on_sell_rejected)
	_village_active = true
	_village_close_timer = 0.0
	# 튜토리얼은 판매 전에 고정 아이템을 깐다 (판매 목록이 항상 같게)
	if tutorial_mode and room.has_method("prepare_village"):
		room.prepare_village()
	# 튜토리얼은 고정 시간 (sell_override), 실제 판은 던전 번호에 맞춘 시간
	var override: Dictionary = room.sell_override() if (tutorial_mode and room.has_method("sell_override")) else {}
	village.open(override, DungeonManager.flow.dungeon_no)
	_village_total = maxf(village.time_left, 0.001)
	if village.state != VillageFlow.State.SELL:
		return  # 팔 것이 없어 바로 끝났다
	_auto_sell(MetaService.sell_auto_count())
	_announce("마을 판매 시작!", Color(0.5, 1, 0.6))


## 판매 목록에 없는 아이템: 용사가 맵 아무 곳에 던진다
func _on_sell_rejected(item: ItemInstance) -> void:
	_float_text(room.player.position + Vector2(0, -48), "%s? 이건 아니잖아!" % item.data.display_name, Color(1, 0.75, 0.4))


## 용사 머리 위에 잠깐 떠올랐다 사라지는 대사
func _float_text(pos: Vector2, text: String, color: Color) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.15, 0.08, 0.05))
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_font_size_override("font_size", 18)
	l.z_index = 50
	room.add_child(l)
	l.position = pos - Vector2(l.get_minimum_size().x / 2.0, 0)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", l.position.y - 30, 1.4)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 1.4).set_delay(0.6)
	tw.tween_callback(l.queue_free)


func _process_village(delta: float) -> void:
	village.tick(delta)
	_refresh_quest()
	if village.state == VillageFlow.State.DONE:
		_village_close_timer -= delta
		if _village_close_timer <= 0.0:
			_finish_village()


func _on_sell_finished(r: Dictionary) -> void:
	tutorial_sell_result.emit(r)
	# 판매 목록이 비었고 팔린 것이 있으면 판매 대상 전체 전달 완료 (일부 판매 후 Enter 로 끝낸 경우는 포함하지 않는다)
	if int(r.get("sold", 0)) > 0 and village.sell_list.is_empty():
		_sale_complete_count += 1
	if int(r.get("sold", 0)) > 0:
		BgmService.play_sfx("success")  # 판매 확정 (성공음과 같은 간격 안에서 한 번만)



## 이어하기: V2.2 판은 증강 선택과 수면을 복원하고, 구형 판은 상점부터 시작한다
func resume_at_village(saved_sleep: Variant = null) -> void:
	if not EconomyManager.v22_mode or room == null or room.growth == null:
		_on_village_visit()
		return
	# 수면을 복원하되 던전 시작의 신규 입고·전투 신호는 다시 발생시키지 않는다.
	var flow := DungeonManager.flow
	flow.config = DungeonTable.get_config(flow.dungeon_no)
	flow.begin_sleep()
	if saved_sleep != null:
		flow.sleep_left = maxf(0.0, float(saved_sleep))
	if EconomyManager.v22.is_active():
		room.growth.open_run_end(Callable())


## 이어하기: 상점 완료 저장 시점 → 다음 던전 시작
func resume_next_dungeon() -> void:
	_start_dungeon(DungeonManager.flow.dungeon_no + 1)


## 상점 종료 후 다음 던전을 시작한다
func _finish_village() -> void:
	village.close()
	_village_active = false
	if tutorial_mode:
		_running = false
		tutorial_village_done.emit()
		return
	# 마을 판매 결과를 저장한다 (BR-V12, RQ2 B). 이어하기는 다음 던전부터 시작한다
	SaveService.save_point("village_clear")
	_start_dungeon(DungeonManager.flow.dungeon_no + 1)
	room.show_message("%s 시작" % DungeonTable.name_for(DungeonManager.flow.dungeon_no))


func _on_delivery_changed() -> void:
	if _village_active and village.state == VillageFlow.State.SELL:
		village.on_output_changed()
	_layout_delivery()


## 요청이 시작되면 판매 영역에 있던 아이템을 맵 무작위 위치에 흩뿌린다
func _on_delivery_scattered(items: Array) -> void:
	for item: ItemInstance in items:
		_place_floor(item)
	_layout_delivery()
	room.show_message("요청이 시작되어 판매 영역의 아이템 %d개가 맵에 흩어졌어요" % items.size())


## 상점 구매품 등을 맵 무작위 위치에 놓는다 (입력공간 없음, FD-U4-8 X)
func _place_floor(item: ItemInstance) -> void:
	if room.views.has(item.instance_id):
		room.views[item.instance_id].queue_free()
		room.views.erase(item.instance_id)
	var pos := intake_spot()
	item.world_position = ItemManager.floor_position(pos)
	room.attach_item(item)


## 전달 영역이 열려 있는지: 마을 판매 중이거나 긴급 요청이 진행 중일 때
func zone_open() -> bool:
	return _zone_guide or _intake_open > 0.0 or (_village_active and village != null and village.state == VillageFlow.State.SELL) or DungeonManager.quests.is_active()


## 입고 연출: 전달 영역이 열려 있는 시간 (초). 0 보다 크면 열림
var _intake_open := 0.0
const INTAKE_STAGGER := 0.12
const INTAKE_FLIGHT := 0.55

## 튜토리얼: 전달 영역을 열고 테두리를 깜빡여 넣을 곳을 알려 준다 (끄면 원래대로 돌아간다)
func set_zone_guide(on: bool) -> void:
	if on == _zone_guide:
		return
	_zone_guide = on
	_zone_glow.visible = on
	if _zone_glow_tw != null:
		_zone_glow_tw.kill()
		_zone_glow_tw = null
	if on:
		_zone_glow.modulate.a = 1.0
		_zone_glow_tw = create_tween().set_loops()
		_zone_glow_tw.tween_property(_zone_glow, "modulate:a", 0.15, 0.45)
		_zone_glow_tw.tween_property(_zone_glow, "modulate:a", 1.0, 0.45)
	_update_guard()


## 전달 영역 바닥 그림을 열림 / 닫힘에 맞춘다. 캐릭터는 열림 · 닫힘과 상관없이 지나갈 수 있다 (물리 벽 없음)
func _update_guard() -> void:
	var open := zone_open()
	if open == _guard_open:
		return
	_guard_open = open
	_set_zone_floor(open)


## 전달 영역 바닥 그림을 열림 / 닫힘에 맞춘다. 그림 크기의 절반으로, 전달 영역 가운데에 맞춰 놓는다
func _set_zone_floor(open: bool) -> void:
	var tex: Texture2D = ZONE_OPEN_TEX if open else ZONE_CLOSED_TEX
	_zone_floor.texture = tex
	_zone_floor.size = tex.get_size() / 2.0
	_zone_floor.position = DELIVERY_SHELF.get_center() - _zone_floor.size / 2.0


func _build_zone() -> void:
	# 바닥에 내려놓는 아이템이 전달 영역 안으로 떨어지지 않게 막는다
	var blocked := DELIVERY_SHELF.grow(6)
	room.extra_blocked.append(blocked)
	ItemManager.floor_blocked.append(blocked)
	# 전달 영역 바닥: 열림 (보라 소용돌이 러그) / 닫힘 (보라 러그) 두 장을 상태에 따라 바꾼다 (art/floor/delivery_zone)
	# 그림은 2배 해상도로 저장돼 있어 절반 크기로 보여 준다. 열림 그림은 러그 밖으로 퍼지는 기운까지 담아 영역보다 조금 크다
	_zone_floor = TextureRect.new()
	_zone_floor.name = "delivery-floor"
	_zone_floor.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_zone_floor.stretch_mode = TextureRect.STRETCH_SCALE
	_zone_floor.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_zone_floor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	room.add_child(_zone_floor)
	_set_zone_floor(_guard_open)
	_zone_glow = Panel.new()
	_zone_glow.name = "delivery-glow"
	_zone_glow.position = DELIVERY_SHELF.position - Vector2(4, 4)
	_zone_glow.size = DELIVERY_SHELF.size + Vector2(8, 8)
	var glow_style := StyleBoxFlat.new()
	glow_style.bg_color = Color(0, 0, 0, 0)
	glow_style.border_color = Color(1.0, 0.9, 0.3)
	glow_style.set_border_width_all(4)
	glow_style.set_corner_radius_all(6)
	_zone_glow.add_theme_stylebox_override("panel", glow_style)
	_zone_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_zone_glow.visible = false
	room.add_child(_zone_glow)


## 큰 글씨 알림 (약 2초 표시 후 사라짐). 퀘스트 발생을 놓치지 않도록 한다
## 지금 떠 있는 배너 (새 배너가 뜨면 지워서 겹치지 않게 한다)
var _banner: Label = null


func _announce(text: String, color: Color) -> void:
	if is_instance_valid(_banner):
		_banner.queue_free()
	var banner := Label.new()
	_banner = banner
	banner.text = text
	banner.add_theme_font_size_override("font_size", 36)
	banner.add_theme_color_override("font_color", color)
	banner.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	banner.add_theme_constant_override("outline_size", 6)
	# 방 위쪽 벽(y 90) 위, 화면 가로 가운데
	banner.position = Vector2(0, 44)
	banner.size = Vector2(1280, 0)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(banner)
	if room != null:
		room.banner_shown(2.2)  # 큰 알림과 알림 줄이 겹치지 않게 알림 줄을 아래로 내린다
	var tween := create_tween()
	tween.tween_interval(1.6)
	tween.tween_property(banner, "modulate:a", 0.0, 0.6)
	tween.tween_callback(banner.queue_free)


## TUT-UI-03: 튜토리얼 전용 요청 패널 배치 · 승인 원화 (1280×720 기준 x1008 y76, 254×142, 9-slice 16px).
## 일반 플레이 HUD 는 바꾸지 않는다 (튜토리얼 씬에서만 호출). 수량 · 긴급 시간의 개별 글자 크기는 이 함수에서 바꾸지 않는다
func apply_tutorial_skin() -> void:
	_quest_box.position = Vector2(1008, 76)
	_quest_box.custom_minimum_size = Vector2(254, 142)
	var skin := StyleBoxTexture.new()
	skin.texture = load("res://art/ui/tutorial/request_panel.png")
	skin.texture_margin_left = 16
	skin.texture_margin_right = 16
	skin.texture_margin_top = 16
	skin.texture_margin_bottom = 16
	skin.set_content_margin_all(16)
	_quest_box.add_theme_stylebox_override("panel", skin)
	_tut_skin = skin
	_quest_text.custom_minimum_size = Vector2(222, 0)
	_quest_text.add_theme_font_size_override("normal_font_size", 20)
	_quest_text.add_theme_font_size_override("bold_font_size", 20)
	if FontService.bold != null:  # TUT-PLAY-01-02 T05: 판매 제목 [b] 를 메이플 Bold 로 (테마 기본 bold_font 대신). 공유 텍스트라 긴급 · 일반 요청 제목도 같이 바뀐다
		_quest_text.add_theme_font_override("bold_font", FontService.bold)
	# TUT-UI-03-R01: 행 기반 요청 표시 (튜토리얼 전용). 기존 _quest_text 는 마을 판매 목록에 계속 쓴다
	_tut_rows = VBoxContainer.new()
	_tut_rows.add_theme_constant_override("separation", 6)
	_tut_rows.custom_minimum_size = Vector2(222, 0)
	_tut_rows.visible = false
	_tut_head = Label.new()
	_tut_head.add_theme_font_size_override("font_size", 20)
	_tut_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER  # 패널 제목 가운데 정렬
	_tut_rows.add_child(_tut_head)
	_tut_div = _make_divider()
	_tut_div.visible = false
	_tut_rows.add_child(_tut_div)
	_tut_timer = Label.new()
	_tut_timer.add_theme_font_size_override("font_size", 24)
	_tut_timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tut_timer.custom_minimum_size = Vector2(222, 0)
	_tut_rows.add_child(_tut_timer)
	_tut_gauge = ProgressBar.new()
	_tut_gauge.show_percentage = false
	_tut_gauge.custom_minimum_size = Vector2(222, 10)
	_tut_rows.add_child(_tut_gauge)
	_tut_line_box = VBoxContainer.new()
	_tut_line_box.add_theme_constant_override("separation", 5)  # 품목 줄간격 (4~6px 권장값)
	_tut_rows.add_child(_tut_line_box)
	var column := _quest_text.get_parent()
	column.add_child(_tut_rows)
	column.move_child(_tut_rows, 0)


func _build_hud() -> void:
	_quest_box = PanelContainer.new()
	# 맵 안 오른쪽 위 구석의 작은 반투명 오버레이 (INV-02). 요청 · 판매 중에만 보인다.
	# E 창의 보자기 (왼쪽 위) · 선반 · 포탈 (오른쪽, 이 오버레이 아래) 과 겹치지 않는다
	_quest_box.position = Vector2(QUEST_OVERLAY_X, 84)
	_quest_box.custom_minimum_size = Vector2(184, 0)
	_quest_box.visible = false
	_quest_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box_style := StyleBoxFlat.new()
	box_style.bg_color = Color(0, 0, 0, 0.45)
	box_style.set_corner_radius_all(4)
	box_style.set_content_margin_all(8)
	_quest_box.add_theme_stylebox_override("panel", box_style)
	_plain_box_style = box_style
	_quest_text = RichTextLabel.new()
	_quest_text.bbcode_enabled = true
	_quest_text.fit_content = true
	_quest_text.custom_minimum_size = Vector2(168, 0)
	_quest_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# 마을 판매 끝내기 버튼: 판매 목록 아래 (마우스). 키보드 포커스는 주지 않아 Enter 가 두 번 처리되지 않는다
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)  # 정보 · 버튼 사이 12px (시간 보내기 버튼 상단 여백)
	# 제목 · 구분선 · 가운데 시간 (긴급 요청 · 마을 판매에서만 보인다). 일반 요청은 이 줄을 쓰지 않는다
	_head_label = Label.new()
	_head_label.visible = false
	_head_label.custom_minimum_size = Vector2(168, 0)
	_head_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_head_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER  # 패널 제목: 가운데 정렬 · 키운 글자
	_head_label.add_theme_font_size_override("font_size", 22)  # R02: 기존 20px 대비 +10%
	if FontService.bold != null:
		_head_label.add_theme_font_override("font", FontService.bold)
	_head_box = _title_box(_head_label, TITLE_RED)
	_head_box.visible = false
	column.add_child(_head_box)
	_head_div = _make_divider()
	_head_div.visible = false
	column.add_child(_head_div)
	_timer_label = Label.new()
	_timer_label.visible = false
	_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer_label.custom_minimum_size = Vector2(168, 0)
	_timer_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_timer_label)
	_timer_gauge = _make_gauge()
	_timer_gauge.visible = false
	column.add_child(_timer_gauge)
	column.add_child(_quest_text)
	_village_end_btn = Button.new()
	_village_end_btn.text = "시간 보내기"
	_village_end_btn.focus_mode = Control.FOCUS_NONE
	_village_end_btn.visible = false
	_village_end_btn.custom_minimum_size = Vector2(168, 32)
	for state in ["normal", "hover", "pressed"]:
		var btn_style := StyleBoxFlat.new()
		btn_style.bg_color = Color(0.25, 0.2, 0.1, 0.9) if state != "hover" else Color(0.4, 0.32, 0.15, 0.95)
		btn_style.border_color = Color(0.95, 0.8, 0.35)
		btn_style.set_border_width_all(2)
		btn_style.set_corner_radius_all(4)
		_village_end_btn.add_theme_stylebox_override(state, btn_style)
	_village_end_btn.add_theme_font_size_override("font_size", 18)
	_village_end_btn.pressed.connect(_on_village_end_pressed)
	column.add_child(_village_end_btn)
	_quest_box.add_child(column)
	add_child(_quest_box)
	# 아래쪽 던전 진행 바: 전투 칸과 지금 단계 (전투 · 정비 · 수면 · 마을 방문)
	_progress = DungeonProgressBar.new()
	_progress.name = "dungeon-progress"
	# 맵 아래 ~ 화면 끝. 던전 테마 틀 (art/ui/dungeon_bar, 10장 모두 1004x125) 과 같은 비율이라 10개 모두 같은 크기로 보인다.
	# 위쪽 장식만 맵 끝 (y 624) 에 조금 걸치고, 가운데 판은 맵 아래에 있다
	_progress.size = Vector2(880, 110)
	_progress.position = Vector2((1280.0 - 880.0) / 2.0, 720.0 - 110.0)
	add_child(_progress)


func _build_sleep() -> void:
	# 전체 화면 어둡기 (검은색 0.5). 클릭은 통과시킨다
	_sleep = ColorRect.new()
	_sleep.color = Color(0, 0, 0, 0.5)
	_sleep.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sleep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sleep.visible = false
	add_child(_sleep)
	# 수면 패널: 우측 상단 (1048, 84), 마을 판매 패널과 같은 위치 · 폭 · 배경 · 여백 · 글꼴 (P03-02)
	_sleep_panel = PanelContainer.new()
	_sleep_panel.name = "sleep-panel"
	_sleep_panel.position = Vector2(QUEST_OVERLAY_X, 84)
	_sleep_panel.custom_minimum_size = Vector2(184, 0)
	_sleep_panel.visible = false
	_sleep_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box_style := StyleBoxFlat.new()
	box_style.bg_color = Color(0, 0, 0, 0.45)
	box_style.set_corner_radius_all(4)
	box_style.set_content_margin_all(8)
	_sleep_panel.add_theme_stylebox_override("panel", box_style)
	add_child(_sleep_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)  # 정보 · 버튼 사이 12px
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sleep_panel.add_child(column)
	_sleep_title = Label.new()
	_sleep_title.text = "용사 휴식"
	_sleep_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER  # 패널 제목: 가운데 정렬 · 키운 글자
	_sleep_title.add_theme_font_size_override("font_size", 22)  # R02: 기존 20px 대비 +10%
	_sleep_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sleep_title.custom_minimum_size = Vector2(168, 0)
	_sleep_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sleep_head = _title_box(_sleep_title, TITLE_BLUE)
	column.add_child(_sleep_head)
	column.add_child(_make_divider())  # 제목 하단 구분선
	_sleep_label = Label.new()  # 정리 시간 숫자만 가운데 정렬 (안내 문구 없음)
	_sleep_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sleep_label.custom_minimum_size = Vector2(168, 0)
	_sleep_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_sleep_label)
	_sleep_gauge = _make_gauge()
	column.add_child(_sleep_gauge)
	# 정리할 게 없으면 바로 깨워서 마을 방문으로 넘어간다 (판매 끝내기 버튼과 같은 스타일)
	var wake := Button.new()
	wake.name = "sleep-wake-button"
	wake.text = "시간 보내기"
	wake.focus_mode = Control.FOCUS_NONE  # 마우스 클릭으로만 깨운다 (Space · Enter 로 깨지 않게, 줍기 키와 겹침)
	wake.custom_minimum_size = Vector2(168, 32)
	wake.add_theme_font_size_override("font_size", 18)
	for state in ["normal", "hover", "pressed"]:
		var btn_style := StyleBoxFlat.new()
		btn_style.bg_color = Color(0.25, 0.2, 0.1, 0.9) if state != "hover" else Color(0.4, 0.32, 0.15, 0.95)
		btn_style.border_color = Color(0.95, 0.8, 0.35)
		btn_style.set_border_width_all(2)
		btn_style.set_corner_radius_all(4)
		wake.add_theme_stylebox_override(state, btn_style)
	wake.pressed.connect(func() -> void: DungeonManager.flow.wake_up())
	column.add_child(wake)


## 튜토리얼 요청 패널의 모양 전환. plain = 실제 던전 패널 (배경 · 자리 1048,84 · 폭 184 · 기본 글꼴 크기), 아니면 튜토리얼 skin
func _use_plain_quest_look(plain: bool) -> void:
	if not tutorial_mode or _tut_skin == null or _plain_box_style == null:
		return
	if plain:
		_quest_box.position = Vector2(QUEST_OVERLAY_X, 84)
		_quest_box.custom_minimum_size = Vector2(184, 0)
		_quest_box.add_theme_stylebox_override("panel", _plain_box_style)
		_quest_text.custom_minimum_size = Vector2(168, 0)
		_quest_text.remove_theme_font_size_override("normal_font_size")
		_quest_text.remove_theme_font_size_override("bold_font_size")
		_quest_box.reset_size()  # 폭 254 → 184 로 줄 때 창 크기도 다시 맞춘다
	else:
		_quest_box.position = Vector2(1008, 76)
		_quest_box.custom_minimum_size = Vector2(254, 142)
		_quest_box.add_theme_stylebox_override("panel", _tut_skin)
		_quest_text.custom_minimum_size = Vector2(222, 0)
		_quest_text.add_theme_font_size_override("normal_font_size", 20)
		_quest_text.add_theme_font_size_override("bold_font_size", 20)


## 패널 제목 줄 (마을 판매 · 긴급 요청): 제목 · 구분선 · 가운데 시간. timer_text 가 비면 시간 줄을 숨긴다
func _show_head(title: String, timer_text: String, bg: Color) -> void:
	_head_label.text = title
	_head_label.visible = true
	_head_box.visible = true
	(_head_box.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = bg
	_head_div.visible = true
	_timer_label.text = timer_text
	_timer_label.visible = timer_text != ""
	_timer_gauge.visible = timer_text != ""


func _hide_head() -> void:
	_head_label.visible = false
	_head_box.visible = false
	_head_div.visible = false
	_timer_label.visible = false
	_timer_gauge.visible = false


## R02 제목 배경색 (대표 승인 후보색, 실제 화면 검증 전 확정값 아님)
const TITLE_BLUE := Color("#3E506A")  # 수면 · 휴식
const TITLE_RED := Color("#733B32")  # 긴급 요청
const TITLE_GREEN := Color("#4D5C36")  # 마을 판매


## 제목 전용 배경 영역 (패널 외곽은 그대로). 높이 32 로 세 패널이 같다
func _title_box(label: Label, bg: Color) -> PanelContainer:
	var box := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(4)
	box.add_theme_stylebox_override("panel", sb)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.custom_minimum_size = Vector2(160, 24)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	box.add_child(label)
	return box


## 공통 시간 게이지 (R01): 168×8, 숫자 아래. 색은 남은 비율로 (>50% 금색, 20~50% 주황, <20% 적색)
func _make_gauge() -> ProgressBar:
	var g := ProgressBar.new()
	g.show_percentage = false
	g.custom_minimum_size = Vector2(168, 8)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return g


func _set_gauge(g: ProgressBar, remaining: float, total: float) -> void:
	var t := maxf(total, 0.001)
	g.max_value = t
	g.value = clampf(remaining, 0.0, t)
	var ratio := g.value / t
	var col := Color("#D9AE65") if ratio > 0.5 else (Color("#E89A50") if ratio >= 0.2 else Color("#EF7770"))
	var fill := StyleBoxFlat.new()
	fill.bg_color = col
	fill.set_corner_radius_all(2)
	g.add_theme_stylebox_override("fill", fill)


## 1px 구분선 (좌우 16px · 상하 6px 여백, 기존 금색 테두리 계열 저대비). 마우스는 통과시킨다
func _make_divider() -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 16)
	m.add_theme_constant_override("margin_right", 16)
	m.add_theme_constant_override("margin_top", 6)
	m.add_theme_constant_override("margin_bottom", 6)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var line := ColorRect.new()
	line.custom_minimum_size = Vector2(0, 1)
	line.color = Color(0.95, 0.8, 0.35, 0.3)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(line)
	return m


## 키보드 포커스: 화면 안의 첫 버튼을 고른다 (Enter 로 누른다)
func _focus_first_button(node: Node) -> void:
	for c in node.get_children():
		if c is Button and not c.disabled:
			c.call_deferred("grab_focus")
			return


func _build_game_over() -> void:
	_game_over = ColorRect.new()
	_game_over.process_mode = Node.PROCESS_MODE_ALWAYS
	_game_over.color = Color(0, 0, 0, 0.85)
	_game_over.set_anchors_preset(Control.PRESET_FULL_RECT)
	_game_over.visible = false
	add_child(_game_over)
	# 가운데 한 열 (글자와 버튼이 같은 중심선)
	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.offset_top = 260
	column.alignment = BoxContainer.ALIGNMENT_BEGIN
	column.add_theme_constant_override("separation", 24)
	_game_over.add_child(column)
	_game_over_label = Label.new()
	_game_over_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_game_over_label)
	var again := Button.new()
	again.text = "새 게임"
	again.custom_minimum_size = Vector2(160, 48)
	again.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	again.pressed.connect(_new_game)
	column.add_child(again)
	_true_retry_btn = Button.new()
	_true_retry_btn.text = "다시 시도"
	_true_retry_btn.custom_minimum_size = Vector2(160, 48)
	_true_retry_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_true_retry_btn.visible = false
	_true_retry_btn.pressed.connect(_on_true_retry)
	column.add_child(_true_retry_btn)
	_ending_btn = Button.new()
	_ending_btn.text = "엔딩 보기"
	_ending_btn.custom_minimum_size = Vector2(160, 48)
	_ending_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_ending_btn.visible = false
	_ending_btn.pressed.connect(_play_game_over_ending)
	column.add_child(_ending_btn)


## 게임오버 G00 재생: 최초 획득은 4컷, 이후 반복은 마지막 1컷 (EndingPlayback 이 판단한다). 재생은 판정 · 지급을 다시 하지 않는다
func _play_game_over_ending() -> void:
	var first: bool = "G00" in _last_payload.get("endings", [])
	EndingPlayback.request = {"id": "G00", "source": "gameover", "full": first}
	get_tree().paused = false
	get_tree().change_scene_to_file(ENDING_SCENE)


## 새 게임: U1 · U2 · U3 진행 값을 모두 처음으로 되돌리고 씬을 다시 연다
func _new_game() -> void:
	# R3 QA-02: 진엔딩 절차 중 (INTRO 실패 · 재시도 포함) 에는 새 게임을 막는다. 버튼 · 직접 호출 모두 이 경로
	if EconomyManager.true_locked or TrueEnding.blocks_settlement(EconomyManager.true_phase):
		_game_over_label.text = "진엔딩 절차가 끝나지 않아 새 게임을 시작할 수 없습니다\n이어하기 또는 진엔딩 재시도를 진행해 주세요"
		_game_over.visible = true
		return
	if not _settled and not _bank_run()[2]:
		# 정산을 끝내지 못했다: 판을 다시 열지 않는다 (미정산 SP 보호). 같은 버튼으로 정산을 다시 시도한다
		_game_over_label.text = "정산을 저장하지 못해 새 게임을 시작할 수 없습니다\n판은 보존되었습니다. 저장 공간을 확인한 뒤 다시 눌러 주세요"
		_game_over.visible = true
		return
	get_tree().paused = false
	GameSession.continue_requested = false  # N6: 이어하기 플래그가 남아 새 게임이 저장을 읽지 않도록
	DungeonManager.reset_run()
	ItemManager.reset_run()
	EconomyManager.reset_run()
	SaveService.tutorial_done = false
	SaveService.village_visits = 0
	get_tree().reload_current_scene()
