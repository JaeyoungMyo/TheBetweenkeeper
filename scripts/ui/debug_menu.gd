# F1 디버그 메뉴. 개발 빌드 전용. DebugHub (autoload) 가 전역으로 하나만 만든다 (장면마다 따로 만들지 않는다).
# 모든 장면에서 같은 목록을 보인다. 현재 장면에 필요한 객체 (창고 · 던전) 가 없는 기능은 안내만 하고 아무것도 하지 않는다.
class_name DebugMenu
extends CanvasLayer

static var handled_escape_frame := -1
## 지금 열려 있는 전역 메뉴 (없으면 null). 다른 화면의 입력 처리는 blocking() 으로 물러난다
static var current: DebugMenu
var _paused_by_us := false

## 현재 장면이 창고 (StorageRoom, 던전 포함) 일 때만 설정된다. 아니면 null
var room: StorageRoom
var panel := PanelContainer.new()
var _box := VBoxContainer.new()
var _grid: GridContainer
var _status := Label.new()
var _first_button: Button
var _reset_dialog := ConfirmationDialog.new()
## 엔딩 검수 진입 ID 순서 (데이터 기준 공식 제목은 EndingCodex.ending_name). T00 은 별도 진입 (start_true_debug)
const ENDING_QA_IDS := ["G00", "N00", "H01", "H02", "H03", "H04", "H05"]
const ENDING_QA_SCENE := "res://scenes/ending/ending.tscn"
const COL_W := 250.0


## 메뉴 (패널 · V2.2 창 · 확인 창) 가 하나라도 열려 있으면 true. 다른 화면은 입력을 넘기지 않는다
static func blocking() -> bool:
	return current != null and is_instance_valid(current) and (current.panel.visible or current._v22_panel.visible or current._scroll_panel.visible or current._reset_dialog.visible)


func _exit_tree() -> void:
	if current == self:
		current = null


func _ready() -> void:
	current = self
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	panel.position = Vector2(12, 40)
	# 1280x720 에서 잘리지 않도록 목록은 스크롤 안에 둔다 (2열)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(540, 560)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_box.add_theme_constant_override("separation", 6)
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_box)
	var wrap := VBoxContainer.new()
	wrap.add_child(scroll)
	_status.add_theme_color_override("font_color", Color(1, 0.8, 0.3))
	wrap.add_child(_status)
	panel.add_child(wrap)
	panel.hide()
	add_child(panel)
	_v22_init()
	_scroll_init()
	_banner.text = "DEBUG PLAY"
	_banner.modulate = Color(1, 0.8, 0.3, 0.8)
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_banner.offset_left = -130
	_banner.offset_top = -22
	_banner.hide()
	add_child(_banner)
	# 디버그 던전 시간 정지 안내 (PLAY-FIX-16-R01). F1 은 메뉴를 열 뿐이고 재개는 메뉴의 "시간" 버튼이다
	_frozen_hint.text = "시간 정지 중 (F1 메뉴에서 재개)"
	_frozen_hint.modulate = Color(1, 0.85, 0.35)
	_frozen_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frozen_hint.add_theme_color_override("font_outline_color", Color.BLACK)
	_frozen_hint.add_theme_constant_override("outline_size", 6)
	_frozen_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_frozen_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_frozen_hint.offset_left = -300
	_frozen_hint.offset_right = -12
	_frozen_hint.offset_top = -46
	_frozen_hint.offset_bottom = -22
	_frozen_hint.hide()
	add_child(_frozen_hint)
	_reset_dialog.title = "완전 초기화"
	_reset_dialog.dialog_text = "실제 세이브, SP, 영구 진행, 도감, 튜토리얼 · 프롤로그 표시가 모두 삭제됩니다.\n대표의 실제 세이브가 있는 상태에서는 실행하지 마세요."
	_reset_dialog.ok_button_text = "초기화 실행"
	_reset_dialog.cancel_button_text = "취소"
	_reset_dialog.confirmed.connect(full_reset)
	add_child(_reset_dialog)
	_build_menu()


func _process(_delta: float) -> void:
	_banner.visible = DebugPlay.active
	_frozen_hint.visible = DebugPlay.active and DebugClock.frozen() and get_tree().current_scene is StorageRoom
	_refresh_time_buttons()


## ---- 디버그 던전 시간 · 입고 · 요청 ----
var _time_btn: Button
var _auto_btn: Button
var _quest_btn: Button


