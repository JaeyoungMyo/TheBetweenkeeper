# 새 게임 확인창 (v0.19.0 UX-001 · P1-03 · P2-01). 기본 포커스는 취소.
# 열려 있는 동안 키보드 포커스는 확인창 안의 버튼 사이에서만 움직이고, 화면 전체가 마우스를 막는다 (배경 메뉴 입력 차단).
# 연 직후 짧은 시간은 확정을 받지 않는다 (연 입력이 바로 승인되지 않게). 열 때마다 세대를 올려 이전 열기의 타이머를 무시한다.
class_name NewGameConfirm
extends Control

signal confirmed
signal cancelled

const ARM_SECONDS := 0.25

var _frame: PopupFrame
var _body: Label
var _title: Label
var _cancel: Button
var _ok: Button
var _armed := false
var _busy := false
var _generation := 0


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var dim := ColorRect.new()
	dim.color = PopupStyle.DIM
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	# 패널의 중심을 화면 중심에 둔다: 중앙 앵커 + 양쪽으로 자라게 한다 (좌상단을 중앙에 두면 전체가 치우친다)
	_frame = PopupFrame.new()
	_frame.set_anchors_preset(Control.PRESET_CENTER)
	_frame.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_frame.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_frame)
	_title = _frame.title_label
	_body = _frame.body_label
	_cancel = Button.new()
	_cancel.text = tr("취소")
	_cancel.pressed.connect(_on_cancel)
	_frame.add_button(_cancel, "secondary")
	_ok = Button.new()
	_ok.text = tr("새 게임 시작")
	_ok.disabled = true
	_ok.pressed.connect(_on_ok)
	_frame.add_button(_ok, "danger")


## warning: 데이터 포기를 동반하는 확인 (중요 경고 디자인). false 면 일반 확인 디자인
func open(message: String, title := "", ok_text := "", warning := true) -> void:
	_generation += 1
	var gen := _generation
	# 제목을 주지 않은 새 게임 확인은 "새 게임 시작" (언어 전환은 Label 이 자동 번역)
	_frame.set_header(title if title != "" or not warning else "새 게임 시작", warning)
	PopupStyle.skin(_ok, "danger" if warning else "primary")
	_ok.text = ok_text if ok_text != "" else tr("새 게임 시작")
	_body.text = message
	_armed = false
	_busy = false
	_ok.disabled = true
	visible = true
	_frame.recenter()
	_frame.recenter.call_deferred()
	if not is_inside_tree():
		return  # 트리 밖에서는 확정을 열지 않는다 (확정 버튼은 계속 잠금)
	_cancel.grab_focus()
	get_tree().create_timer(ARM_SECONDS, true).timeout.connect(func() -> void:
		if gen != _generation or not visible:
			return  # 그 사이 닫히거나 다시 열렸다: 이 타이머는 무시
		_armed = true
		_ok.disabled = false)


func _on_cancel() -> void:
	if not visible:
		return
	visible = false
	_generation += 1
	cancelled.emit()


func _on_ok() -> void:
	if not visible or _busy or not _armed:
		return
	_busy = true
	_ok.disabled = true
	visible = false
	_generation += 1
	confirmed.emit()


## 열려 있는 동안의 키 입력: 포커스 이동은 확인창 버튼 사이에서만 한다. 배경 메뉴는 받지 못하게 먼저 처리한다
func _input(event: InputEvent) -> void:
	if DebugMenu.blocking():
		return  # 전역 디버그 메뉴가 열려 있으면 이 화면은 입력을 받지 않는다
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		_on_cancel()
		get_viewport().set_input_as_handled()
		return
	var step := 0
	if event.is_action_pressed("ui_focus_next") or event.is_action_pressed("ui_right") or event.is_action_pressed("ui_down"):
		step = 1
	elif event.is_action_pressed("ui_focus_prev") or event.is_action_pressed("ui_left") or event.is_action_pressed("ui_up"):
		step = -1
	var owner := get_viewport().gui_get_focus_owner()
	if owner == null or not is_ancestor_of(owner):
		_move_focus(0)  # 포커스가 밖에 있으면 취소로 되돌린다
	if step != 0:
		_move_focus(step)
		get_viewport().set_input_as_handled()


func _move_focus(step: int) -> void:
	var items: Array[Button] = [_cancel]
	if not _ok.disabled:
		items.append(_ok)
	var owner := get_viewport().gui_get_focus_owner()
	var index := items.find(owner)
	if index == -1:
		items[0].grab_focus()
		return
	items[posmod(index + step, items.size())].grab_focus()
