# 액티브 스킬 칸 (화면 오른쪽 아래): 배운 액티브 스킬 (대시 · 같은 아이템 찾기 · 자동 줍기 · 자동 정리) 을 아이콘 + 단축키로 보여 주고,
# 쿨타임은 주문서 효과 아이콘처럼 원형 호와 남은 초로 보여 준다. 마우스로 칸을 누르면 그 스킬을 쓴다
class_name ActiveSkillBar
extends Control

const SLOT := Vector2(56, 56)
const GAP := 8.0
## 오른쪽 아래 기준점 (화면 1280 x 720, 진행 바 오른쪽 빈자리)
const RIGHT_BOTTOM := Vector2(1268, 710)
## 스킬 id -> 입력 액션 (단축키 표시용), 아이콘 종류
const SKILLS := [
	{"id": "dash", "action": "dash", "icon": "dash"},
	{"id": "find_same", "action": "find_same", "icon": "find_same"},
	{"id": "auto_pick", "action": "auto_pick", "icon": "auto_pick"},
	{"id": "auto_sort", "action": "auto_sort", "icon": "auto_sort"},
]
const READY_COLOR := Color(1.0, 0.84, 0.3)
const WAIT_COLOR := Color(0.55, 0.57, 0.62)

## 배웠는지 (Callable (id) -> bool)
var has_skill: Callable
## id -> [남은 쿨타임 초, 전체 쿨타임 초] (Callable (id) -> Array)
var cooldown_of: Callable
## id 를 받아 스킬을 쓴다 (Callable (id))
var use_skill: Callable

var _slots := {}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	for s in SKILLS:
		var slot := ActiveSkillSlot.new()
		slot.name = "Skill_" + String(s["id"])
		slot.skill_id = s["id"]
		slot.action = s["action"]
		slot.icon_kind = s["icon"]
		slot.size = SLOT
		slot.clicked.connect(_on_clicked)
		add_child(slot)
		_slots[s["id"]] = slot
	refresh()


func _process(_delta: float) -> void:
	refresh()


## 배운 스킬만 오른쪽부터 채워 보이고, 쿨타임을 반영한다
func refresh() -> void:
	var shown: Array = []
	for s in SKILLS:
		var slot: ActiveSkillSlot = _slots.get(s["id"])
		if slot == null:
			continue
		slot.visible = has_skill.is_valid() and bool(has_skill.call(s["id"]))
		if slot.visible:
			shown.append(slot)
			var cd: Array = cooldown_of.call(s["id"]) if cooldown_of.is_valid() else [0.0, 1.0]
			slot.set_cooldown(float(cd[0]), float(cd[1]))
	var x := RIGHT_BOTTOM.x - shown.size() * SLOT.x - maxf(0.0, shown.size() - 1) * GAP
	for slot: ActiveSkillSlot in shown:
		slot.position = Vector2(x, RIGHT_BOTTOM.y - SLOT.y)
		x += SLOT.x + GAP


## 마우스로 누를 수 있는 칸들 (KeyboardOnly 가 이 칸 위의 클릭만 통과시킨다)
func click_rects() -> Array:
	var out: Array = []
	if not is_visible_in_tree():
		return out
	for slot: ActiveSkillSlot in _slots.values():
		if slot.visible:
			out.append(slot.get_global_rect())
	return out


func slot_of(id: String) -> ActiveSkillSlot:
	return _slots.get(id)


func _on_clicked(id: String) -> void:
	if use_skill.is_valid():
		use_skill.call(id)


func _enter_tree() -> void:
	KeyboardOnly.click_zones.append(self)


func _exit_tree() -> void:
	KeyboardOnly.click_zones.erase(self)