## 시간 · 자동 이벤트 버튼에 지금 상태를 적는다 (디버그 던전이 아니면 안내만)
func _refresh_time_buttons() -> void:
	if _time_btn == null:
		return
	if _quest_btn != null:
		_quest_btn.text = "요청 시간: 흐름 → 정지하기" if DebugClock.quest_clock else "요청 시간: 정지 → 흐르게 하기"
	if not DebugClock.active:
		_time_btn.text = "시간 (디버그 던전에서만)"
		_auto_btn.text = "자동 이벤트 (디버그 던전에서만)"
		return
	_time_btn.text = "시간: 정지 중 → 재개하기" if DebugClock.held else "시간: 재개 중 → 정지하기"
	_auto_btn.text = "재개 시 자동 이벤트: 켬 → 끄기" if DebugClock.auto_events else "재개 시 자동 이벤트: 끔 → 켜기"


func _toggle_time() -> void:
	if not DebugClock.active:
		_notice("디버그 던전에서만 쓸 수 있습니다")
		return
	DebugClock.set_held(not DebugClock.held)
	_show_time()


func _toggle_quest_clock() -> void:
	if not DebugClock.active:
		_notice("디버그 던전에서만 쓸 수 있습니다")
		return
	DebugClock.quest_clock = not DebugClock.quest_clock
	_notice("요청 제한시간: %s (던전 시계는 %s)" % ["흐름" if DebugClock.quest_clock else "정지", "정지" if DebugClock.held else "재개"])


## 단계 직접 진입 (전투 사이). 실제 전투 · 수면 시작 경로를 쓴다
func _enter_stage(stage: String) -> void:
	if not _need_room():
		return
	var ui := room.find_child("DungeonUi", true, false) as DungeonUi
	if ui == null:
		_notice("이 장면에서는 단계를 넘길 수 없습니다")
		return
	var reason := ui.debug_enter(stage)
	_notice(reason if reason != "" else "직접 진입했습니다: %s" % stage)


## 판 끝내기. final 은 마지막 던전으로 맞춘 뒤 클리어 (정산 · 엔딩 판정까지 실제 경로)
func _end_run(kind: String) -> void:
	if not _need_room():
		return
	var ui := room.find_child("DungeonUi", true, false) as DungeonUi
	if ui == null:
		_notice("이 장면에서는 판을 끝낼 수 없습니다")
		return
	if kind == "final":
		DungeonManager.flow.dungeon_no = DungeonManager.LAST_DUNGEON
		kind = "clear"
	var reason := ui.debug_end(kind)
	_notice(reason if reason != "" else "판 끝내기: %s" % kind)


func _toggle_auto() -> void:
	if not DebugClock.active:
		_notice("디버그 던전에서만 쓸 수 있습니다")
		return
	DebugClock.auto_events = not DebugClock.auto_events
	_show_time()


func _show_time() -> void:
	var state := "던전 없음"
	if DebugClock.active:
		state = DungeonFlow.State.keys()[DungeonManager.flow.state]
	_notice("%s · 단계: %s" % [DebugClock.time_text(), state])


## 단계 수동 진행 (전투 종료 · 다음 전투 시작)
func _advance() -> void:
	if not _need_room():
		return
	var ui := room.find_child("DungeonUi", true, false) as DungeonUi
	if ui == null:
		_notice("이 장면에서는 단계를 넘길 수 없습니다")
		return
	var reason := ui.debug_advance()
	_notice(reason if reason != "" else "단계를 넘겼습니다")


## 일반 · 보스 보상 입고: 전투 종료 입고와 같은 신호 (DungeonManager.intake_ready) 를 보낸다
func _intake_normal(boss: bool) -> void:
	if not _need_room():
		return
	var cfg: Dictionary = DungeonManager.flow.config
	if cfg.is_empty():
		_notice("던전이 아직 시작되지 않았습니다")
		return
	var n := DungeonRules.roll_intake(DungeonManager.rng, int(cfg["intake_min"]), int(cfg["intake_max"]))
	if boss:
		n = int(round(n * float(cfg.get("boss_intake_mul", 1.0))))
	DungeonManager.intake_ready.emit(n, [])
	_notice("입고 %d개 (%s)" % [n, "보스 보상" if boss else "일반"])


## ---- 주문서 8종 패널 (02 아이템 및 요청 하위 메뉴) ----
var _scroll_panel := PanelContainer.new()
var _scroll_box := VBoxContainer.new()
var _scroll_status := Label.new()


