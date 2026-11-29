# 상단 HUD (SP · 레벨 · EXP) 와 레벨업 증강 선택 (일시정지). 골드는 없다 (선반 · 칸 · 가방도 증강으로 얻는다)
class_name GrowthUi
extends CanvasLayer

var room: StorageRoom
var hud := Label.new()
var choice_panel := PanelContainer.new()
var _choice_box := VBoxContainer.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 2
	hud.position = Vector2(32, 12)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud)
	choice_panel.position = Vector2(440, 220)
	choice_panel.custom_minimum_size = Vector2(400, 0)
	choice_panel.add_theme_stylebox_override("panel", UiStyle.panel_box(0.96))
	choice_panel.add_child(_choice_box)
	choice_panel.hide()
	add_child(choice_panel)
	EconomyManager.exp_changed.connect(_on_exp_changed)
	EconomyManager.level_up.connect(_on_level_up)
	refresh_hud()


func _process(_delta: float) -> void:
	refresh_hud()


func refresh_hud() -> void:
	hud.text = "SP %d   Lv.%d   EXP %d / %d" % [EconomyManager.run_sp, EconomyManager.level, EconomyManager.exp_points, EconomyManager.exp_to_next()]


## 키보드 포커스: 처음 쓸 수 있는 버튼에 놓는다 (↑↓ 로 옮기고 Enter 로 고른다)
func _focus_first(box: Node) -> void:
	for c in box.get_children():
		if c is Button and not c.disabled:
			c.call_deferred("grab_focus")
			return


func show_choices() -> void:
	_clear(_choice_box)
	var choices := EconomyManager.draw_choices() if EconomyManager.pending_choices > 0 else []
	# 남은 선택이 없거나 모든 증강이 최대치면 닫는다
	if choices.is_empty():
		EconomyManager.pending_choices = 0
		choice_panel.hide()
		get_tree().paused = false
		return
	var title := Label.new()
	title.text = "레벨 업! 증강을 고르세요"
	_choice_box.add_child(title)
	for a: Dictionary in choices:
		var b := Button.new()
		b.name = "augment-%s-button" % a["id"]
		b.text = describe(a)
		b.pressed.connect(pick.bind(a["id"]))
		_choice_box.add_child(b)
	choice_panel.show()
	_focus_first(_choice_box)
	get_tree().paused = true


## 운반 배수는 다음 단계 (2배, 그다음 3배) 를 보여 준다
func describe(a: Dictionary) -> String:
	if a["id"] == "carry":
		return "운반배수 %d배" % (ItemManager.carry_multiplier + 1)
	return "%s: %s" % [a["name"], a["desc"]]


func pick(id: String) -> void:
	EconomyManager.choose_augment(id, ItemManager, room)
	show_choices()


func _clear(box: Node) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()


func _on_exp_changed(_level: int, _exp: int) -> void:
	refresh_hud()


func _on_level_up(_level: int) -> void:
	show_choices()
