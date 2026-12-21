## 정산 화면 전용 "아공간 조각 획득!" 영역 (FRAGMENT-01-02). 표시만 한다: 지급 · 저장 · 판정은 건드리지 않는다.
## 신규 지급 확정 조각만 받는다 (SaveService.last_granted_fragments). 1~5종을 기억 · 신뢰 · 열정 · 비밀 · 자유 순으로 가운데 정렬한다.
class_name FragmentGrantPanel
extends VBoxContainer

const ICON_DIR := "res://assets/art/ui/codex/"
const ICON_PX := 72
const ITEM_W := 130.0
const TITLE := "아공간 조각 획득!"
## 표시 순서 (기본 구현안)
const ORDER := ["F01", "F02", "F03", "F04", "F05"]

var _title: Label
var _row: HBoxContainer


func _init() -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 10)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_title = Label.new()
	_title.text = TITLE
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_title)
	_row = HBoxContainer.new()
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("separation", 16)
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_row)


## 신규 지급 조각을 표시한다. 표시한 개수를 돌려준다 (0 이면 영역을 숨긴다)
func show_grants(granted: Array) -> int:
	var list: Array = []
	for f in ORDER:
		if f in granted and not (f in list):
			list.append(f)
	clear()
	if list.is_empty():
		return 0
	for f in list:
		_row.add_child(_make_item(str(f)))
	visible = true
	return list.size()


## 영역을 비우고 숨긴다 (화면 종료 · 재진입 정리)
func clear() -> void:
	for c in _row.get_children():
		_row.remove_child(c)
		c.queue_free()
	visible = false


func shown_count() -> int:
	return _row.get_child_count()


func _make_item(id: String) -> Control:
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.custom_minimum_size = Vector2(ITEM_W, 0)
	box.add_theme_constant_override("separation", 4)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(ICON_PX, ICON_PX)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture = load(ICON_DIR + id.to_lower() + ".png") as Texture2D
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(icon)
	var name_label := Label.new()
	name_label.text = EndingCodex.fragment_name(id)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.custom_minimum_size = Vector2(ITEM_W, 0)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(name_label)
	return box