func _scroll_init() -> void:
	_scroll_panel.position = Vector2(20, 40)
	var wrap := VBoxContainer.new()
	var close_btn := Button.new()
	close_btn.text = "닫기 (ESC)"
	close_btn.pressed.connect(_scroll_close)
	wrap.add_child(close_btn)
	wrap.add_child(_scroll_status)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(560, 480)
	_scroll_box.custom_minimum_size.x = 540
	scroll.add_child(_scroll_box)
	wrap.add_child(scroll)
	_scroll_panel.add_child(wrap)
	_scroll_panel.hide()
	add_child(_scroll_panel)


func _scroll_toggle() -> void:
	panel.hide()
	_scroll_panel.show()
	_scroll_rebuild()


func _scroll_close() -> void:
	_scroll_panel.hide()
	panel.show()


func _scroll_rebuild() -> void:
	for c in _scroll_box.get_children():
		c.queue_free()
	for e: Dictionary in ScrollEffects.EFFECTS:
		var id := str(e["id"])
		var row := HBoxContainer.new()
		var info := Label.new()
		var kind := "지속" if e["kind"] == "timed" else "즉시"
		var on := MagicService.is_active_effect(id)
		info.text = "[%s] %s (%s)%s" % [kind, e["name"], id, "  · 적용 중" if on else ""]
		info.custom_minimum_size.x = 300
		info.add_theme_color_override("font_color", Color(0.6, 1.0, 0.6) if on else Color(0.95, 0.95, 0.95))
		var apply_btn := Button.new()
		apply_btn.text = "적용"
		apply_btn.pressed.connect(_scroll_apply.bind(id))
		var off_btn := Button.new()
		off_btn.text = "해제"
		off_btn.disabled = e["kind"] != "timed" or not on
		off_btn.tooltip_text = "즉시 효과는 해제 대상이 아님" if e["kind"] != "timed" else "지속 효과 해제"
		off_btn.pressed.connect(_scroll_remove.bind(id))
		row.add_child(info)
		row.add_child(apply_btn)
		row.add_child(off_btn)
		_scroll_box.add_child(row)


func _scroll_apply(id: String) -> void:
	if not _need_room():
		return
	room.debug_apply_scroll(id)
	_scroll_status.text = "적용: %s" % id
	_scroll_rebuild()


func _scroll_remove(id: String) -> void:
	var ok := MagicService.remove_effect(id)
	_scroll_status.text = ("해제: %s" % id) if ok else ("해제할 지속 효과 없음: %s" % id)
	_scroll_rebuild()


func _urgent_request() -> void:
	if not _need_room():
		return
	var reason := DungeonManager.debug_spawn_quest()
	_notice(reason if reason != "" else "긴급 요청을 발생시켰습니다")


func _force_quest(kind: String) -> void:
	if not _need_room():
		return
	var reason := DungeonManager.debug_force_quest(kind)
	_notice(reason if reason != "" else "요청 %s 연출을 확인했습니다 (실제 판정 아님)" % ("실패" if kind == "failed" else "성공"))


## 장면이 바뀌면 호출 (DebugHub). 창고 · 던전이면 room 을 잡고, 메뉴 · 보조 창은 닫는다
func on_scene_changed(scene: Node) -> void:
	room = scene as StorageRoom
	panel.hide()
	_v22_panel.hide()
	_scroll_panel.hide()
	_reset_dialog.hide()
	_status.text = ""
	_sync_pause()


