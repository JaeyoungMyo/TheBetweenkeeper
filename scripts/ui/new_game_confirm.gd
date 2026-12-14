# 새 게임 확인창 (v0.19.0 UX-001). 기본 포커스는 취소. 연 직후 짧은 시간은 확정을 받지 않는다 (연 입력이 바로 승인되지 않게)
class_name NewGameConfirm
extends Control

signal confirmed
signal cancelled

const ARM_SECONDS := 0.25

var _body: Label
var _cancel: Button
var _ok: Button
var _armed := false
var _busy := false


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(520, 0)
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	panel.add_child(box)
	_body = Label.new()
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_body)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	box.add_child(row)
	_cancel = Button.new()
	_cancel.text = tr("취소")
	_cancel.pressed.connect(_on_cancel)
	row.add_child(_cancel)
	_ok = Button.new()
	_ok.text = tr("새 게임 시작")
	_ok.disabled = true
	_ok.pressed.connect(_on_ok)
	row.add_child(_ok)


func open(message: String) -> void:
	_body.text = message
	_armed = false
	_busy = false
	_ok.disabled = true
	visible = true
	if not is_inside_tree():
		return  # 트리 밖에서는 확정을 열지 않는다 (확정 버튼은 계속 잠금)
	_cancel.grab_focus()
	get_tree().create_timer(ARM_SECONDS, true).timeout.connect(func() -> void:
		_armed = true
		if visible:
			_ok.disabled = false)


func _on_cancel() -> void:
	if not visible:
		return
	visible = false
	cancelled.emit()


func _on_ok() -> void:
	if not visible or _busy or not _armed:
		return
	_busy = true
	_ok.disabled = true
	visible = false
	confirmed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		_on_cancel()
		get_viewport().set_input_as_handled()