## 기능 목록 (엔딩 검수 그룹에 T00 · 에필로그 포함)
func _build_menu() -> void:
	_group("01 게임 진행")
	_add("디버그 던전 시작 (새 판)", start_debug_dungeon, "SP 300, 바닥 아이템 8개로 새 판")
	_add("테스트 종료 (메인 메뉴)", _end_debug_play, "일반 데이터로 메인 메뉴")
	_add("상인 방문 열기", village_visit, "창고 · 던전 장면에서만")
	_add("쓰러짐 발생 (낙하 테스트)", collapse_test, "창고 · 던전 장면에서만")
	_quest_btn = _add("요청 시간", _toggle_quest_clock, "디버그 던전 전용. 던전 시계는 정지한 채 요청 제한시간만 흐르게 한다 (D06)")
	_add("일반 전투 직접 진입", func() -> void: _enter_stage("battle"), "전투 사이에서만. 다음 일반 전투를 바로 시작")
	_add("보스전 직접 진입", func() -> void: _enter_stage("boss"), "전투 사이에서만. 던전의 마지막 전투 (보스전) 를 바로 시작")
	_add("휴식 직접 진입", func() -> void: _enter_stage("rest"), "전투 사이에서만. 수면 (휴식) 을 시작 (Enter 로 깨움)")
	_add("던전 클리어 (다음 던전)", func() -> void: _end_run("clear"), "현재 전투를 마지막 전투로 끝냄 (실제 전투 종료 · 완료 경로)")
	_add("최종 클리어 (정산)", func() -> void: _end_run("final"), "마지막 던전 클리어로 처리 → 실제 엔딩 판정 · 정산 화면")
	_add("게임오버 (정산)", func() -> void: _end_run("gameover"), "바닥 한도 초과와 같은 실제 게임오버 경로 → 정산 화면")
	_time_btn = _add("시간", _toggle_time, "디버그 던전 전용. 정지 중에는 전투 · 쉬는 시간 · 요청 제한시간 · 수면이 멈춘다 (이동 · 조작은 가능)")
	_auto_btn = _add("자동 이벤트", _toggle_auto, "재개했을 때 입고 · 자동 요청 · 단계 자동 전환을 다시 허용할지")
	_add("시간 상태 표시", _show_time, "정지 · 재개, 자동 이벤트, 던전 단계")
	_add("단계 진행 (전투 종료 · 다음 전투)", _advance, "전투 중이면 종료해 입고 단계로, 전투 사이면 다음 전투를 시작 (자동과 같은 경로)")
	_group("02 아이템 및 요청")
	_add("아이템 1개 생성", func() -> void: spawn(1), "창고 · 던전 장면에서만")
	_add("아이템 10개 생성", func() -> void: spawn(10), "창고 · 던전 장면에서만")
	_add("가방 +1", func() -> void: ItemManager.upgrade_bag())
	_add("퀘스트 발생", quest_test, "창고 · 던전 장면에서만")
	_add("바닥 아이템 모두 제거", clear_floor, "창고 · 던전 장면에서만")
	_add("바닥 기준 직전까지 채우기", fill_floor_to_limit, "창고 · 던전 장면에서만")
	_add("주문서 8종 테스트 ▸", _scroll_toggle, "주문서 8종을 골라 적용하거나 지속 효과를 해제 (실제 발동 경로)")
	_add("일반 입고 (던전 기준 개수)", func() -> void: _intake_normal(false), "전투 종료 입고와 같은 경로 (DungeonManager.intake_ready)")
	_add("보스 보상 입고 (보스 배율)", func() -> void: _intake_normal(true), "보스 전투 종료 입고 배율을 적용")
	_add("긴급 요청 발생 (중복 차단)", _urgent_request, "전투 중에만. 이미 진행 중이면 발생하지 않고 사유를 표시")
	_add("요청 성공 연출 확인", func() -> void: _force_quest("success"), "결과 연출 검증용. 실제 전달 판정이 아님")
	_add("요청 실패 연출 확인", func() -> void: _force_quest("failed"), "쓰러짐 실패 처리 경로를 그대로 탄다 (결과 연출 검증용)")
	_group("03 성장 및 증강")
	_add("SP +20", func() -> void: EconomyManager.add_run_sp(20))
	_add("스킬 포인트 +100 (영구)", func() -> void: get_tree().root.get_node("MetaService").bank(100, randi() + 1))
	_add("증강 테스트 (V2.2)", _v22_toggle, "증강 카드 목록 창")
	_add("증강 선택창 열기", open_growth_offer, "던전 끝 제안 · 창고 장면에서만")
	_group("04 도감 검수")
	_add("도감 모두 채우기", fill_codex_all, "아이템 · 주문서 · 스킬 · 증강 · 엔딩 · 기억 조각 (영구 저장)")
	_add("엔딩 모두 해금 (임시)", func() -> void: EndingCodex.debug_all_unlocked = true, "메모리 전용 · 재시작 시 초기화")
	_group("05 엔딩 검수")
	_build_ending_qa()
	_group("06 데이터 관리")
	_add("완전 초기화", _confirm_reset, "실제 세이브 · 영구 진행 삭제 (확인 창)")


func _group(title: String) -> void:
	var head := Label.new()
	head.text = "▌ %s" % title
	head.add_theme_color_override("font_color", Color(1, 0.8, 0.3))
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(head)
	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 4)
	_box.add_child(_grid)


func _add(text: String, action: Callable, tip := "") -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(COL_W, 0)
	b.tooltip_text = tip if tip != "" else text
	b.pressed.connect(func() -> void:
		action.call()
		_sync_pause()
		if room != null and is_instance_valid(room):
			room.refresh())
	_grid.add_child(b)
	if _first_button == null:
		_first_button = b
	return b


## 현재 장면에 창고 · 던전이 없으면 안내만 하고 false
func _need_room() -> bool:
	if room == null or not is_instance_valid(room):
		room = _find_room()
	if room != null:
		return true
	_notice("이 장면에서는 쓸 수 없습니다 (창고 · 던전에서 사용)")
	return false


## 현재 장면 (또는 루트 아래) 에서 창고 · 던전 방을 찾는다. 없으면 null
func _find_room() -> StorageRoom:
	var scene := get_tree().current_scene as StorageRoom
	if scene != null:
		return scene
	for c in get_tree().root.get_children():
		if c is StorageRoom and is_instance_valid(c):
			return c
	return null


func _notice(text: String) -> void:
	_status.text = text


## ---- 엔딩 검수 ----
func _build_ending_qa() -> void:
	for id in ENDING_QA_IDS:
		var label := "%s · %s" % [id, EndingCodex.ending_name(id)]
		_add(label, enter_ending.bind(id), "실제 엔딩 연출로 진입 (도감 기록 반영)")
	_add("T00 · %s (전반부부터)" % EndingCodex.ending_name("T00"), start_true_debug, "해금 없이 T00 전반부부터. 창고 중간 → 배달구 → 후반부 (실제 흐름). 판 · 저장 · 도감 기록은 디버그 격리")
	_add("에필로그 (검수)", open_epilogue_debug, "해금 · 감상 기록과 무관. ESC · 클릭으로 끝나면 메인 메뉴")


## 엔딩 검수 진입 (대표 승인: 엔딩을 보면 도감에 기록한다). 판정 · 조건 · 우선순위는 건드리지 않는다.
## 도감 기록은 실제 메타 지급 경로 (MetaService.bank 의 grants) 로 저장한다 (중복 기록 없음).
## 재생 source: G00 은 정상 게임오버 (크레딧 없음), 그 밖의 엔딩은 정상 판 클리어 (source clear, 크레딧 표시)
func enter_ending(id: String) -> void:
	if not _record_codex(id):
		_notice("엔딩 기록 저장에 실패했습니다: %s" % id)
		return
	var source := "gameover" if id == "G00" else "clear"
	EndingPlayback.request = {"id": id, "source": source, "full": true}
	get_tree().paused = false
	get_tree().change_scene_to_file(ENDING_QA_SCENE)


## 도감 기록 (검수 진입 공통): 실제 메타 지급 경로 (MetaService.bank) 로 엔딩 ID 를 한 번만 넣고 저장한다. 디버그 격리 밖에서 호출한다
func _record_codex(id: String) -> bool:
	var meta: Node = get_tree().root.get_node("MetaService")
	var run_id := Time.get_unix_time_from_system() * 1000 + randi() % 1000 + 1
	var ok: bool = meta.bank(0, run_id, 0, false, {"endings": [id]})
	return ok or id in meta.codex_endings


## T00 검수 진입: 실제 진엔딩 전반부 (INTRO 저장 → CUT01~04) 와 같은 함수를 쓴다. 디버그 격리 (메모리 저장) 안에서만 돈다
## 대표 승인: T00 을 보면 도감에 기록한다 (격리 시작 전에 기록해야 테스트 종료 때 되돌려지지 않는다)
## 전반부 뒤에는 기존 흐름 (REQUEST 저장 → 창고 요청 모드 → 배달구 → 확정 · 정산 → 후반부) 을 그대로 탄다.
## 자격 · 정산 지급은 만들지 않는다 (DebugPlay 가 정산 지급을 막고 끝날 때 영구 데이터를 되돌린다). 도감 기록은 위 _record_codex 로만 남긴다
func start_true_debug() -> void:
	if not _record_codex("T00"):
		_notice("T00 기록 저장에 실패했습니다")
		return
	DebugPlay.enter()
	DebugClock.enter()
	DungeonManager.reset_run()
	ItemManager.reset_run()
	EconomyManager.reset_run()
	EconomyManager.true_plan = TrueEnding.build_plan(EconomyManager.run_id, EconomyManager.run_sp, EconomyManager.run_rebirth, [])
	EconomyManager.true_locked = false
	if not TrueEnding.begin_intro_save():
		_notice("T00 전반부 저장에 실패했습니다 (디버그)")
		return
	EndingPlayback.request = {"id": "T00", "source": "true_intro", "special": false, "full": false, "part": "a"}
	GameSession.continue_requested = false
	get_tree().paused = false
	get_tree().change_scene_to_file(ENDING_QA_SCENE)


## 에필로그 검수: 재생 로직 (ending.gd _start_epilogue) 을 그대로 쓴다 (source epilogue). 보면 감상 기록 (epilogue_seen) 을 남긴다
func open_epilogue_debug() -> void:
	if EndingPlayback.epilogue().is_empty():
		_notice("에필로그 컷 파일이 없어 재생할 수 없습니다")
		return
	# 대표 승인: 에필로그를 보면 감상 기록을 남긴다 (에필로그 해금은 T00 기록으로 열린다)
	var meta: Node = get_tree().root.get_node("MetaService")
	if not _record_codex("T00"):
		_notice("T00 기록 저장에 실패했습니다")
		return
	meta.epilogue_seen = true
	meta.save_meta()
	EndingPlayback.request = {"id": EndingPlayback.EPILOGUE_ID, "source": "epilogue", "special": false, "full": true}
	get_tree().paused = false
	get_tree().change_scene_to_file(ENDING_QA_SCENE)


## ---- 창고 · 던전 안 기능 (room 이 있을 때만) ----
func village_visit() -> void:
	if not _need_room():
		return
	var dungeon_ui := room.find_child("DungeonUi", true, false)
	if dungeon_ui == null:
		_notice("이 장면에서는 상인 방문을 열 수 없습니다")
		return
	dungeon_ui._on_village_visit()


func collapse_test() -> void:
	if not _need_room():
		return
	DungeonManager.hero_collapsed.emit(DungeonManager.failures.count + 1)


func quest_test() -> void:
	_urgent_request()


func spawn(count: int) -> void:
	if not _need_room():
		return
	for i in count:
		var id: String = room.ITEM_IDS.pick_random()
		room.add_item(load("res://data/items/%s.tres" % id), room.player.feet_position())


func clear_floor() -> void:
	if not _need_room():
		return
	for item: ItemInstance in ItemManager.items.values():
		if item.state == ItemInstance.State.INCOMING:
			ItemManager.mark_sold(item)


## 바닥 아이템을 기준 (40 + 증강 + 스킬) 바로 아래까지 채운다 (한 개 더 생기면 게임오버)
func fill_floor_to_limit() -> void:
	if not _need_room():
		return
	var need := DungeonManager.floor_limit() - 1 - DungeonManager.floor_count()
	for i in maxi(0, need):
		var id: String = room.ITEM_IDS.pick_random()
		var item = room.add_item(load("res://data/items/%s.tres" % id), room.player.feet_position())
		item.state = ItemInstance.State.INCOMING


## 증강 선택창 (던전 끝 제안) 을 연다. 고르거나 넘기면 그냥 닫힌다 (판 정산은 하지 않는다)
func open_growth_offer() -> void:
	if not _need_room() or room.growth == null:
		return
	EconomyManager.refresh_offers()
	if EconomyManager.offers.is_empty():
		_notice("제안할 증강이 없습니다")
		return
	panel.hide()
	room.growth.open_run_end(Callable())


## ---- 도감 · 데이터 ----
## 도감을 모두 채운다. 이미 있는 항목은 그대로 두고 빠진 것만 넣은 뒤 한 번 저장한다
func fill_codex_all() -> void:
	var meta: Node = get_tree().root.get_node("MetaService")
	for f in DirAccess.get_files_at("res://data/items"):
		var file := f.trim_suffix(".remap")
		if not file.ends_with(".tres"):
			continue
		var d: Variant = load("res://data/items/" + file)
		if d is ItemData and String(d.item_id) != "" and not (String(d.item_id) in meta.codex_items):
			meta.codex_items.append(String(d.item_id))
	for s: Dictionary in meta.SKILLS:
		if not (str(s["id"]) in meta.codex_skills):
			meta.codex_skills.append(str(s["id"]))
	for e: Dictionary in ScrollEffects.EFFECTS:
		if not (str(e["id"]) in meta.codex_scrolls):
			meta.codex_scrolls.append(str(e["id"]))
	for a: Dictionary in AugmentV22Round.cards():
		if not (str(a["id"]) in meta.codex_augments):
			meta.codex_augments.append(str(a["id"]))
	for id in EndingCodex.ENDING_ORDER:
		if not (id in meta.codex_endings):
			meta.codex_endings.append(id)
	for id in EndingCodex.FRAGMENT_ORDER:
		if not (id in meta.ending_fragments):
			meta.ending_fragments.append(id)
	meta.save_meta()


## 완전 초기화 확인 창 (취소가 기본 선택)
func _confirm_reset() -> void:
	_reset_dialog.popup_centered()
	_reset_dialog.get_cancel_button().grab_focus()
	_sync_pause()


## 완전 초기화: 영구 진행 (포인트 · 스킬 · 환생 · 도감 · 적립), 저장, 튜토리얼 완료 · 프롤로그 시청 표시를 모두 지우고 메인 메뉴로 간다
func full_reset() -> void:
	# 테스트 모드 (디버그 던전) 안에서 눌러도 영구 데이터가 실제로 초기화되도록 먼저 테스트 모드를 끝낸다.
	# 끝내지 않으면 파일은 그대로 남고, 테스트 모드 종료 때 옛 도감이 되돌아온다 (TUT-PLAY-01-02-R04)
	DebugPlay.end()
	MetaService.reset_all()
	EndingCodex.clear_debug_unlock()  # 엔딩 임시 해금도 함께 해제 (메모리 전용 상태)
	SaveService.delete_save()
	SaveService.clear_tutorial_done()
	SaveService.clear_prologue_seen()
	DungeonManager.reset_run()
	ItemManager.reset_run()
	EconomyManager.reset_run()
	GameSession.continue_requested = false
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


## 디버그 던전: 새 판을 시작한다 (세이브를 지우고 진행 값을 처음으로)
func start_debug_dungeon() -> void:
	DebugPlay.enter()  # 실제 세이브 · 영구 데이터는 건드리지 않는다 (메모리 테스트 모드)
	DebugClock.enter()  # 디버그 던전은 시간 정지 (기본) · 자동 이벤트 끔으로 시작한다
	DungeonManager.reset_run()
	ItemManager.reset_run()
	EconomyManager.reset_run()
	GameSession.continue_requested = false
	GameSession.debug_dungeon = true
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/game/game.tscn")


func _end_debug_play() -> void:
	DebugPlay.end()
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


## ---- 열기 · 닫기 · 입력 ----
## F1 토글, ESC 닫기. 메뉴가 열려 있으면 키 입력은 메뉴가 먼저 받고 아래 화면으로 넘기지 않는다.
## 확인 창이 떠 있으면 확인 창이 입력을 받는다.
func _shortcut_input(event: InputEvent) -> void:
	if not OS.is_debug_build():
		return
	if _reset_dialog.visible:
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	var open := panel.visible or _v22_panel.visible or _scroll_panel.visible
	# 실제 키 (physical) 를 먼저 본다. 키 코드가 없는 입력은 keycode 로 본다
	var code: Key = key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
	if code == KEY_F1:
		_v22_panel.hide()
		_scroll_panel.hide()
		if open:
			panel.hide()
		else:
			_open_base()
	elif code == KEY_ESCAPE and open:
		handled_escape_frame = Engine.get_process_frames()
		if _scroll_panel.visible:
			_scroll_close()
		elif _v22_panel.visible:
			_close_v22()
		else:
			panel.hide()
	elif open:
		pass  # 메뉴가 열린 동안 나머지 키는 아래 화면 (Enter · 이동 등) 으로 넘기지 않는다
	else:
		return
	_sync_pause()
	get_viewport().set_input_as_handled()


## 메뉴가 열리면 게임을 멈춘다 (이동 · 타이머 · 입력 폴링 차단). 닫히면 우리가 멈춘 경우에만 풀어 준다.
## 이미 일시정지 상태 (일시정지 메뉴 등) 였다면 건드리지 않는다
func _sync_pause() -> void:
	var tree := get_tree()
	if blocking():
		if not tree.paused:
			tree.paused = true
			_paused_by_us = true
	elif _paused_by_us:
		tree.paused = false
		_paused_by_us = false


func _open_base() -> void:
	_status.text = ""
	panel.show()
	if _first_button != null:
		_first_button.call_deferred("grab_focus")


## ---- V2.2 증강 테스트 창 (디버그 빌드 전용, 기능 위주) ----
const V22_FAMILY_ORDER := ["move", "carry", "sort", "deliver", "magic", "crisis"]
const V22_FAMILY_NAMES := {"move": "이동", "carry": "운반", "sort": "정리", "deliver": "배송", "magic": "마법", "crisis": "위기"}
const V22_RARITY_NAMES := {"normal": "일반", "rare": "희귀", "epic": "전설"}
const V22_RARITY_COLORS := {"normal": Color(0.9, 0.9, 0.9), "rare": Color(0.4, 0.7, 1.0), "epic": Color(0.8, 0.5, 1.0)}

var _v22_panel := PanelContainer.new()
var _v22_box := VBoxContainer.new()
var _v22_held := Label.new()
var _v22_status := Label.new()
var _banner := Label.new()
var _frozen_hint := Label.new()


func _v22_init() -> void:
	_v22_panel.position = Vector2(20, 40)
	var wrap := VBoxContainer.new()
	var close_btn := Button.new()
	close_btn.text = "닫기 (ESC)"
	close_btn.pressed.connect(_close_v22)
	wrap.add_child(close_btn)
	wrap.add_child(_v22_held)
	var clear_btn := Button.new()
	clear_btn.text = "보유 증강 전부 해제 (이번 판 테스트 초기화)"
	clear_btn.pressed.connect(func() -> void:
		EconomyManager.debug_v22_clear()
		_v22_status.text = "보유 증강을 모두 해제했습니다"
		_v22_rebuild())
	wrap.add_child(clear_btn)
	wrap.add_child(_v22_status)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(620, 480)
	_v22_box.custom_minimum_size.x = 600
	scroll.add_child(_v22_box)
	wrap.add_child(scroll)
	_v22_panel.add_child(wrap)
	_v22_panel.hide()
	add_child(_v22_panel)


func _v22_toggle() -> void:
	panel.hide()
	_v22_panel.show()
	_v22_rebuild()


func _close_v22() -> void:
	_v22_panel.hide()
	panel.show()


func _v22_reason(id: String) -> String:
	match id:
		"A01":
			return "필요 조건: 대시 외 수동 쿨타임 스킬 1개 이상"
		"A04":
			return "필요 조건: 수동 스킬 2종 이상 (대시 제외)"
		"A07":
			return "필요 조건: 마법 1종 이상 (대시 제외)"
	return "필요 조건 미충족"


func _v22_grant(id: String) -> void:
	var r: Dictionary = EconomyManager.debug_v22_grant(id)
	_v22_status.text = ("획득: %s" % id) if r["ok"] else ("실패 (%s): %s" % [id, r["reason"]])
	_v22_rebuild()


func _v22_rebuild() -> void:
	for c in _v22_box.get_children():
		c.queue_free()
	var held: Array = EconomyManager.augments.keys()
	_v22_held.text = "보유 (%d): %s" % [held.size(), ", ".join(held)]
	var blocked: Array = EconomyManager.v22_blocked()
	for family in V22_FAMILY_ORDER:
		var head := Label.new()
		head.text = "■ %s" % V22_FAMILY_NAMES[family]
		_v22_box.add_child(head)
		for card: Dictionary in AugmentV22Round.cards():
			if str(card["family"]) != family:
				continue
			var id := str(card["id"])
			var rarity := str(card["rarity"])
			var row := HBoxContainer.new()
			var info := Label.new()
			info.text = "[%s] %s (%s)\n%s" % [V22_RARITY_NAMES.get(rarity, rarity), card["name"], id, card["desc"]]
			info.add_theme_color_override("font_color", V22_RARITY_COLORS.get(rarity, Color.WHITE))
			info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			info.custom_minimum_size.x = 460
			var btn := Button.new()
			if EconomyManager.augments.has(id):
				btn.text = "보유"
				btn.disabled = true
			elif blocked.has(id):
				btn.text = "불가"
				btn.disabled = true
			else:
				btn.text = "획득"
			btn.pressed.connect(_v22_grant.bind(id))
			row.add_child(info)
			row.add_child(btn)
			_v22_box.add_child(row)
			if not EconomyManager.augments.has(id) and blocked.has(id):
				var why := Label.new()
				why.text = "  ↳ " + _v22_reason(id)
				_v22_box.add_child(why)
